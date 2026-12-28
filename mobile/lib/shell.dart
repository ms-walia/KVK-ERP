// The frame around every page: top bar, bottom bar on phones, side menu on tablets.
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart' show offline;
import 'i18n.dart';
import 'main.dart' show backend;
import 'pages/bookings.dart';
import 'pages/dashboard.dart';
import 'pages/equipment.dart';
import 'pages/farmers.dart';
import 'pages/kvks.dart';
import 'pages/login.dart' show LanguagePicker;
import 'pages/staff.dart';
import 'pages/stock.dart';
import 'pages/trainings.dart';
import 'ui.dart';

const roleLabel = {'admin': 'National admin', 'manager': 'Manager', 'staff': 'Staff'};

const _pages = [
  ('dashboard', 'Dashboard', Icons.dashboard_outlined),
  ('bookings', 'Bookings', Icons.event_note_outlined),
  ('equipment', 'Equipment', Icons.agriculture_outlined),
  ('stock', 'Feeds & fertilizers', Icons.grass_outlined),
  ('trainings', 'Trainings', Icons.school_outlined),
  ('farmers', 'Farmers', Icons.people_outline),
  ('staff', 'Staff', Icons.badge_outlined),
  ('kvks', 'All KVKs', Icons.map_outlined),
];

/// The open page. Kept outside the widget so a language change stays on the same page.
final page = ValueNotifier<String>('dashboard');
void go(String p) => page.value = p;

const _kvkPref = 'admin-kvk';

Future<void> openKvk(String? id) async {
  backend.adminKvk = id;
  // Announce the change even when the page stays the same.
  _kvkChanged.value++;
  go(id == null ? 'kvks' : 'dashboard');
  final prefs = await SharedPreferences.getInstance();
  id == null ? await prefs.remove(_kvkPref) : await prefs.setString(_kvkPref, id);
}

final _kvkChanged = ValueNotifier<int>(0);

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  bool _ready = !backend.isAdmin || backend.adminKvk != null;
  List<Map<String, dynamic>>? _kvks;

  @override
  void initState() {
    super.initState();
    if (!_ready) _restoreKvk();
    if (backend.isAdmin) _loadKvks();
  }

  Future<void> _restoreKvk() async {
    backend.adminKvk = (await SharedPreferences.getInstance()).getString(_kvkPref);
    if (mounted) setState(() => _ready = true);
  }

  /// Names for the KVK picker in the top bar.
  Future<void> _loadKvks() async {
    try {
      final rows = await backend.kvks().first;
      if (mounted) setState(() => _kvks = rows);
    } catch (_) {/* the picker loads them again when it is opened */}
  }

  Future<void> _signOut() async {
    go('dashboard');
    await (await SharedPreferences.getInstance()).remove(_kvkPref);
    await backend.signOut();
  }

  String get _title {
    if (!backend.isAdmin) return val(backend.myKvk?['name']);
    if (backend.adminKvk == null) return t('All India (national view)');
    final k = _kvks?.where((k) => k['id'] == backend.adminKvk).firstOrNull;
    return k == null ? backend.adminKvk! : val(k['name']);
  }

  Widget _body(String p) {
    final needsKvk = const ['bookings', 'equipment', 'stock', 'trainings', 'farmers'].contains(p);
    if (needsKvk && backend.kvkId == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Empty(t('Choose a KVK in the top bar to see this page.')),
          FilledButton(onPressed: () => go('kvks'), child: Text(t('All KVKs'))),
        ]),
      );
    }
    final key = ValueKey('$p ${backend.kvkId}');
    return switch (p) {
      'bookings' => Bookings(key: key),
      'equipment' => Equipment(key: key),
      'stock' => Stock(key: key),
      'trainings' => Trainings(key: key),
      'farmers' => Farmers(key: key),
      'staff' when backend.canEdit => Staff(key: key),
      'kvks' when backend.isAdmin => Kvks(key: key),
      _ => Dashboard(key: key),
    };
  }

  Widget _menu(String current, {required bool fixed}) => Material(
        color: C.side,
        child: SafeArea(
          right: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
              child: Text('🌾 ${t('KVK ERP')}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                for (final (k, label, icon) in _pages)
                  if (k == 'kvks' ? backend.isAdmin : k != 'staff' || backend.canEdit)
                    ListTile(
                      leading: Icon(icon),
                      title: Text(t(label)),
                      selected: k == current,
                      iconColor: const Color(0xFFCFDCCB),
                      textColor: const Color(0xFFCFDCCB),
                      selectedColor: Colors.white,
                      selectedTileColor: const Color(0xFF2F6F35),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onTap: () {
                        if (!fixed) Navigator.pop(context);
                        go(k);
                      },
                    ),
              ]),
            ),
            const Divider(color: Color(0xFF2B5530)),
            ListTile(
              textColor: Colors.white,
              iconColor: const Color(0xFFCFDCCB),
              title: Text('${backend.me['name'] ?? ''}'),
              subtitle: Text(
                backend.isAdmin ? t('National admin') : '${t(roleLabel[backend.me['role']] ?? '')} · ${val(backend.myKvk?['name'])}',
                style: const TextStyle(color: Color(0xFFB5C7B1)),
              ),
              trailing: IconButton(icon: const Icon(Icons.logout), tooltip: t('Sign out'), onPressed: _signOut),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return ListenableBuilder(
      listenable: Listenable.merge([page, _kvkChanged]),
      builder: (context, _) {
        final current = page.value;
        final wide = MediaQuery.sizeOf(context).width >= 900;
        const tabs = ['dashboard', 'bookings', 'equipment', 'stock'];
        final tab = tabs.indexOf(current);
        final content = Column(children: [
          ValueListenableBuilder(
            valueListenable: offline,
            builder: (_, off, _) => off
                ? Container(
                    width: double.infinity,
                    color: C.amberL,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(t('No internet. Showing the last data received.'), style: const TextStyle(color: C.amber)),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(child: _body(current)),
        ]);
        return PopScope(
          canPop: current == 'dashboard',
          onPopInvokedWithResult: (popped, _) {
            if (!popped) go('dashboard');
          },
          child: Scaffold(
            key: _scaffold,
            drawer: wide ? null : Drawer(child: _menu(current, fixed: false)),
            appBar: AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: 16,
              title: backend.isAdmin
                  ? InkWell(
                      onTap: () => showSheet(context, t('All KVKs'), (_) => const KvkPicker()),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: Text(_title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                        const Icon(Icons.arrow_drop_down),
                      ]),
                    )
                  : Text(_title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              actions: const [LanguagePicker(), SizedBox(width: 8)],
            ),
            body: wide ? Row(children: [SizedBox(width: 250, child: _menu(current, fixed: true)), Expanded(child: content)]) : content,
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: tab < 0 ? 4 : tab,
                    onDestinationSelected: (i) => i == 4 ? _scaffold.currentState!.openDrawer() : go(tabs[i]),
                    destinations: [
                      for (final (k, label, icon) in _pages.take(4))
                        NavigationDestination(icon: Icon(icon), label: t(k == 'stock' ? 'Stock' : label)),
                      NavigationDestination(icon: const Icon(Icons.menu), label: t('More')),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
