import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kvk_erp/ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Signing out while the dashboard still loads: its last request is refused after the page has gone.
  testWidgets('a request refused after its page has closed is not an error', (tester) async {
    final request = Completer<int>();
    Stream<int> open() async* {
      yield await request.future;
    }

    await tester.pumpWidget(MaterialApp(home: Live<int>(id: 'x', open: open, builder: (_, n, _) => Text('$n'))));
    await tester.pumpWidget(const SizedBox());
    request.completeError(StateError('permission-denied'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
