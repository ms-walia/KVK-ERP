package app.kvkerp.stock;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;

import java.util.List;

/** Receives widget taps and the system's "time to update" calls. */
public class StockWidget extends AppWidgetProvider {
    static final String TAP = "app.kvkerp.stock.TAP";

    @Override
    public void onReceive(Context c, Intent intent) {
        if (!TAP.equals(intent.getAction())) {
            super.onReceive(c, intent);
            return;
        }
        Uri u = intent.getData();
        if (u == null || u.getHost() == null) return;
        List<String> path = u.getPathSegments();
        tap(c, Integer.parseInt(u.getHost()), path.get(0), path.size() > 1 ? path.get(1) : "");
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        for (int id : ids) Widgets.draw(c, id);
        if (new Store(c).signedIn()) refresh(c);
    }

    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle options) {
        Widgets.draw(c, id);
    }

    @Override
    public void onDeleted(Context c, int[] ids) {
        for (int id : ids) new Store(c).forget(id);
    }

    private void tap(Context c, int id, String what, String arg) {
        Store store = new Store(c);
        String mode = store.mode(id);
        Item it = store.selected(id);
        boolean browsing = mode.equals(Store.BROWSE);
        switch (what) {
            case "refresh":
                refresh(c);
                return;
            case "select":
                if (browsing) store.select(id, arg);
                break;
            case "less":
            case "more":
                if (browsing && it != null) store.step(id, it, what.equals("more") ? 1 : -1);
                break;
            case "ask":
                if (!browsing || it == null) break;
                if (arg.equals(Store.ISSUE) && store.qty(id, it) > it.quantity) {
                    store.setMode(id, Store.BROWSE, c.getString(R.string.only_left, Item.num(it.quantity), it.unit));
                } else {
                    store.select(id, it.id); // pin the item, so a list refresh cannot swap it before the confirm
                    store.ask(id, arg);
                }
                break;
            case "cancel":
                store.setMode(id, Store.BROWSE, null);
                refresh(c); // the last try may have gone through, so show the real stock
                break;
            default:
                save(c, store, id, it, what, arg);
                return;
        }
        Widgets.draw(c, id);
    }

    private void save(Context c, Store store, int id, Item it, String reason, String op) {
        String asked = store.mode(id);
        boolean add = reason.equals("received");
        if (it == null || !asked.equals(add ? Store.ADD : Store.ISSUE) || !op.equals(store.op(id))) return;
        double qty = store.qty(id, it);
        store.setMode(id, Store.SAVING, null);
        Widgets.draw(c, id);
        background(new Runnable() {
            @Override
            public void run() {
                try {
                    Item now = new Api(store).adjust(it.id, add ? qty : -qty, reason, op);
                    store.setMode(id, Store.BROWSE, c.getString(add ? R.string.done_add : R.string.done_issue,
                            Item.num(qty), Item.num(now.quantity), now.unit));
                } catch (Api.Failure e) {
                    // Keep asking after a connection problem, with the same op, so trying again is safe.
                    boolean retry = e.message == R.string.not_confirmed || e.message == R.string.no_connection
                            || e.message == R.string.failed || e.message == R.string.busy;
                    store.setMode(id, retry ? asked : Store.BROWSE, c.getString(e.message, e.args));
                } catch (RuntimeException e) {
                    store.setMode(id, asked, c.getString(R.string.failed));
                }
                Widgets.drawAll(c);
            }
        });
    }

    private void refresh(Context c) {
        background(new Runnable() {
            @Override
            public void run() {
                load(c);
            }
        });
    }

    /** Loads the stock list and redraws every widget. Call off the main thread. */
    static void load(Context c) {
        Store store = new Store(c);
        String failed = null;
        try {
            new Api(store).load();
        } catch (Api.Failure e) {
            failed = c.getString(store.items() == null ? R.string.load_failed : e.message, e.args);
        }
        for (int id : Widgets.ids(c)) {
            if (store.mode(id).equals(Store.BROWSE)) store.setMode(id, Store.BROWSE, failed);
        }
        Widgets.drawAll(c);
    }

    private void background(Runnable work) {
        PendingResult result = goAsync();
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    work.run();
                } finally {
                    if (result != null) result.finish();
                }
            }
        }).start();
    }
}
