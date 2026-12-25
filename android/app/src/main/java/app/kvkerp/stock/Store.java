package app.kvkerp.stock;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONException;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/** What the app remembers: the sign-in, the last stock list, and what each widget is showing. */
@SuppressLint("ApplySharedPref") // commit(): a widget tap must be saved before the next tap is read
final class Store {
    static final String BROWSE = "browse", ISSUE = "issue", ADD = "add", SAVING = "saving";
    private static final double[] STEPS = {1, 2, 5, 10, 20, 25, 50, 75, 100, 150, 200, 250, 500, 1000, 2000, 5000};

    private final SharedPreferences p;

    Store(Context c) {
        p = c.getSharedPreferences("kvk", Context.MODE_PRIVATE);
    }

    String get(String key) {
        return p.getString(key, null);
    }

    void set(String... pairs) {
        SharedPreferences.Editor e = p.edit();
        for (int i = 0; i < pairs.length; i += 2) e.putString(pairs[i], pairs[i + 1]);
        e.commit();
    }

    boolean signedIn() {
        return get("refresh") != null && get("kvk") != null;
    }

    void clear() {
        p.edit().clear().commit();
    }

    // ---- stock list ----

    void setItems(List<Item> items) throws JSONException {
        JSONArray a = new JSONArray();
        for (Item i : items) a.put(i.toJson());
        set("items", a.toString());
    }

    /** null until the list has loaded once. */
    List<Item> items() {
        String s = get("items");
        if (s == null) return null;
        try {
            JSONArray a = new JSONArray(s);
            List<Item> out = new ArrayList<>();
            for (int i = 0; i < a.length(); i++) out.add(Item.fromJson(a.getJSONObject(i)));
            return out;
        } catch (JSONException e) {
            return null;
        }
    }

    synchronized void replace(Item changed) throws JSONException {
        List<Item> all = items();
        if (all == null) return;
        for (int i = 0; i < all.size(); i++) if (all.get(i).id.equals(changed.id)) all.set(i, changed);
        setItems(all);
    }

    // ---- per widget ----

    private String w(int id, String key) {
        return "w" + id + "_" + key;
    }

    /** The chosen item, or the first one if nothing (or something since removed) was chosen. */
    Item selected(int id) {
        List<Item> all = items();
        if (all == null || all.isEmpty()) return null;
        String want = get(w(id, "item"));
        for (Item i : all) if (i.id.equals(want)) return i;
        return all.get(0);
    }

    void select(int id, String itemId) {
        set(w(id, "item"), itemId, w(id, "mode"), BROWSE, w(id, "msg"), null);
    }

    String mode(int id) {
        String m = get(w(id, "mode"));
        return m == null ? BROWSE : m;
    }

    /** Asking to confirm fixes an operation id, so repeating a save after a lost connection cannot count twice. */
    void ask(int id, String mode) {
        set(w(id, "mode"), mode, w(id, "op"), newOp(), w(id, "msg"), null);
    }

    void setMode(int id, String mode, String msg) {
        set(w(id, "mode"), mode, w(id, "msg"), msg);
    }

    String op(int id) {
        return get(w(id, "op"));
    }

    String message(int id) {
        return get(w(id, "msg"));
    }

    double qty(int id, Item item) {
        String s = item == null ? null : get(w(id, "qty_" + item.unit));
        return s != null ? Double.parseDouble(s) : item != null && "kg".equalsIgnoreCase(item.unit) ? 10 : 1;
    }

    void step(int id, Item item, int dir) {
        double q = qty(id, item), next = q;
        if (dir > 0) {
            for (double s : STEPS) if (s > q) { next = s; break; }
        } else {
            for (double s : STEPS) if (s < q) next = s;
        }
        set(w(id, "qty_" + item.unit), String.valueOf(next), w(id, "msg"), null);
    }

    void forget(int id) {
        SharedPreferences.Editor e = p.edit();
        for (String k : p.getAll().keySet()) if (k.startsWith("w" + id + "_")) e.remove(k);
        e.commit();
    }

    /** 20 letters and digits, like the ids Firestore makes. */
    static String newOp() {
        return UUID.randomUUID().toString().replace("-", "").substring(0, 20);
    }
}
