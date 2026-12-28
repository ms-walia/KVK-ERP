import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../shell.dart' show openKvk;
import '../ui.dart';

bool _matches(l.Rec k, String q) => q.isEmpty || '${k['name']} ${k['district']} ${k['state']} ${k['code']}'.toLowerCase().contains(q);

/// Every KVK in India, for national admins.
class Kvks extends StatefulWidget {
  const Kvks({super.key});
  @override
  State<Kvks> createState() => _KvksState();
}

class _KvksState extends State<Kvks> {
  String _q = '';

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PageTitle(t('KVKs'), button: t('Add KVK'), onPressed: () => _edit({'active': true})),
            const SizedBox(height: 10),
            SearchField(hint: t('Search'), onChange: (v) => setState(() => _q = v)),
          ]),
        ),
        Expanded(
          child: Live<List<l.Rec>>(
            id: 'kvks',
            open: backend.kvks,
            builder: (context, all, reload) {
              final rows = [for (final k in all) if (_matches(k, _q)) k];
              return CardList(
                reload: reload,
                count: rows.length,
                card: (i) => _card(rows[i]),
                empty: t('None.'),
                footer: Align(
                  alignment: Alignment.centerLeft,
                  child: ActionButton(t('Load sample KVKs'), () async {
                    final n = await backend.loadSamples();
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Added {n} sample KVKs', {'n': n}))));
                  }),
                ),
              );
            },
          ),
        ),
      ]);

  Widget _card(l.Rec k) => Panel(
        faded: k['active'] != true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(val(k['name']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            Text('${k['code']}', style: muted),
          ]),
          Text('${val(k['district'])}, ${val(k['state'])}'),
          Text([k['phone'], k['host_institution']].where((x) => l.blankToNull(x) != null).join(' · '), style: muted),
          ButtonRow([
            FilledButton(onPressed: () => openKvk(k['id'] as String), child: Text(t('Open'))),
            OutlinedButton(onPressed: () => _edit(k), child: Text(t('Edit'))),
          ]),
        ]),
      );

  void _edit(l.Rec k) {
    final id = k['id'] as String?;
    formSheet(
      context,
      id == null ? t('Add KVK') : t('Edit {name}', {'name': val(k['name'])}),
      items: [
        if (id == null) F('code', t('Code'), required: true, hint: 'PB-LDH'),
        F('name', t('Name'), initial: k['name'], required: true),
        F('state', t('State'), initial: k['state'], required: true),
        F('district', t('District'), initial: k['district'], required: true),
        F('address', t('Address'), initial: k['address']),
        F('phone', t('Phone'), initial: k['phone']),
        F('host_institution', t('Host institution'), initial: k['host_institution']),
        F('active', t('Active'), kind: Kind.check, initial: k['active']),
      ],
      onSubmit: (v) => backend.saveKvk(id, v),
    );
  }
}

/// Opened from the top bar to switch KVK.
class KvkPicker extends StatefulWidget {
  const KvkPicker({super.key});
  @override
  State<KvkPicker> createState() => _KvkPickerState();
}

class _KvkPickerState extends State<KvkPicker> {
  String _q = '';
  void _pick(String? id) {
    Navigator.pop(context);
    openKvk(id);
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        SearchField(hint: t('Search'), onChange: (v) => setState(() => _q = v)),
        const SizedBox(height: 8),
        ListTile(title: Text(t('All India (national view)')), selected: backend.adminKvk == null, onTap: () => _pick(null)),
        const Divider(),
        SizedBox(
          height: 360,
          child: Live<List<l.Rec>>(
            id: 'picker',
            open: backend.kvks,
            builder: (context, all, _) {
              final rows = [for (final k in all) if (_matches(k, _q)) k];
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(val(rows[i]['name'])),
                  subtitle: Text('${val(rows[i]['district'])}, ${val(rows[i]['state'])}'),
                  selected: rows[i]['id'] == backend.adminKvk,
                  onTap: () => _pick(rows[i]['id'] as String),
                ),
              );
            },
          ),
        ),
      ]);
}
