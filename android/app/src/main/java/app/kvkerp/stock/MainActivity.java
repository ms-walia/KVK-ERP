package app.kvkerp.stock;

import android.app.Activity;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Intent;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.View;
import android.view.inputmethod.EditorInfo;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/** Staff sign-in, and the button that puts the widget on the home screen. */
public class MainActivity extends Activity {
    private Store store;
    private boolean working;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        setContentView(R.layout.activity_main);
        store = new Store(getApplicationContext());
        findViewById(R.id.sign_in).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                signIn();
            }
        });
        ((EditText) findViewById(R.id.password)).setOnEditorActionListener(new TextView.OnEditorActionListener() {
            @Override
            public boolean onEditorAction(TextView v, int action, KeyEvent e) {
                if (action == EditorInfo.IME_ACTION_DONE) signIn();
                return false;
            }
        });
        findViewById(R.id.pin).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                pin();
            }
        });
        findViewById(R.id.open_sheet).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                startActivity(new Intent(MainActivity.this, SheetActivity.class));
            }
        });
        findViewById(R.id.sign_out).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                store.clear();
                Widgets.drawAll(getApplicationContext());
                show();
            }
        });
        show();
    }

    private void show() {
        boolean in = store.get("refresh") != null, admin = "admin".equals(store.get("role"));
        findViewById(R.id.login).setVisibility(in ? View.GONE : View.VISIBLE);
        findViewById(R.id.account).setVisibility(in ? View.VISIBLE : View.GONE);
        findViewById(R.id.kvk_label).setVisibility(admin ? View.VISIBLE : View.GONE);
        findViewById(R.id.kvk).setVisibility(admin ? View.VISIBLE : View.GONE);
        TextView title = findViewById(R.id.title), info = findViewById(R.id.info);
        title.setText(in && store.get("kvk_name") != null && !admin ? store.get("kvk_name") : getString(R.string.app_name));
        info.setText(in ? store.get("user") : getString(R.string.sign_in_help));
        if (in && admin) loadKvks();
    }

    private void error(CharSequence text) {
        ((TextView) findViewById(R.id.error)).setText(text);
    }

    private void signIn() {
        if (working) return;
        EditText password = findViewById(R.id.password);
        String email = ((EditText) findViewById(R.id.email)).getText().toString().trim(), pass = password.getText().toString();
        if (email.isEmpty() || pass.isEmpty()) return;
        working = true;
        error(getString(R.string.signing_in));
        new Thread(new Runnable() {
            @Override
            public void run() {
                String failed = null;
                try {
                    new Api(store).signIn(email, pass);
                    if (store.signedIn()) StockWidget.load(getApplicationContext());
                } catch (Api.Failure e) {
                    failed = getString(e.message, e.args);
                }
                String text = failed;
                runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        working = false;
                        error(text);
                        if (text == null) password.setText("");
                        show();
                    }
                });
            }
        }).start();
    }

    /** National admins belong to no KVK, so they choose which one the widget works on. */
    private void loadKvks() {
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    List<String[]> kvks = new Api(store).kvks();
                    runOnUiThread(new Runnable() {
                        @Override
                        public void run() {
                            fillKvks(kvks);
                        }
                    });
                } catch (Api.Failure e) {
                    runOnUiThread(new Runnable() {
                        @Override
                        public void run() {
                            error(getString(e.message, e.args));
                        }
                    });
                }
            }
        }).start();
    }

    private void fillKvks(List<String[]> kvks) {
        List<String> names = new ArrayList<>();
        int at = 0;
        for (String[] k : kvks) {
            if (k[0].equals(store.get("kvk"))) at = names.size();
            names.add(k[1]);
        }
        Spinner s = findViewById(R.id.kvk);
        ArrayAdapter<String> a = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, names);
        a.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        s.setAdapter(a);
        s.setSelection(at);
        s.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View v, int i, long id) {
                String[] k = kvks.get(i);
                if (k[0].equals(store.get("kvk"))) return;
                store.set("kvk", k[0], "kvk_name", k[1], "items", null);
                new Thread(new Runnable() {
                    @Override
                    public void run() {
                        StockWidget.load(getApplicationContext());
                    }
                }).start();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        });
    }

    private void pin() {
        AppWidgetManager m = getSystemService(AppWidgetManager.class);
        if (!m.isRequestPinAppWidgetSupported() || !m.requestPinAppWidget(new ComponentName(this, StockWidget.class), null, null)) {
            error(getString(R.string.add_by_hand));
        }
    }
}
