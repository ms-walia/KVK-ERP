import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'backend.dart';
import 'i18n.dart';
import 'logic.dart' show offlineMessage;
import 'pages/login.dart';
import 'shell.dart';
import 'ui.dart';

late final Backend backend;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadI18n();
  backend = await Backend.connect();
  runApp(const KvkErp());
}

class KvkErp extends StatelessWidget {
  const KvkErp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: lang,
        builder: (context, code, _) => MaterialApp(
          title: 'KVK ERP',
          debugShowCheckedModeBanner: false,
          theme: erpTheme(),
          locale: Locale(code),
          supportedLocales: [for (final l in languages) Locale(l.$1)],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate,
          ],
          // Rebuilds every screen when the language changes, because screens read it through t().
          home: _Gate(key: ValueKey(code)),
        ),
      );
}

String? _signInError;

/// Checking the saved sign-in, then the login screen or the ERP.
class _Gate extends StatelessWidget {
  const _Gate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: backend.auth.authStateChanges(),
        builder: (context, s) {
          if (s.connectionState == ConnectionState.waiting) return const _Splash();
          final user = s.data;
          return user == null ? Login(error: _signInError) : _LoadMe(key: ValueKey(user.uid), id: user.uid);
        },
      );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(backgroundColor: C.side, body: Center(child: CircularProgressIndicator(color: Colors.white)));
}

class _LoadMe extends StatefulWidget {
  const _LoadMe({super.key, required this.id});
  final String id;
  @override
  State<_LoadMe> createState() => _LoadMeState();
}

class _LoadMeState extends State<_LoadMe> {
  Object? _error;
  late bool _ready = backend.me['id'] == widget.id;

  @override
  void initState() {
    super.initState();
    if (!_ready) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await backend.loadMe();
      _signInError = null;
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      final text = errorText(e);
      if (text != offlineMessage) {
        _signInError = text;
        await backend.signOut();
      } else if (mounted) {
        setState(() => _error = e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const Shell();
    if (_error == null) return const _Splash();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            ErrorNote(errorText(_error!)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: Text(t('Try again'))),
          ]),
        ),
      ),
    );
  }
}
