package app.kvkerp.stock;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/** A small form over the home screen: choose an item, type any quantity, issue or add. */
public class SheetActivity extends Activity {
    private static final String[] REASONS = {"sold", "issued", "damaged"};

    private Store store;
    private List<Item> items;
    private int widget;
    private boolean add, working;
    private String op, opFor;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        store = new Store(getApplicationContext());
        items = store.items();
        if (!store.signedIn() || items == null || items.isEmpty()) {
            startActivity(new Intent(this, MainActivity.class));
            finish();
            return;
        }
        setContentView(R.layout.activity_sheet);
        widget = getIntent().getIntExtra("widget", 0);
        Item chosen = store.selected(widget);
        if (saved != null) {
            op = saved.getString("op");
            opFor = saved.getString("opFor");
        }

        Spinner s = findViewById(R.id.item);
        fill(s, labels());
        s.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View v, int i, long id) {
                Item it = items.get(i);
                ((TextView) findViewById(R.id.qty_label)).setText(getString(R.string.quantity) + " (" + it.unit + ")");
                if (widget != 0 && !it.id.equals(store.selected(widget).id) && store.mode(widget).equals(Store.BROWSE)) {
                    store.select(widget, it.id);
                    Widgets.draw(getApplicationContext(), widget);
                }
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        });
        for (int i = 0; i < items.size(); i++) if (items.get(i).id.equals(chosen.id)) s.setSelection(i);
        Spinner r = findViewById(R.id.reason);
        ArrayAdapter<String> a = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, new String[]{
                getString(R.string.reason_sold), getString(R.string.reason_issued), getString(R.string.reason_damaged)});
        a.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        r.setAdapter(a);

        findViewById(R.id.issue).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                setAdd(false);
            }
        });
        findViewById(R.id.add).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                setAdd(true);
            }
        });
        findViewById(R.id.save).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                save();
            }
        });
        findViewById(R.id.close).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                finish();
            }
        });
        setAdd(saved != null ? saved.getBoolean("add") : Store.ADD.equals(getIntent().getStringExtra("mode")));
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        out.putString("op", op);
        out.putString("opFor", opFor);
        out.putBoolean("add", add);
    }

    private List<String> labels() {
        List<String> out = new ArrayList<>();
        for (Item i : items) out.add(i.name + " · " + Item.num(i.quantity) + " " + i.unit);
        return out;
    }

    private void fill(Spinner s, List<String> labels) {
        ArrayAdapter<String> a = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, labels);
        a.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        int at = s.getSelectedItemPosition();
        s.setAdapter(a);
        if (at > 0) s.setSelection(at);
    }

    private void setAdd(boolean on) {
        add = on;
        mark(findViewById(R.id.issue), !on);
        mark(findViewById(R.id.add), on);
        findViewById(R.id.reason_box).setVisibility(on ? View.GONE : View.VISIBLE);
    }

    private void mark(TextView v, boolean on) {
        v.setBackgroundResource(on ? R.drawable.bg_green : R.drawable.bg_soft);
        v.setTextColor(getColor(on ? R.color.on_green : R.color.ink));
        v.setSelected(on);
    }

    private void status(String text, boolean bad) {
        TextView v = findViewById(R.id.status);
        v.setVisibility(View.VISIBLE);
        v.setTextColor(getColor(bad ? R.color.red : R.color.ink));
        v.setText(text);
    }

    private void save() {
        if (working) return;
        EditText field = findViewById(R.id.qty);
        double qty;
        try {
            qty = Item.round(Double.parseDouble(field.getText().toString()));
        } catch (NumberFormatException e) {
            qty = 0;
        }
        if (qty <= 0 || qty > 1e9) {
            status(getString(R.string.enter_quantity), true);
            return;
        }
        Item it = items.get(((Spinner) findViewById(R.id.item)).getSelectedItemPosition());
        String reason = add ? "received" : REASONS[((Spinner) findViewById(R.id.reason)).getSelectedItemPosition()];
        double amount = qty, change = add ? qty : -qty;
        // Pressing Save again for the same thing after a lost connection repeats the same operation.
        String what = it.id + "|" + change + "|" + reason;
        if (!what.equals(opFor)) {
            op = Store.newOp();
            opFor = what;
        }
        String id = op;
        boolean adding = add;
        working = true;
        status(getString(R.string.saving), false);
        new Thread(new Runnable() {
            @Override
            public void run() {
                String text;
                boolean ok = false;
                try {
                    Item now = new Api(store).adjust(it.id, change, reason, id);
                    text = getString(adding ? R.string.done_add : R.string.done_issue, Item.num(amount), Item.num(now.quantity), now.unit);
                    ok = true;
                } catch (Api.Failure e) {
                    text = getString(e.message, e.args);
                }
                Widgets.drawAll(getApplicationContext());
                String t = text;
                boolean done = ok;
                runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        working = false;
                        status(t, !done);
                        if (!done) return;
                        opFor = null;
                        field.setText("");
                        List<Item> fresh = store.items();
                        if (fresh != null && fresh.size() == items.size()) items = fresh;
                        fill(findViewById(R.id.item), labels());
                    }
                });
            }
        }).start();
    }
}
