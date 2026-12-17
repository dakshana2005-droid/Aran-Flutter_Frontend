import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/pickup_request_status_screen.dart';

void main() {
  for (final district in ['Badulla', 'Jaffna', 'Colombo', 'Mannar']) {
    testWidgets(
      'Selected district "$district" persists from DonorHomeScreen through DonationDetailsScreen, DonationReviewScreen, and PickupRequestStatusScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        PickupWorkflowStore.instance.clear();
        DemonstrationDonationStore.instance.clear();

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Select district via District Picker if not already selected
        if (district != 'Mannar') {
          await tester.ensureVisible(find.text('Mannar').first);
          await tester.tap(find.text('Mannar').first);
          await tester.pumpAndSettle();

          final districtOption = find.text(district).last;
          await tester.scrollUntilVisible(
            districtOption,
            300,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.tap(districtOption);
          await tester.pumpAndSettle();
        }

        expect(find.text(district), findsWidgets);

        // 2. Continue Donation -> DonationDetailsScreen
        final continueBtn = find.text('Continue Donation');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(find.byType(DonationDetailsScreen), findsOneWidget);

        // Enter quantity 5 for the first item
        final qtyField = find.byType(TextFormField).first;
        await tester.enterText(qtyField, '5');

        // Select Request Pick-up and enter a custom pickup address
        await tester.ensureVisible(find.text('Request Pick-up'));
        await tester.tap(find.text('Request Pick-up'));
        await tester.pumpAndSettle();

        final addressField = find.widgetWithText(
          TextField,
          'Pick-up Address (Simulated)',
        );
        await tester.enterText(addressField, '42 Station Road, $district');

        // 3. Review Donation -> DonationReviewScreen
        final reviewBtn = find.text('Review Donation →');
        await tester.ensureVisible(reviewBtn);
        await tester.tap(reviewBtn);
        await tester.pumpAndSettle();

        expect(find.byType(DonationReviewScreen), findsOneWidget);
        expect(
          find.text('$district Relief Centre (Demonstration Centre)'),
          findsOneWidget,
        );
        expect(
          find.text('Area: $district • Disaster Response Sector'),
          findsOneWidget,
        );
        expect(
          find.textContaining('42 Station Road, $district'),
          findsOneWidget,
        );

        // 4. Confirm Donation -> PickupRequestStatusScreen
        final confirmBtn = find.text('Confirm Donation');
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(find.byType(PickupRequestStatusScreen), findsOneWidget);
        // Volunteer details (incl. district) wait for a volunteer to accept.
        expect(find.text('District: $district'), findsNothing);
        expect(
          find.text('42 Station Road, $district ($district)'),
          findsOneWidget,
        );
        expect(
          DemonstrationDonationStore.instance.pledges.first.area,
          district,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
