import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/providers/models/transport_fee_model.dart';
import 'package:aran/modules/nearfix/providers/repositories/transport_fee_repository.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';
import 'package:aran/modules/nearfix/quotations/screens/prepare_quote_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    TransportFeeRepository.reset();
    DemoQuoteStore.clear();
  });

  Widget buildTestWidget({
    required String requestId,
    DemoRequest? request,
    String? providerId,
  }) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
        Locale('si'),
      ],
      localizationsDelegates: NearFixLocalizations.localizationsDelegates,
      home: PrepareQuoteScreen(
        requestId: requestId,
        request: request,
        providerId: providerId,
      ),
    );
  }

  group('PrepareQuoteScreen - Transport Fee Integration Tests', () {
    testWidgets(
        'Distance-based provider (rate 60/km) with 2.3 km customer distance populates LKR 138 (excludes base fee)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Setup ravi_ac_01 settings: distanceBased, rate 60
      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'ravi_ac_01',
        feeType: TransportFeeType.distanceBased,
        baseFee: 250.0,
        chargePerKm: 60.0,
      ));

      // req_tap_repair has distanceKm: 2.3 and providerId: 'ravi_ac_01'
      final request = DemoRequest.findById('req_tap_repair')!;
      expect(request.distanceKm, 2.3);

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_tap_repair',
          request: request,
        ),
      );
      await tester.pumpAndSettle();

      // Initial Total Quote is LKR 3,000 (Labour: 2500 + Materials: 500)
      expect(find.text('LKR 3,000'), findsOneWidget);

      // Open Add Item sheet
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Travel tile should display calculated amount: 2.3 * 60 = LKR 138
      expect(find.text('Travel'), findsOneWidget);
      expect(find.textContaining('138'), findsOneWidget);
      expect(find.textContaining('2.3 km'), findsOneWidget);

      // Tap Travel to add item
      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Travel item added with 138, Total updates to LKR 3,138
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('138'), findsOneWidget);
      expect(find.text('LKR 3,138'), findsOneWidget);
    });

    testWidgets(
        'Free transport provider adds Travel item with LKR 0 and does not invalidate quotation',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'prov_free_01',
        feeType: TransportFeeType.free,
      ));

      final request = DemoRequest(
        id: 'req_free_test',
        title: 'Tap Repair',
        service: 'Plumbing Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Colombo - 5.0 km away',
        time: 'Today',
        description: 'Test',
        distanceKm: 5.0,
        providerId: 'prov_free_01',
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_free_test',
          request: request,
          providerId: 'prov_free_01',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Shows Free transport included • LKR 0
      expect(find.text('Free transport included • LKR 0'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Travel item added with 0
      expect(find.text('0'), findsOneWidget);
      // Total remains LKR 3,000
      expect(find.text('LKR 3,000'), findsOneWidget);

      // Verify quotation can be sent without error
      final sendBtn = find.byKey(const Key('prepare_quote_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Quote draft is successfully saved
      final draft = DemoQuoteStore.getDraft('req_free_test');
      expect(draft, isNotNull);
      expect(draft!.travel, 0.0);
      expect(draft.total, 3000.0);
    });

    testWidgets(
        'Fixed transport provider adds Travel item with configured flat fee',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'prov_fixed_01',
        feeType: TransportFeeType.fixed,
        fixedFee: 450.0,
      ));

      final request = DemoRequest(
        id: 'req_fixed_test',
        title: 'Tap Repair',
        service: 'Plumbing Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Colombo',
        time: 'Today',
        description: 'Test',
        providerId: 'prov_fixed_01',
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_fixed_test',
          request: request,
          providerId: 'prov_fixed_01',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      expect(find.text('Fixed transport fee • LKR 450'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      expect(find.text('450'), findsOneWidget);
      expect(find.text('LKR 3,450'), findsOneWidget);
    });

    testWidgets(
        'Missing distance for distance-based provider initializes empty, displays validation error, and blocks submission until valid fee is entered',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'prov_dist_no_km',
        feeType: TransportFeeType.distanceBased,
        baseFee: 250.0,
        chargePerKm: 60.0,
      ));

      // Request with distanceKm: null
      final request = DemoRequest(
        id: 'req_no_dist',
        title: 'Tap Repair',
        service: 'Plumbing Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Unknown Location',
        time: 'Today',
        description: 'Test',
        distanceKm: null, // Distance unavailable
        providerId: 'prov_dist_no_km',
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_no_dist',
          request: request,
          providerId: 'prov_dist_no_km',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Displays "Distance unavailable • Enter fee manually" without an invented amount
      expect(find.text('Distance unavailable • Enter fee manually'),
          findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Initial Travel amount field is empty, not defaulted to 0
      final travelInputFinder =
          find.byKey(const Key('prepare_quote_travel_input'));
      expect(travelInputFinder, findsOneWidget);
      final travelField = tester.widget<TextField>(travelInputFinder);
      expect(travelField.controller?.text, '');

      // Validation message displayed under the item
      expect(find.text('Please enter travel fee'), findsOneWidget);
      // Total shows Invalid because travel fee is required and empty
      expect(find.text('Invalid'), findsOneWidget);

      // Attempt to submit quote while manual travel fee is missing
      final sendBtn = find.byKey(const Key('prepare_quote_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Submission is blocked with SnackBar
      expect(find.text('Cannot send quote: Please enter travel fee.'),
          findsOneWidget);
      expect(DemoQuoteStore.getDraft('req_no_dist'), isNull);

      // Wait for SnackBar duration to elapse
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Explicitly entering '0' is valid zero-cost transport
      await tester.enterText(travelInputFinder, '0');
      await tester.pumpAndSettle();
      expect(find.text('Please enter travel fee'), findsNothing);
      expect(find.text('LKR 3,000'), findsOneWidget);

      // Manually enter valid fee: 350
      await tester.enterText(travelInputFinder, '350');
      await tester.pumpAndSettle();

      // Error clears and total updates (2500 + 500 + 350 = 3350)
      expect(find.text('Please enter travel fee'), findsNothing);
      expect(find.text('LKR 3,350'), findsOneWidget);

      // Submission now succeeds
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      final saved = DemoQuoteStore.getDraft('req_no_dist');
      expect(saved, isNotNull);
      expect(saved!.total, 3350.0);
    });

    testWidgets(
        'Negative or non-finite customer distance requires manual travel fee entry',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'prov_invalid_dist',
        feeType: TransportFeeType.distanceBased,
        baseFee: 250.0,
        chargePerKm: 60.0,
      ));

      final request = DemoRequest(
        id: 'req_negative_dist',
        title: 'Tap Repair',
        service: 'Plumbing Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Unknown Location',
        time: 'Today',
        description: 'Test',
        distanceKm: -5.0, // Invalid negative distance
        providerId: 'prov_invalid_dist',
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_negative_dist',
          request: request,
          providerId: 'prov_invalid_dist',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      expect(find.text('Distance unavailable • Enter fee manually'),
          findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter travel fee'), findsOneWidget);
    });

    testWidgets(
        'Free transport provider automatically populates LKR 0 and submits without manual error',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      TransportFeeRepository.instance.saveSettings(const TransportFeeSettings(
        providerId: 'prov_free_demo',
        feeType: TransportFeeType.free,
      ));

      final request = DemoRequest(
        id: 'req_free_test',
        title: 'AC Service',
        service: 'Cooling Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Colombo',
        time: 'Today',
        description: 'Test',
        distanceKm: null, // Even without distance, Free is free
        providerId: 'prov_free_demo',
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_free_test',
          request: request,
          providerId: 'prov_free_demo',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      expect(find.text('Free transport included • LKR 0'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter travel fee'), findsNothing);
      expect(find.text('0'), findsOneWidget);
      // AC service default: labour 4000 + materials 1000 + travel 0 = 5000
      expect(find.text('LKR 5,000'), findsOneWidget);

      // Submits successfully with LKR 0 travel
      await tester.tap(find.byKey(const Key('prepare_quote_send_button')));
      await tester.pumpAndSettle();

      final saved = DemoQuoteStore.getDraft('req_free_test');
      expect(saved, isNotNull);
      expect(saved!.total, 5000.0);
    });

    testWidgets(
        'Verified seeded demo request associates with its configured provider',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Open prepare quote for verified seeded request 'req_tap_repair' (providerId: ravi_ac_01, distance: 2.3)
      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_tap_repair',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // ravi_ac_01 has 2.3 * 60 = 138 (excludes base fee)
      expect(find.text('Distance & transport (2.3 km) • LKR 138'), findsOneWidget);
    });

    testWidgets(
        'Unknown request ID beginning with req_ or unknown provider ID does not receive Free Transport and requires manual entry',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Request ID begins with 'req_' but is NOT a verified seeded demo request and has no providerId
      final unknownReqWithReqPrefix = DemoRequest(
        id: 'req_unknown_service_99',
        title: 'Roof Cleaning',
        service: 'Cleaning Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Colombo',
        time: 'Today',
        description: 'Test',
        distanceKm: 5.0,
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_unknown_service_99',
          request: unknownReqWithReqPrefix,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Does NOT receive Ravi's settings and does NOT receive Free Transport; requires manual entry
      expect(find.text('Transport fee unconfigured • Enter fee manually'),
          findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Initializes amount field as empty
      final travelInputFinder =
          find.byKey(const Key('prepare_quote_travel_input'));
      expect(travelInputFinder, findsOneWidget);
      final travelField = tester.widget<TextField>(travelInputFinder);
      expect(travelField.controller?.text, '');

      // Validation error displayed
      expect(find.text('Please enter travel fee'), findsOneWidget);
      expect(find.text('Invalid'), findsOneWidget);

      // Attempt to send quote while travel fee is empty
      final sendBtn = find.byKey(const Key('prepare_quote_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Submission is blocked with SnackBar
      expect(find.text('Cannot send quote: Please enter travel fee.'),
          findsOneWidget);
      expect(DemoQuoteStore.getDraft('req_unknown_service_99'), isNull);

      // Wait for SnackBar duration to elapse
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Explicitly entering '0' is valid
      await tester.enterText(travelInputFinder, '0');
      await tester.pumpAndSettle();
      expect(find.text('Please enter travel fee'), findsNothing);

      // Manually enter valid fee: 400
      await tester.enterText(travelInputFinder, '400');
      await tester.pumpAndSettle();
      expect(find.text('Please enter travel fee'), findsNothing);

      // Submits successfully
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      final saved = DemoQuoteStore.getDraft('req_unknown_service_99');
      expect(saved, isNotNull);
    });

    testWidgets(
        'Explicit provider ID that has never configured transport fee settings requires manual entry and blocks submission until entered',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Provider ID 'unconfigured_provider_test' exists as navigation parameter but has never saved settings
      const unconfiguredId = 'unconfigured_provider_test';

      // 1. Simulating viewing default settings in repository does not cause silent Free Transport
      final defaultView =
          TransportFeeRepository.instance.getSettings(unconfiguredId);
      expect(defaultView.feeType, TransportFeeType.free);
      expect(TransportFeeRepository.instance.hasConfiguredSettings(unconfiguredId),
          isFalse);

      final request = DemoRequest(
        id: 'req_unconf_test',
        title: 'Electrical Repair',
        service: 'Electrical Service',
        badge: 'Normal',
        badgeBg: Colors.white,
        badgeColor: Colors.black,
        location: 'Colombo',
        time: 'Today',
        description: 'Test',
        distanceKm: 3.0,
      );

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_unconf_test',
          request: request,
          providerId: unconfiguredId,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      // Displays unconfigured manual notice
      expect(find.text('Transport fee unconfigured • Enter fee manually'),
          findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Initial Travel amount field is empty, requiring manual entry
      final travelInputFinder =
          find.byKey(const Key('prepare_quote_travel_input'));
      expect(travelInputFinder, findsOneWidget);
      final travelField = tester.widget<TextField>(travelInputFinder);
      expect(travelField.controller?.text, '');

      // Validation message displayed under the item
      expect(find.text('Please enter travel fee'), findsOneWidget);
      expect(find.text('Invalid'), findsOneWidget);

      // Attempt submission while travel fee is empty
      final sendBtn = find.byKey(const Key('prepare_quote_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Submission is blocked with SnackBar
      expect(find.text('Cannot send quote: Please enter travel fee.'),
          findsOneWidget);
      expect(DemoQuoteStore.getDraft('req_unconf_test'), isNull);

      // Wait for SnackBar duration to elapse
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Explicitly entering '0' is valid
      await tester.enterText(travelInputFinder, '0');
      await tester.pumpAndSettle();
      expect(find.text('Please enter travel fee'), findsNothing);

      // Manually enter valid fee: 500
      await tester.enterText(travelInputFinder, '500');
      await tester.pumpAndSettle();
      expect(find.text('Please enter travel fee'), findsNothing);

      // Submits successfully
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      final saved = DemoQuoteStore.getDraft('req_unconf_test');
      expect(saved, isNotNull);
    });

    testWidgets(
        'Manual editing of Travel item amount correctly updates quotation total',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = DemoRequest.findById('req_tap_repair')!;

      await tester.pumpWidget(
        buildTestWidget(
          requestId: 'req_tap_repair',
          request: request,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();

      // Initial Travel is 138, Total 3,138
      expect(find.text('LKR 3,138'), findsOneWidget);

      // Manually edit the Travel item amount to 500
      final travelInputFinder =
          find.byKey(const Key('prepare_quote_travel_input'));
      expect(travelInputFinder, findsOneWidget);

      await tester.enterText(travelInputFinder, '500');
      await tester.pumpAndSettle();

      // Total updates to LKR 3,500 (2500 + 500 + 500)
      expect(find.text('LKR 3,500'), findsOneWidget);
    });
  });
}
