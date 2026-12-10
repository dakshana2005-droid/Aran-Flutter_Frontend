/// Model representing a sample service estimate with labour and transport line items.
class ServiceEstimate {
  const ServiceEstimate({
    required this.serviceName,
    required this.labourCharge,
    required this.transportFee,
    this.distanceKm,
    this.ratePerKm,
  });

  final String serviceName;
  final double labourCharge;
  final double transportFee;
  final double? distanceKm;
  final double? ratePerKm;

  /// Total estimated cost calculated dynamically from line items.
  double get total => labourCharge + transportFee;
}
