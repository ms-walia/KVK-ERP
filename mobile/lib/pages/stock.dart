import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../ui.dart';

const _types = {'feed': 'Feed', 'fertilizer': 'Fertilizer', 'seed': 'Seed', 'other': 'Other'};
const _reasons = {
  'opening': 'Opening stock', 'received': 'Received / produced', 'sold': 'Sold to farmer', 'issued': 'Issued for demo / training',
  'damaged': 'Damaged / expired', 'correction': 'Stock count correction',
};

class Stock extends StatefulWidget {
  const Stock({super.key});
  @override
  State<Stock> createState() => _StockState();
}

class _StockState extends State<Stock> {
  String _type = '';

  @override
  Widget build(BuildContext context) => Live<List<l.Rec>>(
        id: 'stock',
        open: backend.stock,
        builder: (context, all, reload) {
          final rows = [for (final s in all) if (_type.isEmpty || s['type'] == _type) s];
          return CardList(
            reload: reload,
            header: [
              PageTitle(t('Feeds, fertilizers and seeds'),
                  button: backend.canEdit ? t('Add item') : null,
                  onPressed: () => _edit({'type': _type.isEmpty ? 'feed' : _type, 'unit': 'kg', 'certified': true, 'active': true, 'price_per_unit': 0, 'reorder_level': 0})),
              Tabs(value: _type, onChange: (v) => setState(() => _type = v), options: [
                ('', t('All')), ('feed', t('Feeds')), ('fertilizer', t('Fertilizers')), ('seed', t('Seeds')), ('other', t('Other')),
              ]),
            ],
            count: rows.length,
            card: (i) => _card(rows[i]),
            empty: t('No items.'),
          );
        },
      );

  Widget _card(l.Rec s) => Panel(
        faded: s['active'] != true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(val(s['name']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            StatusTag(l.stockLevel(s)),
          ]),
          Text([t(_types[s['type']] ?? ''), if (s['certified'] == true) t('KVK certified'), if (s['active'] != true) t('Hidden')].join(' · '), style: muted),
          const SizedBox(height: 10),
          Wrap(spacing: 22, runSpacing: 6, children: [
            Fact(t('In stock'), '${l.tidy(s['quantity'] as num)} ${val(s['unit'])}'),
            Fact(t('Reorder level'), '${l.tidy(s['reorder_level'] as num)}'),
            Fact(t('Price'), '${inr(s['price_per_unit'])}/${val(s['unit'])}'),
          ]),
          ButtonRow([
            FilledButton(onPressed: () => _adjust(s, true), child: Text('+ ${t('Receive')}')),
            OutlinedButton(onPressed: () => _adjust(s, false), child: Text('− ${t('Issue')}')),
            TextButton(onPressed: () => _history(s), child: Text(t('History'))),
            if (backend.canEdit) TextButton(onPressed: () => _edit(s), child: Text(t('Edit'))),
          ]),
        ]),
      );

  void _adjust(l.Rec s, bool add) => formSheet(
        context,
        t(add ? 'Receive: {name}' : 'Issue: {name}', {'name': val(s['name'])}),
        submit: t(add ? 'Add to stock' : 'Remove from stock'),
        items: [
          Text(t('Current stock: {n} {unit}', {'n': l.tidy(s['quantity'] as num), 'unit': val(s['unit'])}), style: const TextStyle(color: C.muted)),
          F('qty', t('Quantity ({unit})', {'unit': val(s['unit'])}), kind: Kind.number, required: true),
          F('reason', t('Reason'), kind: Kind.pick, initial: add ? 'received' : 'sold', options: [
            for (final r in add ? const ['received'] : const ['sold', 'issued', 'damaged', 'correction']) (r, t(_reasons[r]!)),
          ]),
          F('note', t('Note (optional)'), hint: t('e.g. invoice no., farmer name')),
        ],
        onSubmit: (v) {
          final qty = l.parseNum(v['qty']) ?? 0;
          return backend.adjustStock(s['id'] as String, add ? qty : -qty, v['reason'] as String, v['note'] as String);
        },
      );

  void _edit(l.Rec s) {
    final id = s['id'] as String?;
    formSheet(
      context,
      id == null ? t('Add stock item') : t('Edit {name}', {'name': val(s['name'])}),
      items: [
        F('name', t('Name'), initial: s['name'], required: true),
        F('type', t('Type'), kind: Kind.pick, initial: s['type'], required: true, options: [for (final e in _types.entries) (e.key, t(e.value))]),
        F('unit', t('Unit'), initial: s['unit'], required: true, hint: t('kg, packet, litre')),
        if (id == null) F('quantity', t('Opening quantity'), kind: Kind.number, initial: 0),
        F('price_per_unit', t('Price per unit (₹)'), kind: Kind.number, initial: s['price_per_unit']),
        F('reorder_level', t('Reorder level'), kind: Kind.number, initial: s['reorder_level']),
        F('certified', t('KVK certified'), kind: Kind.check, initial: s['certified']),
        F('active', t('Show to farmers'), kind: Kind.check, initial: s['active']),
      ],
      onSubmit: (v) => backend.saveStock(id, v),
    );
  }

  void _history(l.Rec s) => showSheet(
        context,
        t('Stock history: {name}', {'name': val(s['name'])}),
        (_) => Live<List<l.Rec>>(
          id: s['id'] as String,
          open: () => backend.movements(s['id'] as String),
          builder: (context, rows, _) => rows.isEmpty
              ? Empty(t('No movements yet.'))
              : Column(children: [for (final m in rows) _movement(m, s)]),
        ),
      );

  Widget _movement(l.Rec m, l.Rec s) {
    final change = l.tidy(m['change'] as num);
    final at = DateTime.parse(m['created_at'] as String).toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t(_reasons[m['reason']] ?? '${m['reason']}'), style: bold),
            if (l.blankToNull(m['note']) != null) Text('${m['note']}'),
            Text('${fmtDate(at)} ${at.substring(0, 4)}, ${at.substring(11, 16)} · ${m['user_name'] ?? ''}', style: muted),
          ]),
        ),
        Text('${change > 0 ? '+' : ''}$change ${val(s['unit'])}', style: TextStyle(fontWeight: FontWeight.w700, color: change > 0 ? C.green : C.red)),
      ]),
    );
  }
}
