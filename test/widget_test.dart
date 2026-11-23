import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/app/app.dart';

void main() {
  testWidgets('NearFix app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AranApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Home Screen renders with "Near" and "Fix" logo and location
    expect(find.text('Near'), findsOneWidget);
    expect(find.text('Fix'), findsOneWidget);
    expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
  });
}
