import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/earnings/services/olympus_commission_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Olympus Progressive Commission Calculator Tests', () {
    test('Zero or negative labor results in zero commission', () {
      final resZero = OlympusCommissionCalculator.calculate(0);
      expect(resZero.totalCommission, 0.0);
      expect(resZero.netLaborEarnings, 0.0);

      final resNeg = OlympusCommissionCalculator.calculate(-500);
      expect(resNeg.totalCommission, 0.0);
      expect(resNeg.netLaborEarnings, 0.0);
    });

    test('LKR 5,000 labor -> LKR 500 commission, LKR 4,500 net', () {
      final res = OlympusCommissionCalculator.calculate(5000);
      expect(res.firstTierLabor, 5000.0);
      expect(res.firstTierCommission, 500.0);
      expect(res.secondTierLabor, 0.0);
      expect(res.secondTierCommission, 0.0);
      expect(res.thirdTierLabor, 0.0);
      expect(res.thirdTierCommission, 0.0);
      expect(res.totalCommission, 500.0);
      expect(res.netLaborEarnings, 4500.0);
    });

    test('LKR 10,000 labor -> LKR 1,000 commission, LKR 9,000 net', () {
      final res = OlympusCommissionCalculator.calculate(10000);
      expect(res.firstTierLabor, 10000.0);
      expect(res.firstTierCommission, 1000.0);
      expect(res.secondTierLabor, 0.0);
      expect(res.totalCommission, 1000.0);
      expect(res.netLaborEarnings, 9000.0);
    });

    test('LKR 15,000 labor -> LKR 1,750 commission, LKR 13,250 net', () {
      final res = OlympusCommissionCalculator.calculate(15000);
      expect(res.firstTierLabor, 10000.0);
      expect(res.firstTierCommission, 1000.0);
      expect(res.secondTierLabor, 5000.0);
      expect(res.secondTierCommission, 750.0);
      expect(res.thirdTierLabor, 0.0);
      expect(res.totalCommission, 1750.0);
      expect(res.netLaborEarnings, 13250.0);
    });

    test('LKR 50,000 labor -> LKR 7,000 commission, LKR 43,000 net', () {
      final res = OlympusCommissionCalculator.calculate(50000);
      expect(res.firstTierLabor, 10000.0);
      expect(res.firstTierCommission, 1000.0);
      expect(res.secondTierLabor, 40000.0);
      expect(res.secondTierCommission, 6000.0);
      expect(res.thirdTierLabor, 0.0);
      expect(res.thirdTierCommission, 0.0);
      expect(res.totalCommission, 7000.0);
      expect(res.netLaborEarnings, 43000.0);
    });

    test('LKR 60,000 labor -> LKR 9,000 commission, LKR 51,000 net', () {
      final res = OlympusCommissionCalculator.calculate(60000);
      expect(res.firstTierLabor, 10000.0);
      expect(res.firstTierCommission, 1000.0);
      expect(res.secondTierLabor, 40000.0);
      expect(res.secondTierCommission, 6000.0);
      expect(res.thirdTierLabor, 10000.0);
      expect(res.thirdTierCommission, 2000.0);
      expect(res.totalCommission, 9000.0);
      expect(res.netLaborEarnings, 51000.0);
    });

    test('LKR 100,000 labor -> LKR 17,000 commission, LKR 83,000 net', () {
      final res = OlympusCommissionCalculator.calculate(100000);
      expect(res.firstTierLabor, 10000.0);
      expect(res.firstTierCommission, 1000.0);
      expect(res.secondTierLabor, 40000.0);
      expect(res.secondTierCommission, 6000.0);
      expect(res.thirdTierLabor, 50000.0);
      expect(res.thirdTierCommission, 10000.0);
      expect(res.totalCommission, 17000.0);
      expect(res.netLaborEarnings, 83000.0);
    });

    test('Materials are 100% excluded from commission calculation', () {
      // 15,000 labor + 35,000 materials = 50,000 invoice
      const double labor = 15000.0;
      const double materials = 35000.0;
      const double invoiceTotal = labor + materials;

      final res = OlympusCommissionCalculator.calculate(labor);
      expect(res.totalCommission, 1750.0);
      expect(res.totalCommission, isNot(equals(invoiceTotal * 0.10)));
      expect(res.netLaborEarnings + materials, 48250.0);
    });
  });

  group('DemoEarningsStore Tests', () {
    setUp(() {
      DemoEarningsStore.reset();
    });

    test('Initial demo values match requirements exactly', () {
      expect(DemoEarningsStore.totalPaidLaborEarnings, 12450.0);
      expect(DemoEarningsStore.totalAssessedCommission, 1245.0);
      expect(DemoEarningsStore.totalNetLaborEarnings, 11205.0);
      expect(DemoEarningsStore.completedAndPaidJobsCount, 3);
      expect(DemoEarningsStore.totalPendingCustomerPayment, 2500.0);
      expect(DemoEarningsStore.totalCommissionOutstanding, 1245.0);
      expect(DemoEarningsStore.totalCommissionCollected, 0.0);
      expect(DemoEarningsStore.formattedTotalPaidLaborEarnings, 'LKR 12,450');
      expect(
        DemoEarningsStore.formatLkr(DemoEarningsStore.totalPaidLaborEarnings),
        'LKR 12,450.00',
      );
    });

    test('Recording customer payment updates earnings, count, and commission', () {
      // Record payment for the pending Bathroom Leakage Repair (LKR 2,500)
      DemoEarningsStore.recordCustomerPayment('job_bath_leak_04');

      expect(DemoEarningsStore.completedAndPaidJobsCount, 4);
      expect(DemoEarningsStore.totalPaidLaborEarnings, 14950.0); // 12450 + 2500
      expect(DemoEarningsStore.totalPendingCustomerPayment, 0.0);
      // Commission on 2,500 = 250
      expect(DemoEarningsStore.totalAssessedCommission, 1495.0); // 1245 + 250
      expect(DemoEarningsStore.totalCommissionOutstanding, 1495.0);
      expect(DemoEarningsStore.totalNetLaborEarnings, 13455.0); // 14950 - 1495
    });

    test('Recording commission settlement updates outstanding and collected', () {
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-CF-018',
        amount: 400.0,
      );

      expect(DemoEarningsStore.totalCommissionCollected, 400.0);
      expect(DemoEarningsStore.totalCommissionOutstanding, 845.0); // 1245 - 400
      expect(DemoEarningsStore.settlements.length, 1);
      expect(DemoEarningsStore.settlements.first.jobReference, 'JOB-2026-CF-018');
    });

    test('Commission settlement rejects non-positive, NaN, and over-settlement amounts', () {
      // Negative amount rejected
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-CF-018',
        amount: -100.0,
      );
      expect(DemoEarningsStore.totalCommissionCollected, 0.0);

      // Zero amount rejected
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-CF-018',
        amount: 0.0,
      );
      expect(DemoEarningsStore.totalCommissionCollected, 0.0);

      // Unpaid job cannot be settled
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-BL-008',
        amount: 250.0,
      );
      expect(DemoEarningsStore.totalCommissionCollected, 0.0);

      // Over-settlement is capped at remaining outstanding amount
      // JOB-2026-CF-018 total assessed is 400.0 (10% of 4000)
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-CF-018',
        amount: 1000.0,
      );
      expect(DemoEarningsStore.totalCommissionCollected, 400.0);
      expect(DemoEarningsStore.settlements.last.amountCollected, 400.0);

      // Further settlement on already fully settled job is rejected
      DemoEarningsStore.recordCommissionSettlement(
        jobReference: 'JOB-2026-CF-018',
        amount: 50.0,
      );
      expect(DemoEarningsStore.totalCommissionCollected, 400.0);
    });
  });
}
