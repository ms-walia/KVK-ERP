// Screen text, standard values, messages and dates in English, Hindi and Punjabi.
// The words come from the web ERP (assets/shared.json, written by `npm run flutter-data`), so the
// two always match. The English wording is the key: t('Add staff').
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

late Map<String, dynamic> shared;
late List<_Pattern> _patterns;
final lang = ValueNotifier<String>('en');
const _key = 'lang';

List<(String, String)> get languages => [for (final l in shared['langs'] as List) (l[0] as String, l[1] as String)];

Future<void> loadI18n() async {
  useShared(jsonDecode(await rootBundle.loadString('assets/shared.json')) as Map<String, dynamic>);
  final saved = (await SharedPreferences.getInstance()).getString(_key);
  lang.value = pickLang(saved, PlatformDispatcher.instance.locales.map((l) => l.languageCode));
}

@visibleForTesting
void useShared(Map<String, dynamic> data) {
  shared = data;
  _patterns = [for (final k in (data['messages'] as Map).keys) if ((k as String).contains('{')) _Pattern(k)];
}

/// The saved choice, else the phone's language, else English.
String pickLang(String? saved, Iterable<String> device) {
  final known = {for (final l in languages) l.$1};
  if (known.contains(saved)) return saved!;
  return device.firstWhere(known.contains, orElse: () => 'en');
}

Future<void> setLang(String l) async {
  lang.value = l;
  await (await SharedPreferences.getInstance()).setString(_key, l);
}

String fill(String s, Map<String, Object?> vars) =>
    s.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => vars.containsKey(m[1]) ? '${vars[m[1]]}' : m[0]!);

String? _find(String table, String key) => ((shared[table] as Map)[key] as Map?)?[lang.value] as String?;

/// Screen text.
String t(String key, [Map<String, Object?> vars = const {}]) => fill(_find('strings', key) ?? key, vars);

/// A value from the database. Standard ones are translated; anything typed by staff stays as typed.
String val(Object? value) {
  final text = value == null ? '' : '$value';
  if (text.isEmpty || lang.value == 'en') return text;
  final known = _find('terms', text);
  if (known != null) return known;
  final place = text.startsWith('KVK ') ? _find('terms', text.substring(4)) : null;
  return place == null ? text : '${lang.value == 'hi' ? 'केवीके' : 'ਕੇਵੀਕੇ'} $place';
}

class _Pattern {
  _Pattern(this.key)
      : names = [for (final m in RegExp(r'\{(\w+)\}').allMatches(key)) m[1]!],
        re = RegExp('^${key.splitMapJoin(RegExp(r'\{\w+\}'), onMatch: (_) => '(.+?)', onNonMatch: RegExp.escape)}\$');
  final String key;
  final List<String> names;
  final RegExp re;
}

/// An error message (always English in the code) in the chosen language.
String msg(String text) {
  if (lang.value == 'en') return text;
  final exact = _find('strings', text) ?? _find('messages', text);
  if (exact != null) return exact;
  for (final p in _patterns) {
    final m = p.re.firstMatch(text);
    if (m == null) continue;
    return fill(_find('messages', p.key)!, {
      for (final (i, n) in p.names.indexed) n: _find('fields', m[i + 1]!) ?? val(m[i + 1]),
    });
  }
  return text;
}

/// '2026-12-25' as '25 Dec'.
String fmtDate(Object? date) {
  final d = DateTime.tryParse('${date ?? ''}'.split('T').first);
  return d == null ? '' : '${d.day} ${shared['months'][lang.value][d.month - 1]}';
}

String fmtWeekday(String date) => shared['weekdays'][lang.value][DateTime.parse(date).weekday % 7] as String;

/// Rupees with Indian grouping: 1234567.5 as ₹12,34,567.5
String inr(Object? value) {
  final n = (value as num?) ?? 0;
  final parts = n.abs().toStringAsFixed(2).split('.');
  var head = parts[0];
  var tail = '';
  if (head.length > 3) {
    tail = ',${head.substring(head.length - 3)}';
    head = head.substring(0, head.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d\d)+$)'), (_) => ',');
  }
  final paise = parts[1].replaceFirst(RegExp(r'0+$'), '');
  return '${n < 0 ? '-' : ''}₹$head$tail${paise.isEmpty ? '' : '.$paise'}';
}
