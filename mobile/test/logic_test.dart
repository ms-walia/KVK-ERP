import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kvk_erp/i18n.dart';
import 'package:kvk_erp/logic.dart';

Matcher says(String text) => throwsA(isA<ApiError>().having((e) => e.message, 'message', text));

void main() {
  setUpAll(() => useShared(jsonDecode(File('assets/shared.json').readAsStringSync()) as Map<String, dynamic>));
  setUp(() => lang.value = 'en');

  test('dates', () {
    expect(addDays('2026-12-30', 3), '2027-01-02');
    expect(daysInclusive('2026-12-30', '2027-01-02'), 4);
    expect(isDate('2026-02-30'), isFalse);
    expect(isDate('2026-02-28'), isTrue);
    expect(nowIso(), matches(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$')); // as the web ERP stores it
  });

  test('free machines on a day: approved bookings count, the one being changed does not', () {
    final tractor = {
      'total_qty': 2,
      'holds': {
        'a': {'qty': 1, 's': '2026-12-01', 'e': '2026-12-03'},
        'b': {'qty': 1, 's': '2026-12-03', 'e': '2026-12-04'},
      },
    };
    expect(usage(tractor, '2026-12-01', '2026-12-05').map((d) => d.available), [1, 1, 0, 1, 2]);
    expect(minAvail(tractor, '2026-12-02', '2026-12-04'), 0);
    expect(minAvail(tractor, '2026-12-02', '2026-12-04', 'b'), 1);
  });

  test('stock levels and numbers', () {
    Map<String, dynamic> item(num q) => {'quantity': q, 'reorder_level': 10};
    expect([stockLevel(item(0)), stockLevel(item(10)), stockLevel(item(10.5))], ['out', 'low', 'in']);
    expect(tidy(5.0), isA<int>());
    expect(parseNum(' 2.5 '), 2.5);
    expect([parseNum(''), parseNum('abc'), parseNum('NaN')], [null, null, null]);
    expect(() => numOk('1.5', 'Quantity', whole: true), says('Quantity must be a whole number of at least 0'));
    expect(() => numOk('-1', 'Price'), says('Price must be a number of at least 0'));
  });

  test('training form', () {
    final f = {'title': ' Bee keeping ', 'category': 'Agriculture', 'start_date': '2027-01-10', 'steps': 'One\n\n Two ', 'seats': '', 'fee': '', 'active': true};
    final d = trainingData(f, shared['trainingCategories'] as List);
    expect(d['title'], 'Bee keeping');
    expect(d['end_date'], '2027-01-10');
    expect(d['steps'], ['One', 'Two']);
    expect([d['seats'], d['fee'], d['last_date']], [null, 0, null]);
    expect(() => trainingData({...f, 'end_date': '2027-01-09'}, ['Agriculture']), says('End date must be on or after the start date'));
    expect(() => trainingData({...f, 'last_date': '2027-01-11'}, ['Agriculture']), says('Last date to apply must be before the training ends'));
    expect(() => checkFormFile('form.exe', 10, 100), throwsA(isA<ApiError>()));
    expect(() => checkFormFile('form.pdf', 101, 100), throwsA(isA<ApiError>()));
    expect(checkFormLink('https://x.in/a/form.pdf?x=1', ''), {'url': 'https://x.in/a/form.pdf?x=1', 'name': 'form.pdf'});
    expect(() => checkFormLink('x.in', ''), says('The form link must start with https://'));
  });

  test('money, dates and values in each language', () {
    expect(inr(1234567.5), '₹12,34,567.5');
    expect(inr(100000), '₹1,00,000');
    expect(inr(999), '₹999');
    expect(inr(null), '₹0');
    expect(fmtDate('2026-12-25'), '25 Dec');
    lang.value = 'pa';
    expect(fmtDate('2026-12-25'), '25 ਦਸੰ.');
    expect(val('KVK Ludhiana'), 'ਕੇਵੀਕੇ ਲੁਧਿਆਣਾ');
    expect(val('Potato digger'), 'Potato digger');
    expect(msg('Only 3 kg in stock'), 'ਸਟਾਕ ਵਿੱਚ ਸਿਰਫ਼ 3 ਕਿਲੋ ਹੈ'); // same as test/i18n.test.js
    lang.value = 'hi';
    expect(fmtWeekday('2026-12-25'), 'शुक्र');
    expect(pickLang(null, ['fr', 'pa']), 'pa');
    expect(pickLang('hi', ['pa']), 'hi');
    expect(pickLang(null, ['fr']), 'en');
  });

  test('every text and message in the app has Hindi and Punjabi', () {
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
    final src = files.map((f) => f.readAsStringSync()).join('\n');
    // Any capitalised text inside t(...), including both sides of a condition.
    final used = [
      for (final call in RegExp(r'\bt\(((?:[^()]|\([^()]*\))*)\)').allMatches(src))
        ...RegExp(r'''(['"])([A-Z…{][^$\n]*?)\1''').allMatches(call[1]!).map((m) => m[2]!),
    ];
    expect(used.length, greaterThan(130));
    for (final k in used) {
      expect(shared['strings'][k], isNotNull, reason: 'missing from src/erp/i18n.js: $k');
    }
    final plain = src.replaceAll(RegExp(r'\$\{kb\(\w+\)\}'), '5 KB').replaceAll(RegExp(r'\$\{[^{}]*\}|\$\w+'), '5');
    final errors = RegExp(r'''ApiError\((['"])((?:(?!\1).)+)\1''').allMatches(plain).map((m) => m[2]!);
    expect(errors.length, greaterThan(30));
    for (final l in ['hi', 'pa']) {
      lang.value = l;
      for (final e in errors.where((e) => !e.startsWith('5 must be'))) {
        expect(msg(e), matches('[\u0900-\u0a7f]'), reason: 'not translated: $e');
      }
    }
  });
}
