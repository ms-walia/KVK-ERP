package app.kvkerp.stock;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.util.SizeF;
import android.view.View;
import android.widget.RemoteViews;

import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.ArrayList;
import java.util.Map;

/** Draws the widget. The layout is chosen by the size the person has dragged it to. */
final class Widgets {
    static final List<String> TYPES = Arrays.asList("feed", "fertilizer", "seed", "other");
    private static final int[] TYPE_NAMES = {R.string.feed, R.string.fertilizer, R.string.seed, R.string.other};

    /**
     * {min width, min height, list rows} in dp, smallest first. Rows: -4 name only, -3 one-line strip,
     * -2 narrow, -1 controls, 0 controls with type buttons, 1 or more also lists that many items.
     */
    static final int[][] SIZES = {
            {100, 40, -4}, {240, 48, -3}, {110, 110, -2}, {240, 110, -1}, {240, 152, 0},
            {240, 232, 2}, {240, 270, 3}, {240, 308, 4}, {240, 346, 5}, {240, 384, 6}, {240, 460, 8},
    };

    private Widgets() {
    }

    static int[] ids(Context c) {
        return AppWidgetManager.getInstance(c).getAppWidgetIds(new ComponentName(c, StockWidget.class));
    }

    static void drawAll(Context c) {
        for (int id : ids(c)) draw(c, id);
    }

    static void draw(Context c, int id) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        RemoteViews v;
        if (Build.VERSION.SDK_INT >= 31) {
            Map<SizeF, RemoteViews> all = new LinkedHashMap<>();
            for (int[] s : SIZES) all.put(new SizeF(s[0], s[1]), build(c, id, s[2]));
            v = new RemoteViews(all);
        } else {
            Bundle o = m.getAppWidgetOptions(id);
            // Portrait is the narrowest width and the tallest height.
            v = build(c, id, rowsFor(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250),
                    o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)));
        }
        m.updateAppWidget(id, v);
    }

    static int rowsFor(int w, int h) {
        int rows = -4;
        for (int[] s : SIZES) if (s[0] <= w && s[1] <= h) rows = s[2];
        return rows;
    }

    static RemoteViews build(Context c, int id, int rows) {
        Store store = new Store(c);
        List<Item> items = store.items();
        Item it = store.selected(id);
        if (!store.signedIn()) return message(c, c.getString(R.string.tap_to_sign_in), activity(c, MainActivity.class, id, "signin"));
        if (items == null) {
            String failed = store.message(id);
            return message(c, failed == null ? c.getString(R.string.loading) : failed, tap(c, id, "refresh", ""));
        }
        if (it == null) return message(c, c.getString(R.string.no_items), tap(c, id, "refresh", ""));

        String mode = store.mode(id), msg = store.message(id);
        double qty = store.qty(id, it);
        boolean asking = mode.equals(Store.ISSUE) || mode.equals(Store.ADD), saving = mode.equals(Store.SAVING);
        RemoteViews v = new RemoteViews(c.getPackageName(), rows == -4 ? R.layout.widget_tiny : rows == -3 ? R.layout.widget_strip
                : rows == -2 ? R.layout.widget_narrow : R.layout.widget_full);

        // Item name and the line under it
        v.setTextViewText(R.id.name, it.name);
        String sub;
        int color = R.color.muted;
        if (msg != null) {
            sub = msg;
            color = R.color.ink;
        } else if (it.quantity <= 0) {
            sub = c.getString(R.string.out_of_stock);
            color = R.color.red;
        } else if (it.quantity <= it.reorder) {
            sub = c.getString(R.string.low_stock, Item.num(it.quantity), it.unit);
            color = R.color.amber;
        } else {
            sub = c.getString(R.string.in_stock, Item.num(it.quantity), it.unit);
        }
        PendingIntent sheet = activity(c, SheetActivity.class, id, "");
        if (rows < -1) {
            // Too small for a safe quantity and confirm step: the buttons open the stock form instead.
            v.setTextViewText(R.id.sub, sub);
            color(c, v, R.id.sub, color);
            v.setOnClickPendingIntent(R.id.item, sheet);
            if (rows > -4) {
                v.setOnClickPendingIntent(R.id.issue, activity(c, SheetActivity.class, id, Store.ISSUE));
                v.setOnClickPendingIntent(R.id.add, activity(c, SheetActivity.class, id, Store.ADD));
            }
            return v;
        }
        if (saving) {
            sub = c.getString(R.string.saving);
        } else if (asking && msg == null) {
            sub = c.getString(mode.equals(Store.ISSUE) ? R.string.ask_issue : R.string.ask_add, Item.num(qty), it.unit);
            color = R.color.ink;
        }
        v.setTextViewText(R.id.sub, sub);
        color(c, v, R.id.sub, color);

        show(v, R.id.header, rows >= 0);
        show(v, R.id.rows, rows > 0);
        boolean busy = asking || saving;
        show(v, R.id.prev, rows <= 0 && !busy);
        show(v, R.id.next, rows <= 0 && !busy);
        show(v, R.id.controls, !busy);
        show(v, R.id.confirm_issue, mode.equals(Store.ISSUE));
        show(v, R.id.confirm_add, mode.equals(Store.ADD));

        List<Item> same = new ArrayList<>();
        for (Item i : items) if (i.type.equals(it.type)) same.add(i);
        int at = same.indexOf(it);
        for (int i = 0; i < same.size(); i++) if (same.get(i).id.equals(it.id)) at = i;

        if (rows >= 0) {
            v.removeAllViews(R.id.chips);
            for (int t = 0; t < TYPES.size(); t++) {
                Item first = null;
                for (Item i : items) if (first == null && i.type.equals(TYPES.get(t))) first = i;
                if (first == null) continue;
                RemoteViews chip = new RemoteViews(c.getPackageName(), R.layout.widget_chip);
                chip.setTextViewText(R.id.chip, c.getString(TYPE_NAMES[t]));
                if (first.type.equals(it.type)) {
                    chip.setInt(R.id.chip, "setBackgroundResource", R.drawable.bg_soft);
                    color(c, chip, R.id.chip, R.color.ink);
                } else if (!busy) {
                    chip.setOnClickPendingIntent(R.id.chip, tap(c, id, "select", first.id));
                }
                v.addView(R.id.chips, chip);
            }
            v.setOnClickPendingIntent(R.id.refresh, tap(c, id, "refresh", ""));
        }
        if (rows > 0) {
            v.removeAllViews(R.id.rows);
            int from = Math.max(0, Math.min(at - rows / 2, same.size() - rows));
            for (Item i : same.subList(from, Math.min(same.size(), from + rows))) {
                RemoteViews r = new RemoteViews(c.getPackageName(), R.layout.widget_row);
                r.setTextViewText(R.id.row_name, i.name);
                r.setTextViewText(R.id.row_qty, Item.num(i.quantity) + " " + i.unit);
                color(c, r, R.id.row_qty, i.quantity <= 0 ? R.color.red : i.quantity <= i.reorder ? R.color.amber : R.color.ink);
                if (i.id.equals(it.id)) r.setInt(R.id.row, "setBackgroundResource", R.drawable.bg_soft);
                else if (!busy) r.setOnClickPendingIntent(R.id.row, tap(c, id, "select", i.id));
                v.addView(R.id.rows, r);
            }
        }
        if (busy) {
            // Each confirm button carries its operation id, so a stale tap can never confirm a later question.
            String op = store.op(id);
            v.setOnClickPendingIntent(R.id.sold, tap(c, id, "sold", op));
            v.setOnClickPendingIntent(R.id.demo, tap(c, id, "issued", op));
            v.setOnClickPendingIntent(R.id.damaged, tap(c, id, "damaged", op));
            v.setOnClickPendingIntent(R.id.yes_add, tap(c, id, "received", op));
            v.setOnClickPendingIntent(R.id.cancel_issue, tap(c, id, "cancel", ""));
            v.setOnClickPendingIntent(R.id.cancel_add, tap(c, id, "cancel", ""));
            return v;
        }
        v.setOnClickPendingIntent(R.id.prev, tap(c, id, "select", same.get((at + same.size() - 1) % same.size()).id));
        v.setOnClickPendingIntent(R.id.next, tap(c, id, "select", same.get((at + 1) % same.size()).id));
        v.setOnClickPendingIntent(R.id.item, sheet);
        v.setTextViewText(R.id.qty, Item.num(qty)); // the unit is in the line above
        v.setContentDescription(R.id.qty, c.getString(R.string.type_quantity) + ", " + Item.num(qty) + " " + it.unit);
        v.setOnClickPendingIntent(R.id.qty, sheet);
        v.setOnClickPendingIntent(R.id.less, tap(c, id, "less", ""));
        v.setOnClickPendingIntent(R.id.more, tap(c, id, "more", ""));
        v.setOnClickPendingIntent(R.id.issue, tap(c, id, "ask", Store.ISSUE));
        v.setOnClickPendingIntent(R.id.add, tap(c, id, "ask", Store.ADD));
        return v;
    }

    private static RemoteViews message(Context c, String text, PendingIntent onTap) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_message);
        v.setTextViewText(R.id.message, text);
        v.setOnClickPendingIntent(android.R.id.background, onTap);
        return v;
    }

    private static void show(RemoteViews v, int view, boolean on) {
        v.setViewVisibility(view, on ? View.VISIBLE : View.GONE);
    }

    /** From Android 12 the colour follows dark mode by itself; before that it is set at each redraw. */
    private static void color(Context c, RemoteViews v, int view, int color) {
        if (Build.VERSION.SDK_INT >= 31) v.setColor(view, "setTextColor", color);
        else v.setTextColor(view, c.getColor(color));
    }

    private static PendingIntent tap(Context c, int id, String what, String arg) {
        Intent i = new Intent(c, StockWidget.class).setAction(StockWidget.TAP)
                .setData(new Uri.Builder().scheme("kvkstock").authority(String.valueOf(id)).appendPath(what).appendPath(arg).build());
        return PendingIntent.getBroadcast(c, 0, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static PendingIntent activity(Context c, Class<?> cls, int id, String mode) {
        Intent i = new Intent(c, cls).setData(Uri.parse("kvkstock://" + id + "/" + mode))
                .putExtra("widget", id).putExtra("mode", mode).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        return PendingIntent.getActivity(c, 0, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }
}
