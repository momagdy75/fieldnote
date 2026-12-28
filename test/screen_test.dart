import 'package:fieldnote/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('queues work offline and clears it when the network returns',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 4000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FieldnoteApp(latency: Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Everything is synced'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pass').first);
    await tester.pumpAndSettle();
    expect(find.text('Offline. 1 change saved on this phone'), findsOneWidget);
    expect(find.text('1 of 6 checks done'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Everything is synced'), findsOneWidget);
  });
}
