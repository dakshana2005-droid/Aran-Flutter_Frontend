import 'dart:math' as math;

/// Breakdown tier detailing a portion of eligible labor, its commission percentage,
/// and the calculated commission amount.
class CommissionTierBreakdown {
  final String label;
  final double portionAmount;
  final double ratePercentage;
  final double commissionAmount;

  const CommissionTierBreakdown({
    required this.label,
    required this.portionAmount,
    required this.ratePercentage,
    required this.commissionAmount,
  });
}

/// Result of the Olympus progressive commission calculation for a commercial job.
class OlympusCommissionResult {
  final double eligibleLaborAmount;
  final double firstTierLabor;
  final double firstTierCommission;
  final double secondTierLabor;
  final double secondTierCommission;
  final double thirdTierLabor;
  final double thirdTierCommission;
  final double totalCommission;
  final double netLaborEarnings;
  final List<CommissionTierBreakdown> breakdowns;

  const OlympusCommissionResult({
    required this.eligibleLaborAmount,
    required this.firstTierLabor,
    required this.firstTierCommission,
    required this.secondTierLabor,
    required this.secondTierCommission,
    required this.thirdTierLabor,
    required this.thirdTierCommission,
    required this.totalCommission,
    required this.netLaborEarnings,
    required this.breakdowns,
  });

  double get tier1Commission => firstTierCommission;
  double get tier2Commission => secondTierCommission;
  double get tier3Commission => thirdTierCommission;
  double get effectiveRatePercentage =>
      eligibleLaborAmount > 0 ? (totalCommission / eligibleLaborAmount) * 100 : 0.0;
}

/// Official Olympus Progressive Commission-Only Revenue Model (effective 6 Nov 2026).
///
/// Rules (BR-07, FR-11, FR-12, FR-14, RULE-07, AC-08, AC-09):
/// - Applies strictly to commercial service jobs (never RescueLink LK).
/// - Progressive tiered commission on final eligible labor only:
///   * 10% on the first LKR 10,000 of eligible labor.
///   * 15% on the next LKR 40,000 of eligible labor (LKR 10,000.01 - LKR 50,000).
///   * 20% on the portion above LKR 50,000.
/// - Separately itemized materials and replacement parts are 100% exempt from commission.
/// - Assessed per job upon confirmed customer payment, not on aggregated earnings.
class OlympusCommissionCalculator {
  static const double tier1Threshold = 10000.0;
  static const double tier2Capacity = 40000.0;
  static const double tier2Threshold = 50000.0;

  static const double tier1Rate = 0.10;
  static const double tier2Rate = 0.15;
  static const double tier3Rate = 0.20;

  /// Calculates progressive commission for a job's [eligibleLaborAmount].
  ///
  /// Any separately itemized materials are excluded from this calculation.
  static OlympusCommissionResult calculate(double eligibleLaborAmount) {
    if (eligibleLaborAmount <= 0) {
      return const OlympusCommissionResult(
        eligibleLaborAmount: 0.0,
        firstTierLabor: 0.0,
        firstTierCommission: 0.0,
        secondTierLabor: 0.0,
        secondTierCommission: 0.0,
        thirdTierLabor: 0.0,
        thirdTierCommission: 0.0,
        totalCommission: 0.0,
        netLaborEarnings: 0.0,
        breakdowns: [],
      );
    }

    final firstPortion = math.min(eligibleLaborAmount, tier1Threshold);
    final secondPortion = math.min(
      math.max(eligibleLaborAmount - tier1Threshold, 0.0),
      tier2Capacity,
    );
    final thirdPortion = math.max(eligibleLaborAmount - tier2Threshold, 0.0);

    final firstCommission = (firstPortion * tier1Rate);
    final secondCommission = (secondPortion * tier2Rate);
    final thirdCommission = (thirdPortion * tier3Rate);

    final totalCommission = firstCommission + secondCommission + thirdCommission;
    final netLaborEarnings = eligibleLaborAmount - totalCommission;

    final breakdowns = <CommissionTierBreakdown>[];
    if (firstPortion > 0) {
      breakdowns.add(
        CommissionTierBreakdown(
          label: '10% on first LKR 10,000',
          portionAmount: firstPortion,
          ratePercentage: 10.0,
          commissionAmount: firstCommission,
        ),
      );
    }
    if (secondPortion > 0) {
      breakdowns.add(
        CommissionTierBreakdown(
          label: '15% on next LKR 40,000',
          portionAmount: secondPortion,
          ratePercentage: 15.0,
          commissionAmount: secondCommission,
        ),
      );
    }
    if (thirdPortion > 0) {
      breakdowns.add(
        CommissionTierBreakdown(
          label: '20% on portion above LKR 50,000',
          portionAmount: thirdPortion,
          ratePercentage: 20.0,
          commissionAmount: thirdCommission,
        ),
      );
    }

    return OlympusCommissionResult(
      eligibleLaborAmount: eligibleLaborAmount,
      firstTierLabor: firstPortion,
      firstTierCommission: firstCommission,
      secondTierLabor: secondPortion,
      secondTierCommission: secondCommission,
      thirdTierLabor: thirdPortion,
      thirdTierCommission: thirdCommission,
      totalCommission: totalCommission,
      netLaborEarnings: netLaborEarnings,
      breakdowns: breakdowns,
    );
  }

  static String formatIntegerWithCommas(int n) {
    final str = n.toString();
    final buffer = StringBuffer();
    final len = str.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  static String formatCurrency(double amount, {bool showDecimals = true}) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final wholePart = absAmount.truncate();
    final decimalPart = ((absAmount - wholePart) * 100).round();

    final wholeStr = formatIntegerWithCommas(wholePart);
    final prefix = isNegative ? '- LKR ' : 'LKR ';

    if (showDecimals) {
      final decStr = decimalPart.toString().padLeft(2, '0');
      return '$prefix$wholeStr.$decStr';
    }
    return '$prefix$wholeStr';
  }
}
