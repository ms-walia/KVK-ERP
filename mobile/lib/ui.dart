// Shared look and building blocks: colours, live lists, cards, status badges and forms.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'backend.dart';
import 'i18n.dart';
import 'logic.dart';

// Same colours as the web ERP (src/erp/styles.css).
abstract final class C {
  static const bg = Color(0xFFF5F6F1), ink = Color(0xFF1D2A1F), muted = Color(0xFF66705F), line = Color(0xFFE2E5DC);
  static const green = Color(0xFF2F7D32), greenD = Color(0xFF1F5D23), greenL = Color(0xFFE7F3E4), side = Color(0xFF183A1C);
  static const amber = Color(0xFF8F5500), amberL = Color(0xFFFFF3DC), red = Color(0xFFB3261E), redL = Color(0xFFFDE8E6);
  static const blue = Color(0xFF1C5FA8), blueL = Color(0xFFE5EFFA), purple = Color(0xFF6A3AA8), purpleL = Color(0xFFEFE5FA);
  static const greyL = Color(0xFFECEEE8), grey = Color(0xFF4C5547);
}

ThemeData erpTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.green).copyWith(
      primary: C.green, onPrimary: Colors.white, surface: Colors.white, onSurface: C.ink, onSurfaceVariant: C.muted, error: C.red, outlineVariant: C.line);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: C.ink, surfaceTintColor: Colors.transparent, shape: Border(bottom: BorderSide(color: C.line))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape, minimumSize: const Size(64, 44))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: shape, minimumSize: const Size(64, 44), foregroundColor: C.ink, side: const BorderSide(color: Color(0xFFCFD4C8)))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFB9C0B0))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFB9C0B0))),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: C.greenL),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
  );
}

const muted = TextStyle(color: C.muted, fontSize: 13);
const bold = TextStyle(fontWeight: FontWeight.w600);

// ---------------- small parts ----------------
class Tag extends StatelessWidget {
  const Tag(this.text, this.color, this.background, {super.key});
  final String text;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

const _status = {
  'requested': ('Requested', C.amber, C.amberL), 'approved': ('Approved', C.blue, C.blueL), 'rejected': ('Rejected', C.red, C.redL),
  'cancelled': ('Cancelled', C.grey, C.greyL), 'issued': ('Out with farmer', C.purple, C.purpleL), 'returned': ('Returned', C.greenD, C.greenL),
  'pending': ('Needs verification', C.amber, C.amberL), 'verified': ('Verified', C.greenD, C.greenL), 'new': ('Profile incomplete', C.grey, C.greyL),
  'in': ('In stock', C.greenD, C.greenL), 'low': ('Low', C.amber, C.amberL), 'out': ('Out of stock', C.red, C.redL),
};

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final Object? status;
  @override
  Widget build(BuildContext context) {
    final s = _status[status] ?? ('$status', C.grey, C.greyL);
    return Tag(t(s.$1), s.$2, s.$3);
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color = Colors.white, this.onTap, this.faded = false});
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final bool faded;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: faded ? .6 : 1,
        child: Material(
          color: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: C.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(14), child: child)),
        ),
      );
}

class ErrorNote extends StatelessWidget {
  const ErrorNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.redL, borderRadius: BorderRadius.circular(10)),
          child: Text(msg(text), style: const TextStyle(color: C.red)),
        ),
      );
}

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Center(child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.muted))),
      );
}

/// A label and its value on one line.
class Fact extends StatelessWidget {
  const Fact(this.label, this.value, {super.key, this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
        Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
      ]);
}

void showError(BuildContext context, Object error, [String prefix = '']) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(backgroundColor: C.red, content: Text('$prefix${msg(errorText(error))}')));
}

/// A button that waits for its action, cannot be pressed twice, and shows what went wrong.
class ActionButton extends StatefulWidget {
  const ActionButton(this.label, this.action, {super.key, this.primary = false, this.enabled = true, this.errorPrefix = ''});
  final String label, errorPrefix;
  final FutureOr<void> Function() action;
  final bool primary, enabled;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;
  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.action();
    } catch (e) {
      if (mounted) showError(context, e, widget.errorPrefix);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.enabled && !_busy ? _run : null;
    final child = _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.label);
    return widget.primary ? FilledButton(onPressed: onPressed, child: child) : OutlinedButton(onPressed: onPressed, child: child);
  }
}

class ButtonRow extends StatelessWidget {
  const ButtonRow(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => children.isEmpty
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 8, runSpacing: 8, children: children));
}

class Tabs extends StatelessWidget {
  const Tabs({super.key, required this.value, required this.options, required this.onChange});
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (k, label) in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: k == value,
                showCheckmark: false,
                selectedColor: C.greenL,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(color: k == value ? C.greenD : C.muted, fontWeight: k == value ? FontWeight.w600 : FontWeight.w400),
                side: BorderSide(color: k == value ? C.green : C.line),
                onSelected: (_) => onChange(k),
              ),
            ),
        ]),
      );
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChange, this.autofocus = false});
  final String hint;
  final ValueChanged<String> onChange;
  final bool autofocus;
  @override
  Widget build(BuildContext context) => TextField(
        autofocus: autofocus,
        decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search), isDense: true),
        onChanged: (v) => onChange(v.trim().toLowerCase()),
      );
}

// ---------------- live data ----------------
/// Shows a live stream with loading, error and retry. A new [id] starts it again.
class Live<T> extends StatefulWidget {
  const Live({super.key, required this.id, required this.open, required this.builder});
  final String id;
  final Stream<T> Function() open;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  @override
  State<Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<Live<T>> {
  StreamSubscription<T>? _sub;
  T? _data;
  Object? _error;
  Completer<void>? _waiting;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(Live<T> old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _data = null;
      _start();
    }
  }

  void _start() {
    _sub?.cancel().ignore(); // the page no longer needs it, so a late refusal does not matter
    _error = null;
    void done() {
      if (_waiting?.isCompleted == false) _waiting!.complete();
    }

    void fail(Object e) {
      done();
      if (mounted) setState(() => _error = e);
    }

    try {
      _sub = widget.open().listen((d) {
        done();
        if (!mounted) return;
        setState(() {
          _data = d;
          _error = null;
        });
      }, onError: fail);
    } catch (e) {
      _error = e;
    }
  }

  Future<void> _reload() {
    _waiting = Completer();
    setState(_start);
    return _waiting!.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  @override
  void dispose() {
    _sub?.cancel().ignore(); // the page no longer needs it, so a late refusal does not matter
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null && _error == null) {
      return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
    }
    final error = _error == null
        ? null
        : Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ErrorNote(errorText(_error!)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _reload, child: Text(t('Try again'))),
            ]),
          );
    if (data == null) return error!;
    final body = widget.builder(context, data, _reload);
    return error == null ? body : Column(children: [error, Expanded(child: body)]);
  }
}

/// A page of cards that only builds what is on screen: two or three columns on tablets.
class CardList extends StatelessWidget {
  const CardList({super.key, this.header = const [], required this.count, required this.card, required this.empty, this.footer, this.reload});
  final List<Widget> header;
  final int count;
  final Widget Function(int index) card;
  final String empty;
  final Widget? footer;
  final Future<void> Function()? reload;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = (box.maxWidth / 420).floor().clamp(1, 3);
        final rows = (count / columns).ceil();
        final list = ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: header.length + (count == 0 ? 1 : rows) + 1,
          itemBuilder: (context, n) {
            if (n < header.length) return Padding(padding: const EdgeInsets.only(bottom: 12), child: header[n]);
            final row = n - header.length;
            if (count == 0 && row == 0) return Empty(empty);
            if (row >= (count == 0 ? 1 : rows)) return footer ?? const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  Expanded(child: row * columns + c < count ? card(row * columns + c) : const SizedBox.shrink()),
                ],
              ]),
            );
          },
        );
        return reload == null ? list : RefreshIndicator(onRefresh: reload!, child: list);
      });
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.button, this.onPressed});
  final String text;
  final String? button;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Semantics(header: true, child: Text(text, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700))),
          if (button != null) FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.add, size: 20), label: Text(button!)),
        ],
      );
}

// ---------------- forms ----------------
enum Kind { text, email, password, number, whole, lines, pick, check, date }

/// One form field. Values are handed to onSubmit by [name].
class F {
  const F(this.name, this.label, {this.kind = Kind.text, this.initial, this.required = false, this.options = const [], this.hint, this.suggestions = const []});
  final String name, label;
  final Kind kind;
  final Object? initial;
  final bool required;
  final List<(String, String)> options;
  final String? hint;
  final List<String> suggestions;
}

/// Fields, an error message and a submit button. Items are [F] or plain widgets.
class ErpForm extends StatefulWidget {
  const ErpForm({super.key, required this.items, required this.submitLabel, required this.onSubmit, this.danger = false});
  final List<Object> items;
  final String submitLabel;
  final Future<void> Function(Rec values) onSubmit;
  final bool danger;
  @override
  State<ErpForm> createState() => _ErpFormState();
}

class _ErpFormState extends State<ErpForm> {
  final _form = GlobalKey<FormState>();
  final _text = <String, TextEditingController>{};
  final _other = <String, Object?>{};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final f in widget.items.whereType<F>()) {
      if (f.kind == Kind.pick || f.kind == Kind.check || f.kind == Kind.date) {
        _other[f.name] = f.initial;
      } else {
        _text[f.name] = TextEditingController(text: '${f.initial ?? ''}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
        _busy = true;
        _error = null;
      });
    try {
      await widget.onSubmit({for (final e in _text.entries) e.key: e.value.text, ..._other});
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  String? _check(F f, String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return f.required ? t('Please fill this in') : null;
    final n = parseNum(s);
    if (f.kind == Kind.number && (n == null || n < 0)) return t('Enter a number');
    if (f.kind == Kind.whole && (n is! int || n < 0)) return t('Enter a number');
    return null;
  }

  Widget _field(F f) {
    final decoration = InputDecoration(labelText: f.label, hintText: f.hint, hintMaxLines: 2);
    switch (f.kind) {
      case Kind.check:
        return CheckboxListTile(
          value: _other[f.name] == true,
          onChanged: (v) => setState(() => _other[f.name] = v),
          title: Text(f.label),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
      case Kind.pick:
        final value = _other[f.name] as String?;
        return DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: decoration,
          validator: (v) => f.required && v == null ? t('Please fill this in') : null,
          items: [
            for (final (k, label) in [...f.options, if (value != null && !f.options.any((o) => o.$1 == value)) (value, val(value))])
              DropdownMenuItem(value: k, child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _other[f.name] = v),
        );
      case Kind.date:
        final value = _other[f.name] as String?;
        return FormField<String>(
          validator: (_) => f.required && _other[f.name] == null ? t('Please fill this in') : null,
          builder: (state) => InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse(value ?? '') ?? DateTime.parse(todayIST()),
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _other[f.name] = isoDate(d));
            },
            child: InputDecorator(
              isEmpty: value == null,
              decoration: decoration.copyWith(
                errorText: state.errorText,
                suffixIcon: value == null || f.required
                    ? const Icon(Icons.calendar_today, size: 20)
                    : IconButton(icon: const Icon(Icons.close), tooltip: t('Clear'), onPressed: () => setState(() => _other[f.name] = null)),
              ),
              child: value == null ? null : Text('${fmtDate(value)} ${value.substring(0, 4)}'),
            ),
          ),
        );
      default:
        final c = _text[f.name]!;
        final many = f.kind == Kind.lines;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextFormField(
            controller: c,
            decoration: decoration,
            obscureText: f.kind == Kind.password,
            autocorrect: f.kind == Kind.text || many,
            minLines: many ? 3 : null,
            maxLines: many ? 10 : 1,
            autofillHints: switch (f.kind) { Kind.email => const [AutofillHints.username], Kind.password => const [AutofillHints.password], _ => null },
            keyboardType: switch (f.kind) {
              Kind.email => TextInputType.emailAddress,
              Kind.number => const TextInputType.numberWithOptions(decimal: true),
              Kind.whole => TextInputType.number,
              Kind.lines => TextInputType.multiline,
              _ => null,
            },
            validator: (v) => _check(f, v),
            onFieldSubmitted: f.kind == Kind.password ? (_) => _submit() : null,
          ),
          if (f.suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 6, children: [
                for (final s in f.suggestions) ActionChip(label: Text(val(s)), visualDensity: VisualDensity.compact, onPressed: () => c.text = s),
              ]),
            ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            for (final i in widget.items) Padding(padding: const EdgeInsets.only(bottom: 14), child: i is F ? _field(i) : i as Widget),
            if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: ErrorNote(_error!)),
            FilledButton(
              style: widget.danger ? FilledButton.styleFrom(backgroundColor: C.red) : null,
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? t('Saving…') : widget.submitLabel),
            ),
          ]),
        ),
      );
}

/// A sheet that slides up over the page.
Future<void> showSheet(BuildContext context, String title, WidgetBuilder body) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
              child: Row(children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: t('Close')),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 20), child: body(context))),
          ]),
        ),
      ),
    );

/// A form in a sheet, which closes once the save has gone through.
Future<void> formSheet(BuildContext context, String title,
        {required List<Object> items, String? submit, required Future<void> Function(Rec values) onSubmit, bool danger = false, Widget? footer}) =>
    showSheet(
      context,
      title,
      (sheet) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ErpForm(
          items: items,
          submitLabel: submit ?? t('Save'),
          danger: danger,
          onSubmit: (v) async {
            await onSubmit(v);
            if (sheet.mounted) Navigator.pop(sheet);
          },
        ),
        ?footer,
      ]),
    );
