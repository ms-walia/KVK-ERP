import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../shell.dart' show roleLabel;
import '../ui.dart';

class Staff extends StatelessWidget {
  const Staff({super.key});

  @override
  Widget build(BuildContext context) => Live<List<l.Rec>>(
        id: 'staff',
        open: backend.staff,
        builder: (context, rows, reload) => CardList(
          reload: reload,
          header: [PageTitle(t('Staff accounts'), button: t('Add staff'), onPressed: () => _add(context))],
          count: rows.length,
          card: (i) => _card(rows[i]),
          empty: t('None.'),
        ),
      );

  Widget _card(l.Rec u) {
    final active = u['active'] == true;
    return Panel(
      faded: !active,
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${u['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text('${u['email']}', style: muted),
            Text(t(roleLabel[u['role']] ?? '${u['role']}')),
          ]),
        ),
        if (u['id'] != backend.me['id'] && (backend.isAdmin || u['role'] == 'staff'))
          ActionButton(t(active ? 'Deactivate' : 'Activate'), () => backend.setStaffActive(u, !active)),
      ]),
    );
  }

  void _add(BuildContext context) => formSheet(
        context,
        t('Add staff account'),
        items: [
          F('name', t('Name'), required: true),
          F('email', t('Email'), kind: Kind.email, required: true),
          F('password', t('Temporary password (8+ characters)'), required: true),
          F('role', t('Role'), kind: Kind.pick, initial: 'staff', options: [
            ('staff', t('Staff (bookings, stock movements, verification)')),
            if (backend.isAdmin) ('manager', t('KVK manager (also edits catalogue and staff)')),
            if (backend.isAdmin) ('admin', t('National admin')),
          ]),
        ],
        onSubmit: backend.addStaff,
      );
}
