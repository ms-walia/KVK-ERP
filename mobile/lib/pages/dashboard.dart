import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../logic.dart' as l;
import '../main.dart' show backend;
import '../shell.dart' show go;
import '../ui.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) => backend.kvkId == null
      ? Live<l.Rec>(id: 'national', open: () => Stream.fromFuture(backend.nationalDashboard()), builder: _national)
      : Live<l.Rec>(id: '${backend.kvkId}', open: backend.kvkDashboard, builder: _kvk);

  Widget _page(List<Widget> children, Future<void> Function() reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 14, 16, 32), children: children),
      );

  Widget _national(BuildContext context, l.Rec d, Future<void> Function() reload) => _page([
        PageTitle(t('National overview')),
        const SizedBox(height: 14),
        _Stats([
          _Stat(t('Active KVKs'), '${d['kvks']}', onTap: () => go('kvks')),
          _Stat(t('Verified farmers'), '${d['farmers_verified']}'),
          _Stat(t('Farmers awaiting verification'), '${d['farmers_pending']}', warn: d['farmers_pending'] > 0),
          _Stat(t('Booking requests'), '${d['bookings_requested']}', warn: d['bookings_requested'] > 0),
          _Stat(t('Equipment out now'), '${d['equipment_out']}'),
          _Stat(t('Rental income this month'), inr(d['revenue_month'])),
        ]),
        const SizedBox(height: 16),
        _Section(t('KVKs by state'), [
          for (final s in d['by_state'] as List<MapEntry<String, int>>) _line(Text(val(s.key)), Text('${s.value}', style: bold)),
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('Choose a KVK in the top bar to manage its inventory and bookings.'), style: muted)),
        ], ''),
      ], reload);

  Widget _kvk(BuildContext context, l.Rec d, Future<void> Function() reload) {
    List<Widget> due(String key, String date) => [
          for (final b in d[key] as List<l.Rec>)
            _line(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${val(b['equipment_name'])}${b['qty'] > 1 ? ' ×${b['qty']}' : ''}', style: bold),
                Text('${b['farmer_name']} · ${b['phone']}', style: muted),
              ]),
              Text(fmtDate(b[date])),
              onTap: () => go('bookings'),
            ),
        ];
    return _page([
      PageTitle(t('Dashboard')),
      const SizedBox(height: 14),
      _Stats([
        _Stat(t('Booking requests to review'), '${d['bookings_requested']}', warn: d['bookings_requested'] > 0, onTap: () => go('bookings')),
        _Stat(t('Farmers to verify'), '${d['farmers_pending']}', warn: d['farmers_pending'] > 0, onTap: () => go('farmers')),
        if (d['trainings_proposed'] > 0)
          _Stat(t('Training proposals to approve'), '${d['trainings_proposed']}', warn: true, onTap: () => go('trainings')),
        _Stat(t('Equipment out now'), '${d['equipment_out']}', onTap: () => go('equipment')),
        _Stat(t('Overdue returns'), '${d['overdue']}', bad: d['overdue'] > 0, onTap: () => go('bookings')),
        _Stat(t('Verified farmers'), '${d['farmers_verified']}', onTap: () => go('farmers')),
        _Stat(t('Rental income this month'), inr(d['revenue_month'])),
      ]),
      const SizedBox(height: 16),
      _Section(t('Due for pickup'), due('pickups', 'start_date'), t('No pickups due.')),
      const SizedBox(height: 12),
      _Section(t('Due back'), due('returns', 'end_date'), t('Nothing due back.')),
      const SizedBox(height: 12),
      _Section(t('Low or out of stock'), [
        for (final s in d['low_stock'] as List<l.Rec>)
          _line(
            Text(val(s['name'])),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${l.tidy(s['quantity'] as num)} ${val(s['unit'])}', style: bold),
              const SizedBox(width: 8),
              StatusTag(l.stockLevel(s)),
            ]),
            onTap: () => go('stock'),
          ),
      ], t('All stock above reorder level.')),
    ], reload);
  }

  Widget _line(Widget left, Widget right, {VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [Expanded(child: left), const SizedBox(width: 10), right]),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.rows, this.empty);
  final String title, empty;
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          if (rows.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(empty, style: const TextStyle(color: C.muted))),
          for (final (i, r) in rows.indexed) ...[if (i > 0) const Divider(), r],
        ]),
      );
}

class _Stat {
  const _Stat(this.label, this.value, {this.warn = false, this.bad = false, this.onTap});
  final String label, value;
  final bool warn, bad;
  final VoidCallback? onTap;
}

class _Stats extends StatelessWidget {
  const _Stats(this.stats);
  final List<_Stat> stats;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = (box.maxWidth / 170).floor().clamp(2, 4);
        return Column(children: [
          for (var i = 0; i < stats.length; i += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 10),
                    Expanded(child: i + c < stats.length ? _tile(stats[i + c]) : const SizedBox.shrink()),
                  ],
                ]),
              ),
            ),
        ]);
      });

  Widget _tile(_Stat s) => Panel(
        color: s.bad ? C.redL : s.warn ? C.amberL : Colors.white,
        onTap: s.onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(s.label, style: muted),
        ]),
      );
}
