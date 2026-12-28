package app.kvkerp.stock;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import android.app.Activity;
import android.app.Instrumentation;
import android.appwidget.AppWidgetHost;
import android.appwidget.AppWidgetHostView;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.os.ParcelFileDescriptor;
import android.view.View;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.TextView;

import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;

import org.junit.Test;
import org.junit.runner.RunWith;

import java.io.FileInputStream;
import java.util.concurrent.Callable;

/** On a real or virtual phone: sign in, place the widget, and issue stock by tapping it. Uses the Firebase emulators. */
@RunWith(AndroidJUnit4.class)
public class PhoneTest {
    private final Instrumentation phone = InstrumentationRegistry.getInstrumentation();
    private final Context c = phone.getTargetContext().getApplicationContext();
    private AppWidgetHostView widget;

    private void until(String what, Callable<Boolean> ok) throws Exception {
        boolean[] yes = {false};
        for (int i = 0; i < 150 && !yes[0]; i++) {
            phone.runOnMainSync(() -> {
                try {
                    yes[0] = ok.call();
                } catch (Exception e) {
                    yes[0] = false;
                }
            });
            if (!yes[0]) Thread.sleep(200);
        }
        assertTrue(what, yes[0]);
    }

    private static boolean shown(View v) {
        return v != null && v.isShown();
    }

    private void click(int id) {
        phone.runOnMainSync(() -> assertTrue(widget.findViewById(id).performClick()));
    }

    private String line() {
        return ((TextView) widget.findViewById(R.id.sub)).getText().toString();
    }

    @Test
    public void signInPlaceTheWidgetAndIssue() throws Exception {
        Api.key = "demo-key";
        Api.project = "demo-kvk";
        Api.authUrl = "http://10.0.2.2:9099/identitytoolkit.googleapis.com/v1";
        Api.tokenUrl = "http://10.0.2.2:9099/securetoken.googleapis.com/v1";
        Api.storeUrl = "http://10.0.2.2:8080/v1";
        Store store = new Store(c);
        store.clear();
        ParcelFileDescriptor out = phone.getUiAutomation().executeShellCommand("appwidget grantbind --package app.kvkerp.stock --user 0");
        try (FileInputStream in = new FileInputStream(out.getFileDescriptor())) {
            while (in.read() >= 0) { }
        }

        Activity main = phone.startActivitySync(new Intent(c, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        AppWidgetHost host = new AppWidgetHost(c, 1);
        int id = host.allocateAppWidgetId();
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        assertTrue("may place widgets", m.bindAppWidgetIdIfAllowed(id, new ComponentName(c, StockWidget.class)));
        float d = main.getResources().getDisplayMetrics().density;
        phone.runOnMainSync(() -> {
            widget = host.createView(c, id, m.getAppWidgetInfo(id));
            main.addContentView(widget, new FrameLayout.LayoutParams((int) (330 * d), (int) (300 * d)));
            widget.updateAppWidgetSize(null, 330, 300, 330, 300);
            host.startListening();
        });
        until("asks to sign in", () -> ((TextView) widget.findViewById(R.id.message)).getText().toString().equals(c.getString(R.string.tap_to_sign_in)));

        phone.runOnMainSync(() -> {
            ((EditText) main.findViewById(R.id.email)).setText("staff.ludhiana@kvk.in");
            ((EditText) main.findViewById(R.id.password)).setText("staff1234");
            main.findViewById(R.id.sign_in).performClick();
        });
        until("signed in", () -> shown(main.findViewById(R.id.account)));
        until("widget shows stock", () -> shown(widget.findViewById(R.id.issue)));
        Item before = store.selected(id);

        click(R.id.issue);
        until("asks before issuing", () -> shown(widget.findViewById(R.id.confirm_issue)));
        click(R.id.sold);
        String done = c.getString(R.string.done_issue, "10", Item.num(before.quantity - 10), before.unit);
        until("shows the new stock", () -> line().equals(done));
        new Api(store).load();
        assertEquals(before.quantity - 10, store.selected(id).quantity, 0);

        Activity sheet = phone.startActivitySync(new Intent(c, SheetActivity.class).putExtra("mode", Store.ADD).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        phone.runOnMainSync(() -> {
            ((EditText) sheet.findViewById(R.id.qty)).setText("10");
            sheet.findViewById(R.id.save).performClick();
        });
        until("the form saves", () -> store.selected(id).quantity == before.quantity);
        host.deleteHost();
    }
}
