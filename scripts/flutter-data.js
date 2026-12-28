// The Flutter app (mobile/) uses the same words, lists and sample data as the web ERP.
// This writes them to mobile/assets/shared.json. Run `npm run flutter-data` after changing any of
// them; `npm test` fails if the file is out of date.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { STRINGS } from '../src/erp/i18n.js';
import { LANGS, MONTHS, WEEKDAYS, PLACES, TERMS, FIELDS, MESSAGES, AUTH_CODES } from '../src/shared/i18n.js';
import { TRAINING_CATEGORIES, MAX_FORM_BYTES } from '../src/shared/backend.js';
import * as demo from '../src/shared/demo-data.js';

const pages = readFileSync(new URL('../src/erp/pages.jsx', import.meta.url), 'utf8');
const listIn = (name) => [...pages.match(new RegExp(`const ${name} = \\[(.*)\\];`))[1].matchAll(/'([^']+)'/g)].map((m) => m[1]);

export const FILE = new URL('../mobile/assets/shared.json', import.meta.url);
export const content = () => JSON.stringify({
  langs: LANGS, months: MONTHS, weekdays: WEEKDAYS,
  strings: STRINGS, messages: MESSAGES, terms: { ...PLACES, ...TERMS }, fields: FIELDS, authCodes: AUTH_CODES,
  trainingCategories: TRAINING_CATEGORIES, maxFormBytes: MAX_FORM_BYTES,
  equipmentCategories: listIn('CATEGORIES'), audiences: listIn('AUDIENCES'),
  demo: {
    kvks: demo.DEMO_KVKS, equipment: demo.DEMO_EQUIPMENT, stock: demo.DEMO_STOCK,
    trainings: demo.DEMO_TRAININGS, documents: demo.DEMO_TRAINING_DOCS, steps: demo.DEMO_TRAINING_STEPS,
  },
}, null, 1) + '\n';

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  writeFileSync(FILE, content());
  console.log('Wrote mobile/assets/shared.json');
}
