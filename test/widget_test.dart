import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/app.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  testWidgets(
    'ARAN application launches into WelcomeScreen with core elements',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: AranApp()));
      await tester.pumpAndSettle();

      // Verify initial screen is WelcomeScreen
      expect(find.byType(WelcomeScreen), findsOneWidget);

      // Verify logo, Tamil wordmark image, and headline
      expect(find.byType(AranLogo), findsOneWidget);
      expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
      expect(find.text('ARAN'), findsNothing);
      expect(find.text('Nearby Services.\nDisaster Assistance.'), findsOneWidget);

      // Verify single primary action button: Get Started
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Login'), findsNothing);
      expect(find.text('Create Account'), findsNothing);
    },
  );
}
