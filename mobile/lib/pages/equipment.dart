import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../ui.dart';

class Equipment extends StatelessWidget {
  const Equipment({super.key});

  @override
  Widget build(BuildContext context) => Live<List<l.Rec>>(
        id: 'equipment',
        open: backend.equipment,
        builder: (context, rows, reload) => CardList(
          reload: reload,
          header: [
            PageTitle(t('Rental equipment'),
                button: backend.canEdit ? t('Add equipment') : null,
                onPressed: () => _edit(context, {'active': true, 'total_qty': 1, 'max_days': 3, 'daily_rate': 0, 'category': 'Tillage'})),
          ],
          count: rows.length,
          card: (i) => _card(context, rows[i]),
          empty: t('No equipment yet. Add the machines this KVK rents out.'),
        ),
      );

  Widget _card(BuildContext context, l.Rec e) => Panel(
        faded: e['active'] != true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(val(e['name']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            if (e['active'] != true) Tag(t('Hidden'), C.grey, C.greyL),
          ]),
          Text([val(e['category']), val(e['description'])].where((x) => x.isNotEmpty).join(' · '), style: muted),
          const SizedBox(height: 10),
          Wrap(spacing: 22, runSpacing: 6, children: [
            Fact(t('Free today'), '${e['available_today']} / ${e['total_qty']}', color: e['available_today'] > 0 ? C.green : C.red),
            Fact(t('Out'), '${l.tidy(e['out_now'] as num)}'),
            Fact(t('Rate / day'), inr(e['daily_rate'])),
          ]),
          if (e['pending_requests'] > 0)
            Padding(padding: const EdgeInsets.only(top: 8), child: Tag(t('{n} req.', {'n': e['pending_requests']}), C.amber, C.amberL)),
          ButtonRow([
            OutlinedButton(
                onPressed: () => showSheet(context, t('{name}: next 14 days', {'name': val(e['name'])}), (_) => _Calendar(e)), child: Text(t('Calendar'))),
            if (backend.canEdit) OutlinedButton(onPressed: () => _edit(context, e), child: Text(t('Edit'))),
          ]),
        ]),
      );

  void _edit(BuildContext context, l.Rec e) {
    final id = e['id'] as String?;
    formSheet(
      context,
      id == null ? t('Add equipment') : t('Edit {name}', {'name': val(e['name'])}),
      items: [
        F('name', t('Name'), initial: e['name'], required: true),
        F('category', t('Category'), kind: Kind.pick, initial: e['category'], required: true, options: [
          for (final c in shared['equipmentCategories'] as List) (c as String, val(c)),
        ]),
        F('description', t('Description'), initial: e['description']),
        F('daily_rate', t('Rent per day (₹)'), kind: Kind.number, initial: e['daily_rate'], required: true),
        F('total_qty', t('Units owned'), kind: Kind.whole, initial: e['total_qty'], required: true),
        F('max_days', t('Max days per booking'), kind: Kind.whole, initial: e['max_days'], required: true),
        F('active', t('Show to farmers'), kind: Kind.check, initial: e['active']),
      ],
      onSubmit: (v) => backend.saveEquipment(id, v),
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar(this.equipment);
  final l.Rec equipment;

  @override
  Widget build(BuildContext context) {
    final start = l.todayIST();
    final days = l.usage(equipment, start, l.addDays(start, 13));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth > 520 ? 7 : 4;
        final width = (box.maxWidth - 8 * (columns - 1)) / columns;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final d in days)
            Container(
              width: width,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              decoration: BoxDecoration(color: d.available == 0 ? C.redL : d.used > 0 ? C.amberL : C.greenL, borderRadius: BorderRadius.circular(10)),
              child: Column(children: [
                Text(fmtWeekday(d.date), style: const TextStyle(fontSize: 12)),
                Text(fmtDate(d.date), style: bold),
                Text(t('{n}/{total} free', {'n': d.available, 'total': equipment['total_qty']}), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
              ]),
            ),
        ]);
      }),
      const SizedBox(height: 18),
      Text(t('Bookings in this period'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      Live<List<l.Rec>>(
        id: equipment['id'] as String,
        open: () => backend.equipmentBookings(equipment['id'] as String),
        builder: (context, rows, _) => rows.isEmpty
            ? Empty(t('None.'))
            : Column(children: [
                for (final b in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${b['farmer_name']}${b['qty'] > 1 ? ' ×${b['qty']}' : ''}', style: bold),
                          Text('${fmtDate(b['start_date'])} – ${fmtDate(b['end_date'])}', style: muted),
                        ]),
                      ),
                      StatusTag(b['status']),
                    ]),
                  ),
              ]),
      ),
    ]);
  }
}
