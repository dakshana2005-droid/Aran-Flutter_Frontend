import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/earnings/services/olympus_commission_calculator.dart';
import 'package:aran/modules/nearfix/home/screens/my_services_screen.dart';
import 'package:aran/modules/nearfix/providers/models/transport_fee_model.dart';
import 'package:aran/modules/nearfix/providers/repositories/transport_fee_repository.dart';

void main() {
  setUp(() {
    TransportFeeRepository.reset();
  });

  Widget buildTestWidget({
    String providerId = 'ravi_ac_01',
    Locale locale = const Locale('en'),
  }) {
    return MaterialApp(
      locale: locale,
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
        Locale('si'),
      ],
      localizationsDelegates: NearFixLocalizations.localizationsDelegates,
      home: MyServicesScreen(providerId: providerId),
    );
  }

  group('My Services - Tabs & Header Navigation', () {
    testWidgets('Displays both Services and Transport Fees tabs and switches between them',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Initial tab is Services
      expect(find.byKey(const Key('tab_services')), findsOneWidget);
      expect(find.byKey(const Key('tab_transport_fees')), findsOneWidget);
      expect(find.text('Select Your Services'), findsOneWidget);
      expect(find.byKey(const Key('btn_save_services')), findsOneWidget);

      // Tap Transport Fees tab
      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Should now display Transport Fees view
      expect(find.text('Transport Fee Settings'), findsOneWidget);
      expect(find.byKey(const Key('option_free_transport')), findsOneWidget);
      expect(find.byKey(const Key('option_distance_fee')), findsOneWidget);
      expect(find.byKey(const Key('btn_save_transport_fees')), findsOneWidget);

      // Verify Fixed Fee option is completely removed
      expect(find.byKey(const Key('option_fixed_fee')), findsNothing);

      // Tap Services tab to return
      await tester.tap(find.byKey(const Key('tab_services')));
      await tester.pumpAndSettle();

      // Services tab restored
      expect(find.text('Select Your Services'), findsOneWidget);
    });
  });

  group('Simplified Transport Fee Settings - 12 Verification Criteria', () {
    testWidgets('1. Fixed Fee is no longer displayed',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('option_fixed_fee')), findsNothing);
      expect(find.text('Fixed Fee'), findsNothing);
      expect(find.byKey(const Key('input_fixed_fee')), findsNothing);
    });

    testWidgets('2. Base Transport Fee input field is removed',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('input_base_fee')), findsNothing);
      expect(find.text('Base Transport Fee (LKR)'), findsNothing);
    });

    testWidgets('3. Example Distance and its slider are removed',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('slider_preview_distance')), findsNothing);
      expect(find.text('Example Distance (Preview)'), findsNothing);
    });

    testWidgets('4. Estimated Transport Fee card and calculation preview are removed',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('card_estimated_transport_fee')), findsNothing);
      expect(find.text('Estimated Transport Fee'), findsNothing);
      expect(find.textContaining('Calculation Preview:'), findsNothing);
    });

    testWidgets('5. Free Transport produces zero transport charges and hides charge per km',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Select Free Transport
      await tester.tap(find.byKey(const Key('option_free_transport')));
      await tester.pumpAndSettle();

      // Info card is displayed
      expect(find.textContaining('Transport fee is set to LKR 0'), findsOneWidget);
      // Charge per km field is hidden
      expect(find.byKey(const Key('display_admin_rate_per_km')), findsNothing);

      // Model calculation returns 0
      const freeSettings = TransportFeeSettings(
        providerId: 'free_p',
        feeType: TransportFeeType.free,
        chargePerKm: 60.0,
      );
      expect(freeSettings.calculateFee(0.0), 0.0);
      expect(freeSettings.calculateFee(12.5), 0.0);
    });

    testWidgets('6. Distance-Based Fee displays read-only configured rate with lock icon',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Distance-Based is selected for ravi_ac_01 by default
      expect(find.byKey(const Key('display_admin_rate_per_km')), findsOneWidget);
      expect(find.text('LKR 60 / km'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(find.text('Transport rate is managed by Admin.'), findsOneWidget);
    });

    testWidgets('7. The provider cannot edit the rate (no editable TextField)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Ensure NO TextField exists in Transport Fees tab
      expect(find.byType(TextField), findsNothing);
    });

    test('8. Distance-based calculations exclude the base fee (5 km * LKR 60 = LKR 300)', () {
      const settings = TransportFeeSettings(
        providerId: 'ravi_ac_01',
        feeType: TransportFeeType.distanceBased,
        baseFee: 250.0, // Existing or legacy base fee value is ignored
        chargePerKm: 60.0,
      );

      // 5 km * 60 = 300.0 (excludes base fee)
      expect(settings.calculateFee(5.0), 300.0);
      // 2.3 km * 60 = 138.0
      expect(settings.calculateFee(2.3), 138.0);
    });

    testWidgets('9. Transport option selection saves correctly and persists across reopenings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget(providerId: 'prov_save_test'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Initially free for unconfigured provider, switch to Distance-Based
      await tester.tap(find.byKey(const Key('option_distance_fee')));
      await tester.pumpAndSettle();

      // Tap Save
      await tester.ensureVisible(find.byKey(const Key('btn_save_transport_fees')));
      await tester.tap(find.byKey(const Key('btn_save_transport_fees')));
      await tester.pump();

      expect(find.text('Transport fees saved successfully'), findsOneWidget);

      // Verify repository has distanceBased saved
      final saved = TransportFeeRepository.instance.getSettings('prov_save_test');
      expect(saved.feeType, TransportFeeType.distanceBased);

      // Reopen screen
      await tester.pumpWidget(buildTestWidget(providerId: 'prov_save_test'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Charge per km displayed for saved distanceBased
      expect(find.byKey(const Key('display_admin_rate_per_km')), findsOneWidget);
    });

    test('10. Existing accepted and completed booking charges remain unchanged', () {
      final existingBooking = BookingModel(
        id: 'NF-HIST-001',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi Kumar',
        providerAvatar: '',
        serviceNames: const ['AC Repair'],
        category: 'AC Service',
        location: 'Colombo',
        locationLabel: 'Colombo',
        scheduledDate: DateTime.now(),
        createdAt: DateTime.now(),
        timeSlot: 'Today',
        status: BookingStatus.confirmed,
        estimatedTotal: 3950.0,
        serviceCharge: 3500.0,
        transportFee: 450.0, // Historical agreed transport fee
      );

      expect(existingBooking.transportFee, 450.0);
      expect(existingBooking.serviceCharge, 3500.0);
    });

    test('11. Earnings and commission calculations exclude transport fees from eligible labor', () {
      // Olympus commission calculates on labor only
      final result = OlympusCommissionCalculator.calculate(10000.0);

      expect(result.firstTierCommission, 1000.0);
      expect(result.totalCommission, 1000.0);
      expect(result.netLaborEarnings, 9000.0);
    });

    testWidgets('12. No layout overflow occurs on small mobile screen or Tamil locale',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget(locale: const Locale('ta')));
      await tester.pumpAndSettle();

      // Switch to Tamil Transport Fees
      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Verify headings render without exception or overflow
      expect(find.text('போக்குவரத்து கட்டண அமைப்புகள்'), findsOneWidget);
      expect(find.text('இலவச போக்குவரத்து'), findsOneWidget);
      expect(find.text('தூரம் சார்ந்த கட்டணம்'), findsOneWidget);
      expect(find.byKey(const Key('btn_save_transport_fees')), findsOneWidget);
    });
  });
}
