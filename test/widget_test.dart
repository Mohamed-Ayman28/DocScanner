import 'package:flutter_test/flutter_test.dart';

import 'package:docscanner_application/main.dart';

void main() {
  testWidgets('DocScanner app boots without framework exceptions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DocScannerApp());
    await tester.pump(const Duration(seconds: 4));

    expect(find.byType(DocScannerApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
