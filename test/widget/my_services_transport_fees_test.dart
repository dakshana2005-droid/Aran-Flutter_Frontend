import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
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
      expect(find.byKey(const Key('option_fixed_fee')), findsOneWidget);
      expect(find.byKey(const Key('option_distance_fee')), findsOneWidget);
      expect(find.byKey(const Key('btn_save_transport_fees')), findsOneWidget);

      // Tap Services tab to return
      await tester.tap(find.byKey(const Key('tab_services')));
      await tester.pumpAndSettle();

      // Services tab restored
      expect(find.text('Select Your Services'), findsOneWidget);
    });
  });

  group('My Services - Transport Fee Options & Calculations', () {
    testWidgets('Free Transport selection sets fee to LKR 0 and displays info card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Switch to Transport Fees tab
      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Select Free Transport option
      await tester.tap(find.byKey(const Key('option_free_transport')));
      await tester.pumpAndSettle();

      // Verify LKR 0 information card is displayed
      expect(
        find.textContaining('Transport fee is set to LKR 0'),
        findsOneWidget,
      );

      // Input fields for fixed or distance fees should not be shown
      expect(find.byKey(const Key('input_fixed_fee')), findsNothing);
      expect(find.byKey(const Key('input_base_fee')), findsNothing);
    });

    testWidgets('Fixed Fee selection displays fixed fee input and allows amount entry',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Select Fixed Fee option
      await tester.tap(find.byKey(const Key('option_fixed_fee')));
      await tester.pumpAndSettle();

      // Fixed fee input visible
      expect(find.byKey(const Key('input_fixed_fee')), findsOneWidget);
      expect(find.text('Fixed Transport Fee (LKR)'), findsOneWidget);

      // Enter a fixed amount
      await tester.enterText(find.byKey(const Key('input_fixed_fee')), '450');
      await tester.pumpAndSettle();

      expect(find.text('450'), findsOneWidget);
    });

    testWidgets('Distance-Based Fee calculates estimated transport fee dynamically using slider',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Distance-Based is the initial default for 'ravi_ac_01'
      expect(find.byKey(const Key('input_base_fee')), findsOneWidget);
      expect(find.byKey(const Key('input_charge_per_km')), findsOneWidget);
      expect(find.byKey(const Key('slider_preview_distance')), findsOneWidget);
      expect(find.byKey(const Key('card_estimated_transport_fee')), findsOneWidget);

      // Set Base Fee = 200, Per Km = 50
      await tester.enterText(find.byKey(const Key('input_base_fee')), '200');
      await tester.enterText(find.byKey(const Key('input_charge_per_km')), '50');
      await tester.pumpAndSettle();

      // Initial slider is 15 km: Base (200) + (15 * 50) = 200 + 750 = LKR 950
      expect(find.text('950'), findsOneWidget);
      expect(find.text('15 km'), findsOneWidget);

      // Note distinguishing preview distance from actual booking travel distance
      expect(
        find.textContaining('Actual customer travel distance is determined per booking'),
        findsOneWidget,
      );
    });
  });

  group('My Services - Input Validation & Saving', () {
    testWidgets('Rejects empty or invalid monetary inputs on Save',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Switch to Fixed Fee and clear the field
      await tester.tap(find.byKey(const Key('option_fixed_fee')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('input_fixed_fee')), '');
      await tester.pumpAndSettle();

      // Tap Save
      await tester.ensureVisible(find.byKey(const Key('btn_save_transport_fees')));
      await tester.tap(find.byKey(const Key('btn_save_transport_fees')));
      await tester.pump();

      // Error message for empty amount
      expect(find.text('Please enter the required transport fee.'), findsOneWidget);
    });

    testWidgets('Valid settings save successfully and persist across reopenings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget(providerId: 'provider_test_101'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Select Distance-Based and set Base: 300, Rate: 75
      await tester.tap(find.byKey(const Key('option_distance_fee')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('input_base_fee')), '300');
      await tester.enterText(find.byKey(const Key('input_charge_per_km')), '75');
      await tester.pumpAndSettle();

      // Save
      await tester.ensureVisible(find.byKey(const Key('btn_save_transport_fees')));
      await tester.tap(find.byKey(const Key('btn_save_transport_fees')));
      await tester.pump();

      // Success feedback displayed
      expect(find.text('Transport fees saved successfully'), findsOneWidget);

      // Verify saved in repository
      final saved = TransportFeeRepository.instance.getSettings('provider_test_101');
      expect(saved.feeType, TransportFeeType.distanceBased);
      expect(saved.baseFee, 300.0);
      expect(saved.chargePerKm, 75.0);

      // Reopening screen for same provider restores saved settings
      await tester.pumpWidget(buildTestWidget(providerId: 'provider_test_101'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      expect(find.text('300'), findsOneWidget);
      expect(find.text('75'), findsOneWidget);
    });

    test('Ensures settings are isolated per provider', () {
      final repo = TransportFeeRepository.instance;

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'provider_alpha',
        feeType: TransportFeeType.fixed,
        fixedFee: 600.0,
      ));

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'provider_beta',
        feeType: TransportFeeType.free,
      ));

      final alpha = repo.getSettings('provider_alpha');
      final beta = repo.getSettings('provider_beta');

      expect(alpha.feeType, TransportFeeType.fixed);
      expect(alpha.fixedFee, 600.0);

      expect(beta.feeType, TransportFeeType.free);
      expect(beta.calculateFee(25.0), 0.0);
    });
  });

  group('My Services - Humanitarian Policy & Local Simulation Notice', () {
    testWidgets('Renders disclaimer that fees apply only to paid NearFix services and local simulation notice',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Humanitarian disclaimer
      expect(
        find.textContaining('RescueLink LK humanitarian assistance'),
        findsOneWidget,
      );

      // Local simulation notice
      expect(
        find.textContaining('backend sync pending'),
        findsOneWidget,
      );
    });
  });

  group('My Services - Localization Tests', () {
    testWidgets('Tamil localization displays all transport tabs, labels, and options without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestWidget(locale: const Locale('ta')));
      await tester.pumpAndSettle();

      // Tamil tab titles
      expect(find.text('சேவைகள்'), findsOneWidget);
      expect(find.text('போக்குவரத்து கட்டணங்கள்'), findsOneWidget);

      // Switch to Tamil Transport Fees
      await tester.tap(find.byKey(const Key('tab_transport_fees')));
      await tester.pumpAndSettle();

      // Tamil headings and options
      expect(find.text('போக்குவரத்து கட்டண அமைப்புகள்'), findsOneWidget);
      expect(find.text('இலவச போக்குவரத்து'), findsOneWidget);
      expect(find.text('நிலையான கட்டணம்'), findsOneWidget);
      expect(find.text('தூரம் சார்ந்த கட்டணம்'), findsOneWidget);
      expect(find.text('போக்குவரத்து கட்டணங்களைச் சேமிக்கவும்'), findsOneWidget);
    });
  });
}
