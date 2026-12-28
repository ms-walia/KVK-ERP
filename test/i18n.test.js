// Checks that every screen, message and standard value has Hindi and Punjabi text. Needs no emulator.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { STRINGS as FARMER } from '../src/farmer/i18n.js';
import { STRINGS as ERP } from '../src/erp/i18n.js';
import { MESSAGES, term, message, dateText, weekday, pickLang } from '../src/shared/i18n.js';
import { TRAINING_CATEGORIES } from '../src/shared/backend.js';
import * as demo from '../src/shared/demo-data.js';
import { FILE, content } from '../scripts/flutter-data.js';

const read = (f) => readFileSync(new URL(`../${f}`, import.meta.url), 'utf8');
const vars = (s) => [...s.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort().join();
const literals = (src, re) => [...src.matchAll(re)].map((m) => m[2].replace(/\\'/g, "'"));

test('farmer site: every language has every text, with the same {placeholders}', () => {
  for (const lang of ['hi', 'pa']) {
    assert.deepEqual(Object.keys(FARMER[lang]).sort(), Object.keys(FARMER.en).sort());
    for (const [k, en] of Object.entries(FARMER.en)) assert.equal(vars(FARMER[lang][k]), vars(en), `${lang}.${k}`);
  }
  for (const k of literals(read('src/farmer/App.jsx'), /\bt\((['"])(\w+)\1/g)) assert.ok(FARMER.en[k], k);
});

test('ERP and messages: every row has Hindi and Punjabi with the same {placeholders}', () => {
  for (const [name, rows] of [['ERP', ERP], ['messages', MESSAGES]]) {
    for (const [en, row] of Object.entries(rows)) for (const lang of ['hi', 'pa']) {
      assert.ok(row[lang], `${name}: ${en} (${lang})`);
      if (!en.startsWith('Booking is {from}')) assert.equal(vars(row[lang]), vars(en), `${name}: ${en} (${lang})`);
    }
  }
});

test('ERP: every text used on a screen is in the table', () => {
  const src = ['App', 'pages', 'ui'].map((f) => read(`src/erp/${f}.jsx`)).join('\n');
  const used = literals(src, /\bt\((['"])((?:\\.|(?!\1).)+)\1/g);
  assert.ok(used.length > 150);
  for (const k of used) assert.ok(ERP[k], `missing from src/erp/i18n.js: ${k}`);
  for (const block of src.matchAll(/(?:_LABEL|NAV|TR_STATUS) = [{[]([\s\S]*?)[}\]];/g)) {
    for (const k of literals(block[1], /(['"])([A-Z][^'"]+)\1/g)) assert.ok(ERP[k], `missing label: ${k}`);
  }
  // Plain English left between tags or in visible attributes
  const left = [...src.matchAll(/(?<!=)>\s*([A-Za-z][^<>{}=;()]*[a-z])\s*</g), ...src.matchAll(/\b(?:label|submitLabel|title|aria-label)="([^"]+)"/g)].map((m) => m[1]);
  const emulatorOnly = /^(Demo accounts|National admin:|KVK Ludhiana|admin|manager|staff)/;
  assert.deepEqual(left.filter((x) => !emulatorOnly.test(x)), []);
});

test('every backend message is translated', () => {
  const src = read('src/shared/backend.js');
  const msgs = [
    ...literals(src, /(?:bad|notFound|forbidden|friendly)\((['"])((?:\\.|(?!\1).)+)\1/g),
    ...literals(src, /ApiError\(\d+, (['"])((?:\\.|(?!\1).)+)\1/g),
    ...[...src.matchAll(/(?:bad|notFound|forbidden)\([^`'\n]*`((?:[^`$]|\$\{[^}]*\})+)`/g)].map((m) => m[1].replace("${int ? 'a whole number' : 'a number'}", 'a number').replace(/\$\{[^}]*\}/g, '5')),
  ].filter((m) => !m.startsWith('No route'));
  assert.ok(msgs.length > 60);
  for (const m of msgs) for (const lang of ['hi', 'pa']) {
    const out = message(m, lang);
    assert.ok(/[\u0900-\u0a7f]/.test(out), `not translated (${lang}): ${m}`);
    assert.ok(!/\{\w+\}/.test(out), out);
  }
  assert.equal(message('Only 3 kg in stock', 'pa'), 'ਸਟਾਕ ਵਿੱਚ ਸਿਰਫ਼ 3 ਕਿਲੋ ਹੈ');
  assert.equal(message('Happy Seeder can be rented for at most 4 days', 'hi'), 'हैप्पी सीडर अधिकतम 4 दिन के लिए किराये पर मिल सकता है');
  assert.match(message('Firebase: Error (auth/network-request-failed).', 'hi'), /इंटरनेट/);
  assert.equal(message('Something new', 'hi'), 'Something new');
});

test('standard data has Hindi and Punjabi; anything typed by staff stays as typed', () => {
  const values = [
    ...TRAINING_CATEGORIES, ...demo.DEMO_TRAINING_DOCS, ...demo.DEMO_TRAINING_STEPS,
    ...demo.DEMO_KVKS.flatMap((k) => [k[1], k[2], k[3]]), ...demo.DEMO_EQUIPMENT.flatMap((e) => [e[1], e[2], e[3]]),
    ...demo.DEMO_STOCK.flatMap((s) => [s[1], s[2]]), ...demo.DEMO_TRAININGS.flatMap((t) => [t[1], t[2], t[3], t[9]]),
    ...literals(read('src/erp/pages.jsx').match(/(CATEGORIES|AUDIENCES) = \[.*\];/g).join(), /(['"])([^'"]+)\1/g),
  ];
  for (const v of values) for (const lang of ['hi', 'pa']) assert.notEqual(term(v, lang), v, `${v} (${lang})`);
  assert.equal(term('Potato digger', 'pa'), 'Potato digger');
  assert.equal(term('KVK Ludhiana', 'pa'), 'ਕੇਵੀਕੇ ਲੁਧਿਆਣਾ');
});

test('dates and language choice', () => {
  assert.equal(dateText('2026-12-25', 'pa'), '25 ਦਸੰ.');
  assert.equal(dateText('2026-12-25', 'en'), '25 Dec');
  assert.equal(weekday('2026-12-25', 'hi'), 'शुक्र');
  assert.equal(pickLang('pa'), 'pa');
});

test('the Flutter app has the current words and lists', () => {
  assert.equal(readFileSync(FILE, 'utf8'), content(), 'run `npm run flutter-data`');
});
