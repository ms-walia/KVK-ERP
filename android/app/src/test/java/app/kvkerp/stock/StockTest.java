package app.kvkerp.stock;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Rect;
import android.net.Uri;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.TextView;

import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.Shadows;
import org.robolectric.annotation.Config;
import org.robolectric.annotation.GraphicsMode;

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.net.URL;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

/** Runs the app's own code against the Firebase emulators, with the real firestore.rules and seed data. */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 33, qualifiers = "w411dp-h891dp-xhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
public class StockTest {
    private static final String STORE = "http://127.0.0.1:8080/v1";
    private int W;
    private Context c;
    private Store store;
    private Api api;

    @Before
    public void setUp() {
        Api.key = "demo-key";
        Api.project = "demo-kvk";
        Api.authUrl = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";
        Api.tokenUrl = "http://127.0.0.1:9099/securetoken.googleapis.com/v1";
        Api.storeUrl = STORE;
        c = RuntimeEnvironment.getApplication();
        store = new Store(c);
        store.clear();
        api = new Api(store);
        W = Shadows.shadowOf(AppWidgetManager.getInstance(c)).createWidget(StockWidget.class, R.layout.widget_message);
    }

    private void login(String who, String password) throws Exception {
        api.signIn(who + "@kvk.in", password);
        api.load();
    }

    private Item named(String name) {
        for (Item i : store.items()) if (i.name.equals(name)) return i;
        throw new AssertionError(name);
    }

    private void tap(String what, String arg) {
        new StockWidget().onReceive(c, new Intent(StockWidget.TAP).setData(
                new Uri.Builder().scheme("kvkstock").authority("" + W).appendPath(what).appendPath(arg).build()));
    }

    private void settle() throws Exception {
        for (int i = 0; i < 200 && store.mode(W).equals(Store.SAVING); i++) Thread.sleep(50);
        assertFalse(store.mode(W).equals(Store.SAVING));
    }

    /** The emulator lets "owner" past the rules, so this reads what is really stored. */
    private static JSONObject owner(String path) throws Exception {
        HttpURLConnection h = (HttpURLConnection) new URL(STORE + "/projects/demo-kvk/databases/(default)/documents/" + path).openConnection();
        h.setRequestProperty("Authorization", "Bearer owner");
        try (InputStream in = h.getInputStream(); java.util.Scanner s = new java.util.Scanner(in, "UTF-8").useDelimiter("\\A")) {
            return new JSONObject(s.next());
        }
    }

    private static double stored(String id) throws Exception {
        JSONObject q = owner("stock_items/" + id).getJSONObject("fields").getJSONObject("quantity");
        return Double.parseDouble(q.get(q.keys().next()).toString());
    }

    private static void refused(int message, Call call) throws Exception {
        try {
            call.run();
        } catch (Api.Failure e) {
            assertEquals(message, e.message);
            return;
        }
        fail("expected a refusal");
    }

    private interface Call {
        void run() throws Exception;
    }

    @Test
    public void onlyActiveStaffCanSignIn() throws Exception {
        refused(R.string.bad_login, () -> api.signIn("staff.ludhiana@kvk.in", "wrong-one"));
        refused(R.string.bad_login, () -> api.signIn("nobody@kvk.in", "staff1234"));
        assertFalse(store.signedIn());
        login("staff.ludhiana", "staff1234");
        assertTrue(store.signedIn());
        assertEquals(10, store.items().size());
        assertEquals("feed", store.items().get(0).type);
        assertTrue(store.get("kvk_name").contains("Ludhiana"));
    }

    @Test
    public void adminChoosesAKvk() throws Exception {
        api.signIn("admin@kvk.in", "admin12345");
        assertFalse(store.signedIn());
        assertEquals(10, api.kvks().size());
        store.set("kvk", "PB-LDH");
        api.load();
        assertEquals(10, store.items().size());
    }

    @Test
    public void issueAndAddFromTheWidget() throws Exception {
        login("staff.ludhiana", "staff1234");
        Item v = named("Vermicompost");
        double before = stored(v.id);
        tap("select", v.id);
        tap("more", "");
        assertEquals(20, store.qty(W, v), 0);
        tap("ask", Store.ISSUE);
        assertEquals("asking must not change stock", before, stored(v.id), 0);
        String op = store.op(W);
        tap("sold", "an-old-question");
        assertEquals("a stale confirm is ignored", Store.ISSUE, store.mode(W));
        tap("received", op);
        assertEquals("a confirm of the other kind is ignored", Store.ISSUE, store.mode(W));
        tap("sold", op);
        tap("sold", op);
        settle();
        assertEquals(before - 20, stored(v.id), 0);
        assertEquals(before - 20, named("Vermicompost").quantity, 0);
        JSONObject m = owner("stock_movements/" + op).getJSONObject("fields");
        assertEquals("sold", m.getJSONObject("reason").getString("stringValue"));
        assertEquals("-20", m.getJSONObject("change").getString("integerValue"));
        assertEquals("PB-LDH", m.getJSONObject("kvk_id").getString("stringValue"));
        assertEquals("Staff Ludhiana", m.getJSONObject("user_name").getString("stringValue"));

        tap("ask", Store.ADD);
        tap("received", store.op(W));
        settle();
        assertEquals(before, stored(v.id), 0);
        assertNotNull(store.message(W));
    }

    @Test
    public void cannotIssueMoreThanThereIs() throws Exception {
        login("staff.ludhiana", "staff1234");
        Item none = named("Micronutrient mix (Zn, B)");
        tap("select", none.id);
        tap("ask", Store.ISSUE);
        assertEquals(Store.BROWSE, store.mode(W));
        refused(R.string.only_left, () -> api.adjust(none.id, -1, "sold", Store.newOp()));
    }

    @Test
    public void otherKvksStockIsRefused() throws Exception {
        login("staff.karnal", "staff1234");
        String theirs = store.items().get(0).id;
        double before = stored(theirs);
        login("staff.ludhiana", "staff1234");
        refused(R.string.not_allowed, () -> api.adjust(theirs, 5, "received", Store.newOp()));
        assertEquals(before, stored(theirs), 0);
    }

    @Test
    public void peopleSavingTogetherAreAllCounted() throws Exception {
        login("staff.ludhiana", "staff1234");
        Item p = named("Poultry layer feed");
        double before = stored(p.id);
        AtomicInteger saved = new AtomicInteger();
        List<Thread> all = new ArrayList<>();
        for (int i = 0; i < 3; i++) {
            Thread t = new Thread(() -> {
                try {
                    api.adjust(p.id, -1.5, "sold", Store.newOp());
                    saved.incrementAndGet();
                } catch (Api.Failure e) {
                    assertEquals(R.string.busy, e.message);
                }
            });
            all.add(t);
            t.start();
        }
        for (Thread t : all) t.join();
        assertTrue(saved.get() > 0);
        assertEquals(before - 1.5 * saved.get(), stored(p.id), 0.0001);
    }

    @Test
    public void lostAnswerIsNotCountedTwice() throws Exception {
        login("staff.ludhiana", "staff1234");
        Item f = named("Cattle feed (KVK certified)");
        double before = stored(f.id);
        tap("select", f.id);
        tap("ask", Store.ISSUE);
        try (ServerSocket bad = new ServerSocket(0, 50, InetAddress.getByName("127.0.0.1"))) {
            // Passes every request on, but hangs up instead of answering a save.
            Thread proxy = new Thread(() -> {
                while (!bad.isClosed()) {
                    try (Socket s = bad.accept()) {
                        relay(s);
                    } catch (Exception e) {
                        // closed
                    }
                }
            });
            proxy.start();
            Api.storeUrl = "http://127.0.0.1:" + bad.getLocalPort() + "/v1";
            tap("sold", store.op(W));
            settle();
        }
        assertEquals("the save did reach the server", before - 10, stored(f.id), 0);
        assertEquals("the widget keeps asking", Store.ISSUE, store.mode(W));
        Api.storeUrl = STORE;
        tap("sold", store.op(W));
        settle();
        assertEquals(Store.BROWSE, store.mode(W));
        assertEquals(before - 10, stored(f.id), 0);
        assertEquals(before - 10, named(f.name).quantity, 0);
    }

    private static void relay(Socket s) throws Exception {
        java.io.DataInputStream in = new java.io.DataInputStream(s.getInputStream());
        StringBuilder head = new StringBuilder();
        while (head.indexOf("\r\n\r\n") < 0) head.append((char) in.readUnsignedByte());
        String[] lines = head.toString().split("\r\n");
        int length = 0;
        for (String l : lines) if (l.toLowerCase().startsWith("content-length:")) length = Integer.parseInt(l.substring(15).trim());
        byte[] body = new byte[length];
        in.readFully(body);
        try (Socket up = new Socket("127.0.0.1", 8080)) {
            up.setSoTimeout(500); // the emulator keeps the connection open after its answer
            up.getOutputStream().write(head.toString().getBytes("UTF-8"));
            up.getOutputStream().write(body);
            java.io.ByteArrayOutputStream answer = new java.io.ByteArrayOutputStream();
            byte[] b = new byte[4096];
            try {
                for (int n; (n = up.getInputStream().read(b)) > 0; ) answer.write(b, 0, n);
            } catch (java.net.SocketTimeoutException e) {
                // that was all of it
            }
            if (!lines[0].contains(":commit")) s.getOutputStream().write(answer.toByteArray());
        }
    }

    @Test
    public void expiredSignInIsRenewed() throws Exception {
        login("staff.ludhiana", "staff1234");
        store.set("token", "stale", "expires", "0");
        api.load();
        assertFalse("stale".equals(store.get("token")));
        store.set("refresh", "broken", "expires", "0");
        refused(R.string.tap_to_sign_in, () -> api.load());
        assertFalse(store.signedIn());
    }

    @Test
    public void everySizeFits() throws Exception {
        draw("signin", 250, 110);
        login("staff.ludhiana", "staff1234");
        for (String mode : new String[]{Store.BROWSE, Store.ISSUE, Store.ADD}) {
            for (int[] s : Widgets.SIZES) {
                store.select(W, named("Biofertilizer: Azotobacter").id);
                if (!mode.equals(Store.BROWSE)) store.ask(W, mode);
                draw(mode, s[0], s[1]);
            }
        }
        store.select(W, named("Vermicompost").id);
        draw("pixel-4x2", 330, 190);
        draw("pixel-4x3", 330, 300);
        draw("pixel-4x4", 330, 400);
        store.ask(W, Store.ISSUE);
        draw("pixel-4x3-issue", 330, 300);
    }

    @Test
    @Config(qualifiers = "+hi")
    public void hindiFits() throws Exception {
        languageFits("hi");
    }

    @Test
    @Config(qualifiers = "+pa")
    public void punjabiFits() throws Exception {
        languageFits("pa");
    }

    private void languageFits(String lang) throws Exception {
        assertFalse(c.getString(R.string.issue).equals("Issue"));
        login("staff.ludhiana", "staff1234");
        for (String mode : new String[]{Store.BROWSE, Store.ISSUE, Store.ADD}) {
            for (int[] s : Widgets.SIZES) {
                store.select(W, named("Vermicompost").id);
                if (!mode.equals(Store.BROWSE)) store.ask(W, mode);
                draw(lang + "-" + mode, s[0], s[1]);
            }
        }
    }

    private void draw(String label, int w, int h) throws Exception {
        float d = c.getResources().getDisplayMetrics().density;
        FrameLayout parent = new FrameLayout(c);
        View v = Widgets.build(c, W, Widgets.rowsFor(w, h)).apply(c, parent);
        v.measure(View.MeasureSpec.makeMeasureSpec((int) (w * d), View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec((int) (h * d), View.MeasureSpec.EXACTLY));
        v.layout(0, 0, v.getMeasuredWidth(), v.getMeasuredHeight());
        String out = System.getProperty("shots");
        if (out != null) {
            Bitmap b = Bitmap.createBitmap(v.getWidth(), v.getHeight(), Bitmap.Config.ARGB_8888);
            v.draw(new Canvas(b));
            try (FileOutputStream f = new FileOutputStream(new File(out, label + "-" + w + "x" + h + ".png"))) {
                b.compress(Bitmap.CompressFormat.PNG, 100, f);
            }
        }
        check(label + " " + w + "x" + h, (ViewGroup) v, v);
    }

    /** Every visible view is fully inside the widget, and no button label is cut off. */
    private void check(String label, ViewGroup root, View v) {
        if (v.getVisibility() != View.VISIBLE) return;
        Rect r = new Rect(0, 0, v.getWidth(), v.getHeight());
        if (v != root) root.offsetDescendantRectToMyCoords(v, r);
        String what = label + ": " + (v instanceof TextView ? ((TextView) v).getText() : v.getClass().getSimpleName()) + " " + r;
        assertTrue(what, r.left >= 0 && r.top >= 0 && r.right <= root.getWidth() && r.bottom <= root.getHeight());
        if (v instanceof TextView && v.hasOnClickListeners()) {
            TextView t = (TextView) v;
            assertTrue(what + " is cut off", t.getPaint().measureText(t.getText().toString()) <= t.getWidth());
        }
        if (v instanceof ViewGroup) for (int i = 0; i < ((ViewGroup) v).getChildCount(); i++) check(label, root, ((ViewGroup) v).getChildAt(i));
    }
}
