package app.kvkerp.stock;

import org.json.JSONException;
import org.json.JSONObject;

/** One stock item, as shown in the widget. */
final class Item {
    final String id, type, name, unit;
    final double quantity, reorder;

    Item(String id, String type, String name, String unit, double quantity, double reorder) {
        this.id = id;
        this.type = type;
        this.name = name;
        this.unit = unit;
        this.quantity = quantity;
        this.reorder = reorder;
    }

    Item withQuantity(double q) {
        return new Item(id, type, name, unit, q, reorder);
    }

    JSONObject toJson() throws JSONException {
        return new JSONObject().put("id", id).put("type", type).put("name", name).put("unit", unit)
                .put("quantity", quantity).put("reorder", reorder);
    }

    static Item fromJson(JSONObject o) throws JSONException {
        return new Item(o.getString("id"), o.getString("type"), o.getString("name"), o.getString("unit"),
                o.getDouble("quantity"), o.getDouble("reorder"));
    }

    /** 12.0 -> "12", 12.50 -> "12.5" */
    static String num(double v) {
        return new java.math.BigDecimal(v).setScale(3, java.math.RoundingMode.HALF_UP).stripTrailingZeros().toPlainString();
    }

    static double round(double v) {
        return Math.round(v * 1000) / 1000.0;
    }
}
