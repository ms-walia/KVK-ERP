# KVK ERP app (Flutter)

The staff ERP as an Android app. It has every page of the web ERP at `/erp`, which stays as it is, and both use the same
Firebase project, logins, data and `firestore.rules`. Lists are live: a change on the web ERP appears in the app by itself.

- `lib/backend.dart`: reads and writes, the counterpart of `src/shared/backend.js`.
- `lib/logic.dart`: the rules that need no Firebase (dates, free machines, form checks).
- `lib/pages/`: one file per page. `lib/ui.dart`: shared parts. `lib/shell.dart`: menus and the KVK picker.
- `assets/shared.json`: words, categories and sample data copied from the web ERP. After changing any of them, run
  `npm run flutter-data` in the repo root.

**If you change a rule or a field in `src/shared/backend.js`, change it here too.** The two are separate code.

## Run and test

Needs Flutter 3.50.4 or newer. From the repo root:

```
npm run emulators                 # one terminal
npm run seed                      # another; loads sample data
cd mobile
flutter run --dart-define=EMULATOR=10.0.2.2                        # Android emulator, sample data
flutter test                                                       # unit tests
flutter test integration_test --dart-define=EMULATOR=10.0.2.2      # every page, on an Android emulator
```

Without `EMULATOR` the app uses the real project and **real data**.

## Build the app file

`flutter build apk --release` signs with the key in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`,
`keyPassword`). Never commit that file or the key. Phones only accept an update signed with the same key as before, and
each update needs a higher number after the `+` in `version:` in `pubspec.yaml`.
