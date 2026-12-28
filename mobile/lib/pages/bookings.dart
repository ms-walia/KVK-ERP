import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../ui.dart';

class Bookings extends StatefulWidget {
  const Bookings({super.key});
  @override
  State<Bookings> createState() => _BookingsState();
}

class _BookingsState extends State<Bookings> {
  String _tab = 'active';

  @override
  Widget build(BuildContext context) => Live<List<l.Rec>>(
        id: _tab,
        open: () => backend.bookings(_tab),
        builder: (context, rows, reload) => CardList(
          reload: reload,
          header: [
            PageTitle(t('Equipment bookings')),
            Tabs(value: _tab, onChange: (v) => setState(() => _tab = v), options: [
              ('active', t('Active')), ('requested', t('Requests')), ('issued', t('Out now')),
              ('returned', t('Returned')), ('rejected', t('Rejected')), ('cancelled', t('Cancelled')),
            ]),
          ],
          count: rows.length,
          card: (i) => _card(rows[i]),
          empty: t('No bookings here.'),
        ),
      );

  Widget _card(l.Rec b) {
    final id = b['id'] as String, status = b['status'];
    final name = '${val(b['equipment_name'])}${b['qty'] > 1 ? ' ×${b['qty']}' : ''}';
    final overdue = status == 'issued' && (b['end_date'] as String).compareTo(l.todayIST()) < 0;
    final free = b['available'] as int?;
    final fits = free != null && free >= (b['qty'] as num);
    Widget act(String label, Future<void> Function() action, {bool primary = false, bool enabled = true}) => ActionButton(label, action,
        primary: primary, enabled: enabled, errorPrefix: t('Booking {ref}: {error}', {'ref': b['ref'], 'error': ''}));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          StatusTag(status),
        ]),
        const SizedBox(height: 2),
        Text('${b['farmer_name']} · ${b['village'] ?? ''}', style: bold),
        Text('${b['phone'] ?? ''} · #${b['ref']}', style: muted),
        const SizedBox(height: 10),
        Wrap(spacing: 22, runSpacing: 6, children: [
          Fact(t('Dates'), '${fmtDate(b['start_date'])} – ${fmtDate(b['end_date'])}', color: overdue ? C.red : null),
          Fact(t('Amount'), inr(b['amount'])),
        ]),
        if (overdue) Padding(padding: const EdgeInsets.only(top: 8), child: Tag(t('Overdue'), C.red, C.redL)),
        if (status == 'requested' && free != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(fits ? t('{n} free on these dates', {'n': free}) : t('Clashes with approved booking'),
                style: TextStyle(color: fits ? C.green : C.red, fontWeight: FontWeight.w600)),
          ),
        if (l.blankToNull(b['farmer_note']) != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('“${b['farmer_note']}”')),
        if (l.blankToNull(b['staff_note']) != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${b['staff_note']}', style: muted)),
        ButtonRow([
          if (status == 'requested') ...[
            act(t('Approve'), () => backend.approveBooking(id), primary: true, enabled: fits),
            act(t('Reject'), () => _reject(b)),
          ],
          if (status == 'approved') ...[
            act(t('Hand over'), () => backend.issueBooking(id), primary: true),
            act(t('Cancel'), () => _reject(b)),
          ],
          if (status == 'issued') act(t('Mark returned'), () => _return(b), primary: true),
        ]),
      ]),
    );
  }

  Future<void> _reject(l.Rec b) => formSheet(
        context,
        t('Reject booking {ref}', {'ref': b['ref']}),
        danger: true,
        submit: t('Reject booking'),
        items: [
          F('note', t('Reason (shown to the farmer)'), kind: Kind.lines, required: true, hint: t('e.g. Machine under repair, please book after 5 Dec')),
        ],
        onSubmit: (v) => backend.rejectBooking(b['id'] as String, v['note'] as String),
      );

  Future<void> _return(l.Rec b) => formSheet(
        context,
        t('Return: {name}', {'name': val(b['equipment_name'])}),
        submit: t('Confirm return'),
        items: [
          F('condition', t('Condition'), kind: Kind.pick, initial: 'good', options: [
            ('good', t('Good')), ('minor_damage', t('Minor damage')), ('damaged', t('Damaged, needs repair')),
          ]),
          F('note', t('Note (optional)')),
        ],
        onSubmit: (v) => backend.returnBooking(b['id'] as String, v['condition'] as String, v['note'] as String),
      );
}
