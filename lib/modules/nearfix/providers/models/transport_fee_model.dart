import 'dart:math' as math;

/// Supported transport fee charging models for NearFix providers.
enum TransportFeeType {
  /// No transport charges for customer bookings (LKR 0).
  free,

  /// Flat fixed transport fee regardless of distance in LKR.
  fixed,

  /// Base transport fee plus per-kilometre travel charge in LKR.
  distanceBased,
}

/// Comprehensive model for provider transport fee preferences and calculations.
class TransportFeeSettings {
  final String providerId;
  final TransportFeeType feeType;
  final double fixedFee;
  final double baseFee;
  final double chargePerKm;

  const TransportFeeSettings({
    this.providerId = 'default_provider',
    this.feeType = TransportFeeType.free,
    this.fixedFee = 350.0,
    this.baseFee = 200.0,
    this.chargePerKm = 50.0,
  });

  /// Dynamically calculate transport fee for a given travel distance in kilometres.
  ///
  /// For new bookings:
  /// - Free Transport: LKR 0.
  /// - Fixed Fee: configured fixed amount (retained for backward compatibility of legacy bookings).
  /// - Distance-Based Fee: travel distance * admin-configured rate per kilometre (excludes base fee).
  double calculateFee(double distanceKm) {
    switch (feeType) {
      case TransportFeeType.free:
        return 0.0;
      case TransportFeeType.fixed:
        return math.max(0.0, fixedFee);
      case TransportFeeType.distanceBased:
        final safeDist = math.max(0.0, distanceKm);
        final safeRate = math.max(0.0, chargePerKm);
        return safeDist * safeRate;
    }
  }

  TransportFeeSettings copyWith({
    String? providerId,
    TransportFeeType? feeType,
    double? fixedFee,
    double? baseFee,
    double? chargePerKm,
  }) {
    return TransportFeeSettings(
      providerId: providerId ?? this.providerId,
      feeType: feeType ?? this.feeType,
      fixedFee: fixedFee ?? this.fixedFee,
      baseFee: baseFee ?? this.baseFee,
      chargePerKm: chargePerKm ?? this.chargePerKm,
    );
  }

  Map<String, dynamic> toJson() => {
        'providerId': providerId,
        'feeType': feeType.name,
        'fixedFee': fixedFee,
        'baseFee': baseFee,
        'chargePerKm': chargePerKm,
      };

  factory TransportFeeSettings.fromJson(Map<String, dynamic> json) {
    return TransportFeeSettings(
      providerId: json['providerId'] as String? ?? 'default_provider',
      feeType: TransportFeeType.values.firstWhere(
        (e) => e.name == json['feeType'],
        orElse: () => TransportFeeType.free,
      ),
      fixedFee: (json['fixedFee'] as num?)?.toDouble() ?? 350.0,
      baseFee: (json['baseFee'] as num?)?.toDouble() ?? 200.0,
      chargePerKm: (json['chargePerKm'] as num?)?.toDouble() ?? 50.0,
    );
  }
}
