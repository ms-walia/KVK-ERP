import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../main.dart' show backend;
import '../ui.dart';

class Login extends StatefulWidget {
  const Login({super.key, this.error});
  final String? error;
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  bool _setupOpen = false; // true only on a new installation without a national admin
  bool _showSetup = false;

  @override
  void initState() {
    super.initState();
    backend.setupDone().then((done) {
      if (mounted) setState(() => _setupOpen = !done);
    }, onError: (_) {});
  }

  void _resetPassword() => formSheet(
        context,
        t('Forgot password?'),
        items: [F('email', t('Email'), kind: Kind.email, required: true)],
        submit: t('Forgot password?'),
        onSubmit: (v) async {
          await backend.auth.sendPasswordResetEmail(email: (v['email'] as String).trim());
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Password reset email sent.'))));
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.side,
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.side, C.green])),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Material(
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(padding: const EdgeInsets.all(24), child: _showSetup ? _setup() : _signIn()),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _signIn() => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        const LanguagePicker(),
        const SizedBox(height: 12),
        Text('🌾 ${t('KVK ERP')}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(t('Krishi Vigyan Kendra staff sign-in'), style: const TextStyle(color: C.muted)),
        const SizedBox(height: 20),
        if (widget.error != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: ErrorNote(widget.error!)),
        ErpForm(
          submitLabel: t('Sign in'),
          items: [
            F('email', t('Email'), kind: Kind.email, required: true),
            F('password', t('Password'), kind: Kind.password, required: true),
          ],
          onSubmit: (v) => backend.signIn(v['email'] as String, v['password'] as String),
        ),
        const SizedBox(height: 6),
        TextButton(onPressed: _resetPassword, child: Text(t('Forgot password?'))),
        if (_setupOpen)
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(t('New installation?'), style: muted),
            TextButton(onPressed: () => setState(() => _showSetup = true), child: Text(t('Set up the national admin'))),
          ]),
      ]);

  Widget _setup() => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('🌾 ${t('First-time setup')}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(t('Create the national admin account. This works only once; after that, admins create all other accounts.'), style: muted),
        const SizedBox(height: 18),
        ErpForm(
          submitLabel: t('Create admin account'),
          items: [
            F('name', t('Your name'), required: true),
            F('email', t('Email'), kind: Kind.email, required: true),
            F('password', t('Password (8+ characters)'), kind: Kind.password, required: true),
          ],
          onSubmit: (v) => backend.claimAdmin(v['name'] as String, v['email'] as String, v['password'] as String),
        ),
        TextButton(onPressed: () => setState(() => _showSetup = false), child: Text(t('Back to sign in'))),
      ]);
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: t('Language'),
        onSelected: setLang,
        itemBuilder: (_) => [
          for (final (code, name) in languages) CheckedPopupMenuItem(value: code, checked: code == lang.value, child: Text(name)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.translate, size: 20, color: C.greenD),
            const SizedBox(width: 6),
            Text(languages.firstWhere((l) => l.$1 == lang.value).$2, style: const TextStyle(color: C.greenD, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}
