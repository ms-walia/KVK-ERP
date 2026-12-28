import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../ui.dart';

class Farmers extends StatefulWidget {
  const Farmers({super.key});
  @override
  State<Farmers> createState() => _FarmersState();
}

class _FarmersState extends State<Farmers> {
  String _tab = 'pending', _q = '';

  @override
  Widget build(BuildContext context) => Column(children: [
        // Outside the live list so typing never loses the keyboard.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PageTitle(t('Farmers')),
            const SizedBox(height: 10),
            SearchField(hint: t('Search name, phone, village'), onChange: (v) => setState(() => _q = v)),
            const SizedBox(height: 10),
            Tabs(value: _tab, onChange: (v) => setState(() => _tab = v), options: [
              ('pending', t('Needs verification')), ('verified', t('Verified')), ('rejected', t('Rejected')), ('', t('All')),
            ]),
          ]),
        ),
        Expanded(
          child: Live<List<l.Rec>>(
            id: _tab,
            open: () => backend.farmers(_tab),
            builder: (context, all, reload) {
              final rows = [
                for (final f in all)
                  if (_q.isEmpty || '${f['name']} ${f['phone']} ${f['village']}'.toLowerCase().contains(_q)) f,
              ];
              return CardList(
                reload: reload,
                count: rows.length,
                card: (i) => _card(rows[i]),
                empty: t('No farmers here.'),
                footer: Text(
                    t("Check the farmer's Aadhaar or land record in person before verifying. Only verified farmers can book equipment."), style: muted),
              );
            },
          ),
        ),
      ]);

  Widget _card(l.Rec f) {
    final status = f['status'], id = f['id'] as String;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text('${f['name'] ?? '—'}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          StatusTag(status),
        ]),
        Text([f['phone'], f['village']].where((x) => x != null).join(' · '), style: muted),
        const SizedBox(height: 10),
        Wrap(spacing: 22, runSpacing: 6, children: [
          Fact(f['id_type'] == null ? t('ID') : val(f['id_type']), '•••• ${f['id_last4'] ?? '????'}'),
          Fact(t('Land'), f['land_acres'] == null ? '—' : t('{n} ac', {'n': l.tidy(f['land_acres'] as num)})),
          Fact(t('Bookings'), '${f['bookings']}'),
        ]),
        if (l.blankToNull(f['status_note']) != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${f['status_note']}', style: muted)),
        ButtonRow([
          if (status != 'verified' && status != 'new') ActionButton(t('Verify'), () => backend.verifyFarmer(id, 'verified'), primary: true),
          if (status != 'rejected' && status != 'new') OutlinedButton(onPressed: () => _reject(f), child: Text(t(status == 'verified' ? 'Revoke' : 'Reject'))),
        ]),
      ]),
    );
  }

  void _reject(l.Rec f) => formSheet(
        context,
        t('Reject {name}', {'name': f['name']}),
        danger: true,
        submit: t('Reject'),
        items: [
          F('note', t('Reason (shown to the farmer)'), kind: Kind.lines, required: true, hint: t('e.g. Please visit the KVK with your Aadhaar card')),
        ],
        onSubmit: (v) => backend.verifyFarmer(f['id'] as String, 'rejected', v['note'] as String),
      );
}
