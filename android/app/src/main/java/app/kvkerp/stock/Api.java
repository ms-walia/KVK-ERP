package app.kvkerp.stock;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

/**
 * Talks to the same Firebase project as the web ERP, over REST. Signs in as the staff member, so
 * firestore.rules decides what is allowed, exactly as on the website. Call off the main thread.
 */
final class Api {
    /** The public web config, the same values as src/shared/firebase.js. Not final: tests use the emulators. */
    static String key = "AIzaSyD-B6mVcYtrFJo4RaGcUPgSgueP-NYSpII";
    static String project = "kvk-management-system";
    static String authUrl = "https://identitytoolkit.googleapis.com/v1";
    static String tokenUrl = "https://securetoken.googleapis.com/v1";
    static String storeUrl = "https://firestore.googleapis.com/v1";

    /** A failure with a message to show (a string resource), optionally with values for it. */
    static final class Failure extends Exception {
        final int message;
        final Object[] args;

        Failure(int message, Object... args) {
            this.message = message;
            this.args = args;
        }
    }

    private static final class HttpError extends IOException {
        final int code;
        final String status;

        HttpError(int code, String status) {
            super(code + " " + status);
            this.code = code;
            this.status = status;
        }
    }

    private final Store store;

    Api(Store store) {
        this.store = store;
    }

    // ---- sign-in ----

    void signIn(String email, String password) throws Failure {
        try {
            JSONObject r = send("POST", authUrl + "/accounts:signInWithPassword?key=" + key, "application/json",
                    new JSONObject().put("email", email).put("password", password).put("returnSecureToken", true).toString(), null);
            String uid = r.getString("localId"), token = r.getString("idToken");
            JSONObject staff;
            try {
                staff = send("GET", docs() + "/staff/" + uid, null, null, token).getJSONObject("fields");
            } catch (HttpError e) {
                if (e.code == 404 || e.code == 403) throw new Failure(R.string.not_staff);
                throw e;
            }
            if (!staff.has("active") || !staff.getJSONObject("active").optBoolean("booleanValue")) throw new Failure(R.string.not_staff);
            String kvk = str(staff, "kvk_id");
            store.set("refresh", r.getString("refreshToken"), "token", token, "expires", expiry(r.getString("expiresIn")),
                    "uid", uid, "user", str(staff, "name"), "role", str(staff, "role"), "kvk", kvk, "kvk_name", kvk);
            if (kvk != null) {
                for (String[] k : kvks()) if (k[0].equals(kvk)) store.set("kvk_name", k[1]);
            }
        } catch (HttpError e) {
            if (e.code == 400) throw new Failure(e.status.startsWith("TOO_MANY") ? R.string.too_many : R.string.bad_login);
            throw new Failure(R.string.failed);
        } catch (IOException e) {
            throw new Failure(R.string.no_connection);
        } catch (JSONException e) {
            throw new Failure(R.string.failed);
        }
    }

    /** {id, name} of every KVK the signed-in person may use: all for a national admin, otherwise their own. */
    List<String[]> kvks() throws Failure {
        try {
            List<String[]> out = new ArrayList<>();
            if (!"admin".equals(store.get("role"))) {
                JSONObject d = send("GET", docs() + "/kvks/" + store.get("kvk"), null, null, token());
                out.add(new String[]{store.get("kvk"), str(d.getJSONObject("fields"), "name")});
                return out;
            }
            JSONArray rows = new JSONArray(raw("POST", docs() + ":runQuery", "application/json",
                    new JSONObject().put("structuredQuery", new JSONObject()
                            .put("from", new JSONArray().put(new JSONObject().put("collectionId", "kvks")))).toString(), token()));
            for (int i = 0; i < rows.length(); i++) {
                JSONObject d = rows.getJSONObject(i).optJSONObject("document");
                if (d != null) out.add(new String[]{idOf(d), str(d.getJSONObject("fields"), "name")});
            }
            Collections.sort(out, new Comparator<String[]>() {
                @Override
                public int compare(String[] a, String[] b) {
                    return a[1].compareToIgnoreCase(b[1]);
                }
            });
            return out;
        } catch (IOException e) {
            throw new Failure(R.string.no_connection);
        } catch (JSONException e) {
            throw new Failure(R.string.failed);
        }
    }

    private static String expiry(String seconds) {
        return String.valueOf(System.currentTimeMillis() + (Long.parseLong(seconds) - 120) * 1000);
    }

    private String token() throws IOException, JSONException, Failure {
        synchronized (Api.class) {
            String t = store.get("token"), exp = store.get("expires");
            if (t != null && exp != null && Long.parseLong(exp) > System.currentTimeMillis()) return t;
            String refresh = store.get("refresh");
            if (refresh == null) throw new Failure(R.string.tap_to_sign_in);
            try {
                JSONObject r = send("POST", tokenUrl + "/token?key=" + key, "application/x-www-form-urlencoded",
                        "grant_type=refresh_token&refresh_token=" + URLEncoder.encode(refresh, "UTF-8"), null);
                store.set("token", r.getString("id_token"), "refresh", r.getString("refresh_token"), "expires", expiry(r.getString("expires_in")));
                return r.getString("id_token");
            } catch (HttpError e) {
                if (e.code != 400) throw e;
                store.clear(); // password changed or account disabled: ask to sign in again
                throw new Failure(R.string.tap_to_sign_in);
            }
        }
    }

    // ---- stock ----

    /** Loads this KVK's active stock items into the store. */
    void load() throws Failure {
        String kvk = store.get("kvk");
        try {
            JSONObject where = new JSONObject().put("fieldFilter", new JSONObject()
                    .put("field", new JSONObject().put("fieldPath", "kvk_id")).put("op", "EQUAL").put("value", s(kvk)));
            JSONArray rows = new JSONArray(raw("POST", docs() + ":runQuery", "application/json",
                    new JSONObject().put("structuredQuery", new JSONObject()
                            .put("from", new JSONArray().put(new JSONObject().put("collectionId", "stock_items")))
                            .put("where", where)).toString(), token()));
            List<Item> items = new ArrayList<>();
            for (int i = 0; i < rows.length(); i++) {
                JSONObject d = rows.getJSONObject(i).optJSONObject("document");
                if (d == null) continue;
                JSONObject f = d.getJSONObject("fields");
                if (f.has("active") && !f.getJSONObject("active").optBoolean("booleanValue")) continue;
                items.add(item(d));
            }
            Collections.sort(items, new Comparator<Item>() {
                @Override
                public int compare(Item a, Item b) {
                    return a.type.equals(b.type) ? a.name.compareToIgnoreCase(b.name)
                        : Widgets.TYPES.indexOf(a.type) - Widgets.TYPES.indexOf(b.type);
                }
            });
            if (kvk != null && kvk.equals(store.get("kvk"))) store.setItems(items);
        } catch (IOException e) {
            throw new Failure(R.string.no_connection);
        } catch (JSONException e) {
            throw new Failure(R.string.failed);
        }
    }

    /**
     * Adds (change above 0) or issues (below 0) stock and records the movement, both or neither, like the
     * ERP does. The movement's id is {@code op}: if a save went through but its answer was lost, saving
     * again with the same op finds the movement already there and does not change the stock twice.
     */
    Item adjust(String itemId, double change, String reason, String op) throws Failure {
        try {
            for (int attempt = 0; attempt < 4; attempt++) {
                JSONObject d = send("GET", docs() + "/stock_items/" + itemId, null, null, token());
                Item it = item(d);
                double q = Item.round(it.quantity + change);
                if (q < 0) {
                    // An earlier save with this op may be the very reason the stock is now short.
                    if (exists(op)) return saved(it);
                    throw new Failure(R.string.only_left, Item.num(it.quantity), it.unit);
                }
                String now = now();
                JSONObject stock = new JSONObject()
                        .put("update", new JSONObject().put("name", d.getString("name"))
                                .put("fields", new JSONObject().put("quantity", n(q)).put("updated_at", s(now))))
                        .put("updateMask", new JSONObject().put("fieldPaths", new JSONArray().put("quantity").put("updated_at")))
                        .put("currentDocument", new JSONObject().put("updateTime", d.getString("updateTime")));
                JSONObject movement = new JSONObject()
                        .put("update", new JSONObject().put("name", path() + "/stock_movements/" + op)
                                .put("fields", new JSONObject().put("item_id", s(itemId)).put("kvk_id", d.getJSONObject("fields").getJSONObject("kvk_id"))
                                        .put("change", n(change)).put("reason", s(reason)).put("note", s("Phone widget"))
                                        .put("user_id", s(store.get("uid"))).put("user_name", s(store.get("user"))).put("created_at", s(now))))
                        .put("currentDocument", new JSONObject().put("exists", false));
                try {
                    send("POST", docs() + ":commit", "application/json",
                            new JSONObject().put("writes", new JSONArray().put(stock).put(movement)).toString(), token());
                    return saved(it.withQuantity(q));
                } catch (HttpError e) {
                    if (e.status.equals("ALREADY_EXISTS")) return saved(item(send("GET", docs() + "/stock_items/" + itemId, null, null, token())));
                    if (e.code == 403) throw new Failure(R.string.not_allowed);
                    if (!e.status.equals("FAILED_PRECONDITION") && !e.status.equals("ABORTED")) throw e;
                    if (exists(op)) return saved(item(send("GET", docs() + "/stock_items/" + itemId, null, null, token())));
                    // Someone else changed this item in between: read it again and retry.
                } catch (IOException e) {
                    throw new Failure(R.string.not_confirmed);
                }
            }
            throw new Failure(R.string.busy);
        } catch (HttpError e) {
            throw new Failure(e.code == 403 ? R.string.not_allowed : R.string.failed);
        } catch (IOException e) {
            throw new Failure(R.string.no_connection);
        } catch (JSONException e) {
            throw new Failure(R.string.failed);
        }
    }

    private Item saved(Item it) throws JSONException {
        store.replace(it);
        return it;
    }

    private boolean exists(String op) throws IOException, JSONException, Failure {
        try {
            send("GET", docs() + "/stock_movements/" + op, null, null, token());
            return true;
        } catch (HttpError e) {
            if (e.code == 404 || e.code == 403) return false; // the rules refuse reading a missing movement
            throw e;
        }
    }

    // ---- Firestore values ----

    private static String path() {
        return "projects/" + project + "/databases/(default)/documents";
    }

    private static String docs() {
        return storeUrl + "/" + path();
    }

    private static String idOf(JSONObject doc) throws JSONException {
        String n = doc.getString("name");
        return n.substring(n.lastIndexOf('/') + 1);
    }

    private static Item item(JSONObject doc) throws JSONException {
        JSONObject f = doc.getJSONObject("fields");
        String type = str(f, "type"), unit = str(f, "unit");
        return new Item(idOf(doc), Widgets.TYPES.contains(type) ? type : "other", str(f, "name"), unit == null ? "" : unit, dbl(f, "quantity"), dbl(f, "reorder_level"));
    }

    private static String str(JSONObject fields, String k) throws JSONException {
        return fields.has(k) && fields.getJSONObject(k).has("stringValue") ? fields.getJSONObject(k).getString("stringValue") : null;
    }

    private static double dbl(JSONObject fields, String k) throws JSONException {
        if (!fields.has(k)) return 0;
        JSONObject v = fields.getJSONObject(k);
        return v.has("integerValue") ? Double.parseDouble(v.getString("integerValue")) : v.optDouble("doubleValue", 0);
    }

    private static JSONObject s(String v) throws JSONException {
        return v == null ? new JSONObject().put("nullValue", JSONObject.NULL) : new JSONObject().put("stringValue", v);
    }

    /** Whole numbers are stored as integers, as the web ERP does. */
    private static JSONObject n(double v) throws JSONException {
        return v == Math.rint(v) ? new JSONObject().put("integerValue", String.valueOf((long) v)) : new JSONObject().put("doubleValue", v);
    }

    private static String now() {
        SimpleDateFormat f = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US);
        f.setTimeZone(TimeZone.getTimeZone("UTC"));
        return f.format(new Date());
    }

    // ---- HTTP ----

    private static JSONObject send(String method, String url, String type, String body, String token) throws IOException, JSONException {
        return new JSONObject(raw(method, url, type, body, token));
    }

    private static String raw(String method, String url, String type, String body, String token) throws IOException {
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        try {
            c.setRequestMethod(method);
            c.setConnectTimeout(8000);
            c.setReadTimeout(12000);
            if (token != null) c.setRequestProperty("Authorization", "Bearer " + token);
            if (body != null) {
                c.setDoOutput(true);
                c.setRequestProperty("Content-Type", type);
                c.getOutputStream().write(body.getBytes("UTF-8"));
            }
            int code = c.getResponseCode();
            String text = read(code < 400 ? c.getInputStream() : c.getErrorStream());
            if (code < 400) return text;
            throw new HttpError(code, status(text));
        } finally {
            c.disconnect();
        }
    }

    /** Firestore gives error.status; sign-in puts its reason in error.message. */
    private static String status(String text) {
        try {
            JSONObject e = (text.startsWith("[") ? new JSONArray(text).getJSONObject(0) : new JSONObject(text)).getJSONObject("error");
            String st = e.optString("status");
            return st.isEmpty() || st.equals("INVALID_ARGUMENT") ? e.optString("message") : st;
        } catch (JSONException e) {
            return "";
        }
    }

    private static String read(InputStream in) throws IOException {
        if (in == null) return "";
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buf = new byte[8192];
        for (int n; (n = in.read(buf)) > 0; ) out.write(buf, 0, n);
        return out.toString("UTF-8");
    }
}
