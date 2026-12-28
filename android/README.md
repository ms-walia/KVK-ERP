# KVK Stock: the ERP's home screen widget for Android

A small Android app (no libraries, under 100 KB) whose widget lets KVK staff issue or add feed, fertilizer and seed stock
without opening the ERP. It needs Android 8 or newer.

- **Sign-in:** the same staff email and password as the ERP. National admins also choose a KVK.
- **Widget:** pick the type and item, set the amount with − / + (or tap it to type), then Issue or Add. Every change asks for a
  confirmation; for Issue that is also the reason (Sold, Demo, Damaged). It shows up in the ERP's stock history with the note
  "Phone widget".
- **Layouts:** it changes with the size it is dragged to (`Widgets.SIZES`): name only, one line, narrow, controls, controls with
  type buttons, and controls with a list of items. The three smallest open a small form instead of changing stock directly.
- **Languages:** English, Hindi and Punjabi, following the phone's language (`res/values*/strings.xml`; new text needs all three). Item
  names show as stored.
- **Data:** `Api.java` talks to Firestore over REST as the signed-in person, so `firestore.rules` decides what is allowed. The
  stock change and its history entry are saved together, and an operation id stops a repeated save from counting twice.
- **Reads:** the list reloads every 3 hours, on the refresh button and after Cancel, to keep Firestore reads low. Changes made
  elsewhere can therefore take up to 3 hours to show, but every save checks the live stock first.

## Build and test

Open this `android` folder in Android Studio, or run `gradle assembleDebug` (JDK 17+, Android SDK 35). The tests need the
Firebase emulators with seed data: from the repo root,
`npx firebase emulators:exec --project demo-kvk --only auth,firestore "npm run seed && gradle -p android testDebugUnitTest"`.
Every pull request that touches this folder builds and tests it on GitHub.

`release/KVK-Stock.apk` is the file staff install. GitHub opens that exact file on virtual phones (Android 10 and 15), then signs in,
places the widget and issues stock on them (`check-on-phone.sh`).

The app code uses no lambdas: the release file is made with Ubuntu's older `dx` tool, which turns them into calls that crash on
phones. A build by Android Studio or Gradle has no such limit.

Release builds must always be signed with the same key, or phones refuse the update. The key is not in this repo.
