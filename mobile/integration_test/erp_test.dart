// Drives the real app against the Firebase emulators with the seed data and firestore.rules.
// See README.md in this folder's parent for how to run it.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kvk_erp/backend.dart' show emulatorHost;
import 'package:kvk_erp/i18n.dart';
import 'package:kvk_erp/main.dart' as app;
import 'package:kvk_erp/shell.dart' show go;
import 'package:kvk_erp/ui.dart';
import 'package:material_ui/material_ui.dart';

late WidgetTester tester;

Future<void> pump([int ms = 300]) async {
  for (var i = 0; i < ms / 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Waits for something to be on screen; lists arrive from the network.
Future<Finder> see(Object what, {bool gone = false}) async {
  final f = what is Finder ? what : find.text(what as String);
  final end = DateTime.now().add(const Duration(seconds: 25));
  while (f.evaluate().isEmpty != gone) {
    if (DateTime.now().isAfter(end)) {
      final shown = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).nonNulls.join(' | ');
      fail('${gone ? 'Still there' : 'Not found'}: $what\nOn screen: $shown');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  return f;
}

Future<void> tap(Object what) async {
  final f = (await see(what)).last;
  await tester.ensureVisible(f);
  await pump();
  await tester.tap(f);
  await pump();
}

Future<void> type(String label, String text) async {
  final f = find.widgetWithText(TextFormField, label).last;
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await pump(100);
}

/// The card that holds [text], scrolling the page to it.
Future<Finder> card(String text) async {
  await see(find.byType(CardList));
  final f = find.widgetWithText(Panel, text);
  final list = find.descendant(of: find.byType(CardList), matching: find.byType(Scrollable));
  final end = DateTime.now().add(const Duration(seconds: 25));
  while (f.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) fail('No card: $text');
    await tester.drag(list.first, const Offset(0, -250));
    await pump();
  }
  return f.first;
}

Finder inside(Finder card, String text) => find.descendant(of: card, matching: find.text(text));

Future<void> open(String page) async {
  go(page);
  await pump();
}

Future<void> signIn(String email, String password) async {
  await see('Sign in');
  await type('Email', email);
  await type('Password', password);
  await tap(find.widgetWithText(FilledButton, 'Sign in'));
}

Future<void> signOut() async {
  await tap('More');
  await tap(find.byIcon(Icons.logout));
  await see('Sign in');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('KVK ERP app', (t0) async {
    tester = t0;
    tester.testTextInput.register();
    expect(emulatorHost, isNotEmpty, reason: 'Run with --dart-define=EMULATOR=<host> so no real data is touched');
    await app.main();
    await setLang('en');
    await pump(500);

    // Wrong password, and a farmer account, are both refused.
    await signIn('manager.ludhiana@kvk.in', 'wrong-password');
    await see('Wrong email or password');
    await signIn('9876500001@farmer.kvk.in', 'kisan123');
    await see('This account is not an active KVK staff account');

    // ---- Staff ----
    await signIn('staff.ludhiana@kvk.in', 'staff1234');
    await see('Booking requests to review');
    await see('KVK Ludhiana');
    await open('equipment');
    await card('Tractor 45 HP');
    expect(find.text('Edit'), findsNothing);
    await open('trainings');
    await tap('Propose a training');
    await type('Training title', 'Bee keeping basics');
    await tap(find.widgetWithIcon(InkWell, Icons.calendar_today).first);
    await tap('OK');
    await type('…or paste a link to the form', 'https://example.com/form.pdf');
    await tap('Send for approval');
    await see('Send for approval', gone: true);
    await see('Bee keeping basics');
    await signOut();

    // ---- Manager ----
    await signIn('manager.ludhiana@kvk.in', 'manager123');
    await see('Training proposals to approve');

    await open('bookings');
    var c = await card('“Need for 5 acres wheat sowing”');
    await tap(inside(c, 'Approve'));
    await see(inside(await card('“Need for 5 acres wheat sowing”'), 'Hand over'));
    await tap(inside(await card('“Need for 5 acres wheat sowing”'), 'Hand over'));
    await see(inside(await card('“Need for 5 acres wheat sowing”'), 'Mark returned'));
    await tap(inside(await card('“Need for 5 acres wheat sowing”'), 'Mark returned'));
    await tap('Confirm return');
    await see('“Need for 5 acres wheat sowing”', gone: true);

    await open('equipment');
    await tap('Add equipment');
    await type('Name', 'Potato digger');
    await type('Units owned', '');
    await tap('Save');
    await see('Please fill this in');
    await type('Units owned', '2');
    await tap('Save');
    await see('Save', gone: true);
    await card('Potato digger');
    await tap(inside(await card('Potato digger'), 'Calendar'));
    await see('Potato digger: next 14 days');
    await see('None.');
    await tap(find.byTooltip('Close'));

    await open('stock');
    await tap(inside(await card('Vermicompost'), '+ Receive'));
    await type('Quantity (kg)', '12.5');
    await tap('Add to stock');
    await see(inside(await card('Vermicompost'), '2512.5 kg'));
    await tap(inside(await card('Vermicompost'), '− Issue'));
    await type('Quantity (kg)', '99999');
    await tap('Remove from stock');
    await see('Only 2512.5 kg in stock');
    await type('Quantity (kg)', '12.5');
    await tap('Remove from stock');
    await see(inside(await card('Vermicompost'), '2500 kg'));
    await tap(inside(await card('Vermicompost'), 'History'));
    await see('+12.5 kg');
    await see('-12.5 kg');
    await tap(find.byTooltip('Close'));

    // A change made somewhere else, such as on the web ERP, shows up without a refresh.
    await card('Vermicompost');
    final items = await app.backend.db.collection('stock_items').where('kvk_id', isEqualTo: 'PB-LDH').where('name', isEqualTo: 'Vermicompost').get();
    await items.docs.single.reference.update({'quantity': 777});
    await see(inside(await card('Vermicompost'), '777 kg'));

    await open('farmers');
    await tap(inside(await card('Ramesh Kumar'), 'Verify'));
    await see('Ramesh Kumar', gone: true);
    await tap(inside(await card('Sukhwinder Singh'), 'Reject'));
    await tap(find.widgetWithText(FilledButton, 'Reject'));
    await see('Please fill this in');
    await type('Reason (shown to the farmer)', 'Please bring your Aadhaar card');
    await tap(find.widgetWithText(FilledButton, 'Reject'));
    await see('Sukhwinder Singh', gone: true);

    await open('trainings');
    await tap(inside(await card('Bee keeping basics'), 'Approve'));
    await see('Waiting for approval', gone: true);
    await tap(inside(await card('Bee keeping basics'), 'Edit'));
    await tap('Delete training');
    await tap('Click again to delete for good');
    await see('Bee keeping basics', gone: true);

    await open('staff');
    await tap('Add staff');
    await type('Name', 'Test Helper');
    await type('Email', 'helper.ludhiana@kvk.in');
    await type('Temporary password (8+ characters)', 'helper1234');
    await tap('Save');
    await card('Test Helper');
    await tap(inside(await card('Test Helper'), 'Deactivate'));
    await see(inside(await card('Test Helper'), 'Activate'));

    // ---- Languages ----
    await setLang('pa');
    await pump(500);
    await see('ਸਟਾਫ਼ ਖਾਤੇ');
    await setLang('en');
    await pump(500);
    await signOut();

    // The deactivated person cannot get in.
    await signIn('helper.ludhiana@kvk.in', 'helper1234');
    await see('This account is not an active KVK staff account');

    // ---- National admin ----
    await signIn('admin@kvk.in', 'admin12345');
    await see('National overview');
    await open('bookings');
    await see('Choose a KVK in the top bar to see this page.');
    await open('kvks');
    await tap('Add KVK');
    await type('Code', 'pb-tst');
    await type('Name', 'KVK Test');
    await type('State', 'Punjab');
    await type('District', 'Moga');
    await tap('Save');
    await see('Save', gone: true);
    await tester.enterText(find.byType(TextField).first, 'amritsar');
    await pump(500);
    await tap(inside(await card('KVK Amritsar'), 'Open'));
    await see('Booking requests to review');
    await see('KVK Amritsar');
    await signOut();
  });
}
