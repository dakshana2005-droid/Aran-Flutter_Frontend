import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/earnings/models/earnings_models.dart';
import 'package:aran/modules/nearfix/earnings/screens/commission_collected_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/commission_outstanding_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/completed_paid_jobs_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/earning_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/payment_details_screen.dart';
import 'package:aran/modules/nearfix/earnings/screens/pending_payments_screen.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';

Widget createTestWidget(
  Widget child, {
  Locale locale = const Locale('en'),
}) {
  NearFixLocaleNotifier.setLocale(locale);
  return MaterialApp(
    locale: locale,
    supportedLocales: NearFixLocalizations.supportedLocales,
    localizationsDelegates: NearFixLocalizations.localizationsDelegates,
    home: child,
  );
}

void main() {
  setUp(() {
    DemoEarningsStore.reset();
    NearFixLocaleNotifier.reset();
  });

  tearDown(() {
    DemoEarningsStore.reset();
    NearFixLocaleNotifier.reset();
  });

  group('Provider Earnings Navigation Tests', () {
    testWidgets(
      'Dashboard Earnings card navigates to EarningScreen with title "Earnings"',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const ProviderDashboardScreen()));
        await tester.pumpAndSettle();

        // 1. Verify Dashboard displays Earnings card with LKR 12,450
        expect(find.text('LKR 12,450'), findsOneWidget);
        expect(find.text('Earnings'), findsWidgets);

        // 2. Tap Earnings card
        await tester.ensureVisible(find.text('LKR 12,450'));
        final earningsCard = find.byWidgetPredicate(
          (widget) =>
              widget is InkWell &&
              find.descendant(of: find.byWidget(widget), matching: find.text('LKR 12,450')).evaluate().isNotEmpty,
        );
        if (earningsCard.evaluate().isNotEmpty) {
          await tester.tap(earningsCard);
        } else {
          await tester.tap(find.text('LKR 12,450'));
        }
        await tester.pumpAndSettle();

        // 3. Verify EarningScreen is opened and title is "Earnings" (not "My Earnings")
        expect(find.byType(EarningScreen), findsOneWidget);
        final titleFinder = find.byKey(const Key('earning_screen_title'));
        expect(titleFinder, findsOneWidget);
        expect(tester.widget<Text>(titleFinder).data, 'Earnings');
        expect(find.text('My Earnings'), findsNothing);

        // 4. Tap circular back button
        final backBtn = find.byIcon(Icons.arrow_back_rounded);
        expect(backBtn, findsOneWidget);
        await tester.tap(backBtn);
        await tester.pumpAndSettle();

        // 5. Back on Provider Dashboard
        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Bottom nav bar Earnings tab opens EarningScreen with bottom nav bar preserved',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const ProviderDashboardScreen()));
        await tester.pumpAndSettle();

        // Find Bottom Navigation bar tab for Earnings (index 2)
        final earningsNavTab = find.text('Earnings');
        expect(earningsNavTab, findsWidgets);
        await tester.tap(earningsNavTab.last);
        await tester.pumpAndSettle();

        // Verify EarningScreen is open with title "Earnings"
        expect(find.byType(EarningScreen), findsOneWidget);
        final titleFinder = find.byKey(const Key('earning_screen_title'));
        expect(titleFinder, findsOneWidget);
        expect(tester.widget<Text>(titleFinder).data, 'Earnings');
      },
    );
  });

  group('Main Earning Screen UI & Summary Cards Tests', () {
    testWidgets(
      'Displays top gradient summary card with 12,450 labor, 1,245 commission, and 11,205 net',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const EarningScreen()));
        await tester.pumpAndSettle();

        // Check top gradient card contents
        expect(find.text('Total Paid Labor Earnings'), findsOneWidget);
        expect(find.byKey(const Key('total_paid_labor_earnings_text')), findsOneWidget);
        expect(find.text('LKR 12,450'), findsWidgets);

        expect(find.text('Platform Commission'), findsWidgets);
        expect(find.text('LKR 1,245.00'), findsWidgets);

        expect(find.text('Net Labor Earnings'), findsWidgets);
        expect(find.text('LKR 11,205.00'), findsWidgets);

        expect(
          find.text('Materials cost is 100% exempt from platform commission'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Four clickable summary cards display accurate values and open detail screens',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const EarningScreen()));
        await tester.pumpAndSettle();

        // 1. Completed & Paid Jobs card
        final completedCard = find.byKey(const Key('completed_and_paid_jobs_card'));
        expect(completedCard, findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        await tester.tap(completedCard);
        await tester.pumpAndSettle();

        expect(find.byType(CompletedPaidJobsScreen), findsOneWidget);
        expect(find.text('Completed & Paid Jobs'), findsWidgets);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // 2. Pending Customer Payment card
        final pendingCard = find.byKey(const Key('pending_customer_payment_card'));
        expect(pendingCard, findsOneWidget);
        expect(find.text('LKR 2,500.00'), findsWidgets);
        await tester.tap(pendingCard);
        await tester.pumpAndSettle();

        expect(find.byType(PendingPaymentsScreen), findsOneWidget);
        expect(find.text('Pending Payments'), findsWidgets);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // 3. Commission Outstanding card
        final outstandingCard = find.byKey(const Key('commission_outstanding_card'));
        expect(outstandingCard, findsOneWidget);
        expect(find.text('Commission Outstanding'), findsWidgets);
        await tester.ensureVisible(outstandingCard);
        await tester.pumpAndSettle();
        await tester.tap(outstandingCard);
        await tester.pumpAndSettle();

        expect(find.byType(CommissionOutstandingScreen), findsOneWidget);
        expect(find.text('Outstanding Commission'), findsWidgets);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // 4. Commission Collected card
        final collectedCard = find.byKey(const Key('commission_collected_card'));
        expect(collectedCard, findsOneWidget);
        expect(find.text('Commission Collected'), findsWidgets);
        expect(
          find.descendant(of: collectedCard, matching: find.text('LKR 0.00')),
          findsOneWidget,
        );
        await tester.ensureVisible(collectedCard);
        await tester.pumpAndSettle();
        await tester.tap(collectedCard);
        await tester.pumpAndSettle();

        expect(find.byType(CommissionCollectedScreen), findsOneWidget);
        expect(find.text('Commission History'), findsWidgets);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
      },
    );
  });

  group('Completed & Paid Jobs Screen Tests', () {
    testWidgets('Renders all 3 initial demo completed jobs with details', (tester) async {
      await tester.pumpWidget(createTestWidget(const CompletedPaidJobsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Ceiling Fan Repair'), findsOneWidget);
      expect(find.text('Water Pipe Replacement'), findsOneWidget);
      expect(find.text('Electrical Socket Repair'), findsOneWidget);
      expect(find.text('Paid'), findsNWidgets(3));

      // Tap View Payment Details on first job
      final viewDetailsBtn = find.byKey(const Key('view_payment_details_job_ceiling_fan_01'));
      expect(viewDetailsBtn, findsOneWidget);
      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      expect(find.byType(PaymentDetailsScreen), findsOneWidget);
      expect(find.text('Payment Details'), findsOneWidget);
      expect(find.text('Ceiling Fan Repair'), findsOneWidget);
    });
  });

  group('Pending Payments & Customer Payment Recording Workflow Tests', () {
    testWidgets(
      'Records customer payment and dynamically updates store, count, and dashboard',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const PendingPaymentsScreen()));
        await tester.pumpAndSettle();

        // 1. Initial pending job: Bathroom Leakage Repair
        expect(find.text('Bathroom Leakage Repair'), findsOneWidget);
        expect(find.textContaining('Priya Wickramasinghe'), findsOneWidget);
        expect(find.text('Payment Pending'), findsOneWidget);

        // 2. Tap Record Customer Payment button
        final recordBtn = find.byKey(const Key('record_payment_button_job_bath_leak_04'));
        expect(recordBtn, findsOneWidget);
        await tester.tap(recordBtn);
        await tester.pumpAndSettle();

        // 3. Confirm payment in dialog
        final confirmBtn = find.byKey(const Key('confirm_record_payment_btn'));
        expect(confirmBtn, findsOneWidget);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        // 4. Job moves out of pending -> screen displays empty state
        expect(find.text('No pending customer payments'), findsOneWidget);

        // 5. Verify Store has updated dynamically
        expect(DemoEarningsStore.completedAndPaidJobsCount, 4);
        expect(DemoEarningsStore.totalPaidLaborEarnings, 14950.0);
        expect(DemoEarningsStore.totalPendingCustomerPayment, 0.0);
        expect(DemoEarningsStore.formattedDashboardEarnings, 'LKR 14,950');
      },
    );
  });

  group('Outstanding Commission & Settlement Workflow Tests', () {
    testWidgets(
      'Settles platform commission and records receipt in Commission History',
      (tester) async {
        await tester.pumpWidget(createTestWidget(const CommissionOutstandingScreen()));
        await tester.pumpAndSettle();

        // 1. Initial state: LKR 1,245.00 due
        expect(find.text('LKR 1,245.00'), findsWidgets);
        expect(find.byKey(const Key('settle_commission_button')), findsOneWidget);

        // 2. Open settlement dialog
        await tester.tap(find.byKey(const Key('settle_commission_button')));
        await tester.pumpAndSettle();

        // 3. Confirm settlement
        final confirmSettleBtn = find.byKey(const Key('confirm_settle_commission_btn'));
        expect(confirmSettleBtn, findsOneWidget);
        await tester.tap(confirmSettleBtn);
        await tester.pumpAndSettle();

        // 4. Outstanding is now 0 -> shows empty state
        expect(find.text('No commission outstanding'), findsOneWidget);
        expect(DemoEarningsStore.totalCommissionOutstanding, 0.0);
        expect(DemoEarningsStore.totalCommissionCollected, 1245.0);
        expect(DemoEarningsStore.settlements.length, 3);
      },
    );
  });

  group('Payment Details Screen 4 Sections Tests', () {
    testWidgets(
      'Displays all 4 required sections with progressive commission breakdown',
      (tester) async {
        final record = DemoEarningsStore.findById('job_ceiling_fan_01')!;
        await tester.pumpWidget(createTestWidget(PaymentDetailsScreen(record: record)));
        await tester.pumpAndSettle();

        // Section 1: Job Information
        expect(find.text('Job Information'), findsOneWidget);
        expect(find.text('Ceiling Fan Repair'), findsOneWidget);
        expect(find.text('Nimal Perera • +94 77 123 4567'), findsOneWidget);

        // Section 2: Customer Payment Information
        expect(find.text('Customer Payment Information'), findsOneWidget);
        expect(find.text('Total Customer Charge'), findsOneWidget);
        expect(find.text('LKR 4,000.00'), findsWidgets);

        // Section 3: Platform Commission Calculation
        expect(find.text('Platform Commission Calculation'), findsOneWidget);
        expect(find.text('Tier 1 (10% on first LKR 10,000)'), findsOneWidget);
        expect(find.text('LKR 400.00 (10.0%)'), findsOneWidget);

        // Section 4: Provider Earnings
        expect(find.text('Provider Earnings'), findsOneWidget);
        expect(find.text('Total Net Provider Payout'), findsOneWidget);
        expect(find.byKey(const Key('total_net_provider_payout_text')), findsOneWidget);
        expect(find.text('LKR 3,600.00'), findsWidgets);
      },
    );
  });

  group('Earnings History Date Filtering Tests', () {
    testWidgets('Tapping date filter chips updates filtered history list', (tester) async {
      await tester.pumpWidget(createTestWidget(const EarningScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Earnings History'), findsOneWidget);
      expect(find.byKey(const Key('earnings_filter_all')), findsOneWidget);
      expect(find.byKey(const Key('earnings_filter_today')), findsOneWidget);
      expect(find.byKey(const Key('earnings_filter_this_week')), findsOneWidget);
      expect(find.byKey(const Key('earnings_filter_this_month')), findsOneWidget);

      // Scroll to filter chips and tap Today filter
      await tester.ensureVisible(find.byKey(const Key('earnings_filter_today')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('earnings_filter_today')));
      await tester.pumpAndSettle();
      expect(DemoEarningsStore.selectedFilter, EarningsDateFilter.today);

      // Tap All filter
      await tester.ensureVisible(find.byKey(const Key('earnings_filter_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('earnings_filter_all')));
      await tester.pumpAndSettle();
      expect(DemoEarningsStore.selectedFilter, EarningsDateFilter.all);
      expect(find.text('Ceiling Fan Repair'), findsOneWidget);
    });
  });

  group('Earning Module Localization Tests (English & Tamil)', () {
    testWidgets('Renders all labels in Tamil when Tamil locale is active', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const EarningScreen(),
          locale: const Locale('ta'),
        ),
      );
      await tester.pumpAndSettle();

      // Screen title in Tamil
      expect(find.text('வருமானம்'), findsOneWidget);

      // Section and card titles in Tamil
      expect(find.text('செலுத்தப்பட்ட மொத்த வேலைக்கூலி'), findsOneWidget);
      expect(find.text('தளத் தரகுக் கட்டணம்'), findsWidgets);
      expect(find.text('நிகர வேலைக்கூலி வருமானம்'), findsWidgets);
      expect(find.text('வருமான வரலாறு'), findsOneWidget);
      expect(find.text('அனைத்தும்'), findsOneWidget);
      expect(find.text('இன்று'), findsOneWidget);
      expect(find.text('இந்த வாரம்'), findsOneWidget);
      expect(find.text('இந்த மாதம்'), findsOneWidget);
    });
  });
}
