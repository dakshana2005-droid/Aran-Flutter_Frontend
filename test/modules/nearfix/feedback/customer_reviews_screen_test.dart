import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/feedback/screens/customer_reviews_screen.dart';

void main() {
  Widget buildTestReviewsScreen({String providerId = 'ravi_ac_01'}) {
    final router = GoRouter(
      initialLocation: '/nearfix/providers/$providerId/reviews',
      routes: [
        GoRoute(
          path: '/nearfix/providers/:id/reviews',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? providerId;
            return CustomerReviewsScreen(providerId: id);
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Customer Reviews (Image 2) UI & Data Tests', () {
    testWidgets('Renders all Image 2 elements accurately for Ravi AC Service',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestReviewsScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // 1. Header with back button and centred title
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Customer Reviews'), findsOneWidget);

      // 2. Provider Summary Card
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('4.8 out of 5'), findsOneWidget);
      expect(find.text('• 124 total reviews'), findsOneWidget);

      // 3. Sample reviews header label (not falsely claiming "All Reviews (124)")
      expect(find.text('Sample reviews (3)'), findsOneWidget);
      expect(find.text('Demo reviews'), findsOneWidget);

      // 4. Review cards
      expect(find.text('Suresh K.'), findsOneWidget);
      expect(find.text('SK'), findsOneWidget);
      expect(find.text('Verified Customer • 2 days ago'), findsOneWidget);
      expect(
        find.textContaining('Very professional and fixed my AC quickly.'),
        findsOneWidget,
      );

      expect(find.text('Nuwan P.'), findsOneWidget);
      expect(find.text('NP'), findsOneWidget);
      expect(find.text('Verified Customer • 1 week ago'), findsOneWidget);

      // 5. Unverified customer: Dilshan M. has isVerifiedCustomer: false
      expect(find.text('Dilshan M.'), findsOneWidget);
      expect(find.text('3 weeks ago'), findsOneWidget);
      // Ensure "Verified Customer • 3 weeks ago" is NOT shown
      expect(find.text('Verified Customer • 3 weeks ago'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Different provider (Kamal Plumbing) displays their own reviews, NOT Ravi reviews',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestReviewsScreen(providerId: 'kamal_plumb_01'));
      await tester.pumpAndSettle();

      // Provider summary is Kamal Plumbing Works
      expect(find.text('Kamal Plumbing Works'), findsOneWidget);
      expect(find.text('4.9 out of 5'), findsOneWidget);
      expect(find.text('• 142 total reviews'), findsOneWidget);

      // Kamal's reviews appear
      expect(find.text('Sanjeewa D.'), findsOneWidget);
      expect(find.text('Mahesh R.'), findsOneWidget);
      expect(find.textContaining('Fixed our bathroom pipe leak in 30 minutes'), findsOneWidget);

      // Ravi's reviews and name do NOT appear!
      expect(find.text('Ravi AC Service'), findsNothing);
      expect(find.text('Suresh K.'), findsNothing);
      expect(find.text('Nuwan P.'), findsNothing);
      expect(find.text('Dilshan M.'), findsNothing);
    });

    testWidgets('Provider with no reviews displays "No reviews yet."',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestReviewsScreen(providerId: 'new_tech_09'));
      await tester.pumpAndSettle();

      expect(find.text('QuickFix Electricals'), findsOneWidget);
      expect(find.text('Sample reviews (0)'), findsOneWidget);
      expect(find.text('No reviews yet.'), findsOneWidget);
      expect(
        find.text('This provider has not received any customer reviews yet.'),
        findsOneWidget,
      );
    });
  });
}
