import 'package:flutter/material.dart';
import '../services/olympus_commission_calculator.dart';

/// Customer payment status for a completed job.
enum CustomerPaymentStatus {
  paid,
  pending,
}

/// Payment method options.
enum PaymentMethod {
  cash,
  card,
  online,
}

/// Settlement status of platform commission owed to NearFix.
enum CommissionSettlementStatus {
  pending,
  partial,
  settled,
  unsettled,
  partiallySettled,
}

/// Date filter options for the Earnings History list.
enum EarningsDateFilter {
  all,
  today,
  thisWeek,
  thisMonth,
}

/// Complete earnings and financial record for a provider's job.
class DemoJobEarningsRecord {
  final String id;
  final String jobReference;
  final String serviceName;
  final String serviceCategory;
  final String? serviceAssetPath;
  final IconData? serviceIcon;
  final DateTime completionDate;
  final DateTime? paymentDate;
  final double laborAmount;
  final double materialsAmount;
  final CustomerPaymentStatus paymentStatus;
  final String? paymentMethod;
  final double commissionCollected;
  final CommissionSettlementStatus commissionSettlementStatus;
  final String? receiptReference;
  final String? customerNameOverride;
  final String? customerPhoneOverride;
  final bool isTransportFeeBreakdown;
  final String providerId;

  /// Commission the backend calculated for a live payment (labour only).
  /// Demo records leave it null and use the local calculator.
  final double? backendCommission;

  const DemoJobEarningsRecord({
    required this.id,
    required this.jobReference,
    required this.serviceName,
    required this.serviceCategory,
    this.serviceAssetPath,
    this.serviceIcon,
    required this.completionDate,
    this.paymentDate,
    required this.laborAmount,
    this.materialsAmount = 0.0,
    required this.paymentStatus,
    this.paymentMethod,
    this.commissionCollected = 0.0,
    this.commissionSettlementStatus = CommissionSettlementStatus.pending,
    this.receiptReference,
    this.customerNameOverride,
    this.customerPhoneOverride,
    this.isTransportFeeBreakdown = false,
    this.providerId = 'ravi_ac_01',
    this.backendCommission,
  });

  bool get isPaid => paymentStatus == CustomerPaymentStatus.paid;

  // Convenient Aliases
  String get serviceTitle => serviceName;
  String get category => serviceCategory;
  double get laborCharge => laborAmount;
  double get materialsCharge => materialsAmount;
  CommissionSettlementStatus get commissionStatus => commissionSettlementStatus;

  String get customerName {
    if (customerNameOverride != null) return customerNameOverride!;
    if (id.contains('ceiling_fan') || serviceName.contains('Ceiling Fan')) {
      return 'Nimal Perera';
    } else if (id.contains('water_pipe') || serviceName.contains('Water Pipe')) {
      return 'Sunil Silva';
    } else if (id.contains('socket') || serviceName.contains('Socket')) {
      return 'Kamal Fernando';
    } else {
      return 'Priya Wickramasinghe';
    }
  }

  String get customerPhone => customerPhoneOverride ?? '+94 77 123 4567';

  PaymentMethod get customerPaymentMethod {
    final methodStr = (paymentMethod ?? 'Cash').toLowerCase();
    if (methodStr.contains('card')) return PaymentMethod.card;
    if (methodStr.contains('bank') || methodStr.contains('online')) {
      return PaymentMethod.online;
    }
    return PaymentMethod.cash;
  }

  /// Total invoice amount presented to the customer (labor + materials).
  double get totalCustomerInvoice => laborAmount + materialsAmount;

  /// Amount paid by the customer so far.
  double get amountPaid => isPaid ? totalCustomerInvoice : 0.0;

  /// Remaining unpaid customer balance.
  double get remainingCustomerPayment => isPaid ? 0.0 : totalCustomerInvoice;

  /// Progressive commission calculation results.
  /// Commission is assessed on labor only when customer payment is confirmed.
  OlympusCommissionResult get commissionResult =>
      OlympusCommissionCalculator.calculate(isPaid ? laborAmount : 0.0);

  /// Total assessed platform commission.
  double get totalCommissionAssessed =>
      isPaid ? (backendCommission ?? commissionResult.totalCommission) : 0.0;

  /// Commission outstanding (assessed commission minus reconciled collected).
  double get commissionOutstanding => isPaid
      ? (totalCommissionAssessed - commissionCollected)
          .clamp(0.0, double.infinity)
      : 0.0;

  /// Gross paid labor earnings (materials excluded).
  double get grossPaidLaborEarnings => isPaid ? laborAmount : 0.0;

  /// Net labor earnings for paid jobs (gross labor minus platform commission).
  double get netLaborEarnings => isPaid
      ? (laborAmount - totalCommissionAssessed).clamp(0.0, double.infinity)
      : 0.0;

  /// Total provider entitlement before provider operating expenses & payout.
  double get totalProviderEntitlement =>
      netLaborEarnings + (isPaid ? materialsAmount : 0.0);

  // Formatted String Getters
  String get formattedLaborCharge =>
      OlympusCommissionCalculator.formatCurrency(laborAmount);

  String get formattedMaterialsCharge =>
      OlympusCommissionCalculator.formatCurrency(materialsAmount);

  String get formattedTotalCustomerCharge =>
      OlympusCommissionCalculator.formatCurrency(totalCustomerInvoice);

  String get formattedCommissionAmount =>
      OlympusCommissionCalculator.formatCurrency(totalCommissionAssessed);

  String get formattedNetLaborEarnings =>
      OlympusCommissionCalculator.formatCurrency(netLaborEarnings);

  String get formattedNetProviderPayout =>
      OlympusCommissionCalculator.formatCurrency(totalProviderEntitlement);

  String get formattedDate =>
      '${completionDate.year}-${completionDate.month.toString().padLeft(2, '0')}-${completionDate.day.toString().padLeft(2, '0')}';

  String get formattedTime =>
      '${completionDate.hour.toString().padLeft(2, '0')}:${completionDate.minute.toString().padLeft(2, '0')}';

  DemoJobEarningsRecord copyWith({
    String? id,
    String? jobReference,
    String? serviceName,
    String? serviceCategory,
    String? serviceAssetPath,
    IconData? serviceIcon,
    DateTime? completionDate,
    DateTime? paymentDate,
    double? laborAmount,
    double? materialsAmount,
    CustomerPaymentStatus? paymentStatus,
    String? paymentMethod,
    double? commissionCollected,
    CommissionSettlementStatus? commissionSettlementStatus,
    String? receiptReference,
    String? customerNameOverride,
    String? customerPhoneOverride,
    bool? isTransportFeeBreakdown,
    String? providerId,
    double? backendCommission,
  }) {
    return DemoJobEarningsRecord(
      id: id ?? this.id,
      jobReference: jobReference ?? this.jobReference,
      serviceName: serviceName ?? this.serviceName,
      serviceCategory: serviceCategory ?? this.serviceCategory,
      serviceAssetPath: serviceAssetPath ?? this.serviceAssetPath,
      serviceIcon: serviceIcon ?? this.serviceIcon,
      completionDate: completionDate ?? this.completionDate,
      paymentDate: paymentDate ?? this.paymentDate,
      laborAmount: laborAmount ?? this.laborAmount,
      materialsAmount: materialsAmount ?? this.materialsAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      commissionCollected: commissionCollected ?? this.commissionCollected,
      commissionSettlementStatus:
          commissionSettlementStatus ?? this.commissionSettlementStatus,
      receiptReference: receiptReference ?? this.receiptReference,
      customerNameOverride: customerNameOverride ?? this.customerNameOverride,
      customerPhoneOverride:
          customerPhoneOverride ?? this.customerPhoneOverride,
      isTransportFeeBreakdown:
          isTransportFeeBreakdown ?? this.isTransportFeeBreakdown,
      providerId: providerId ?? this.providerId,
      backendCommission: backendCommission ?? this.backendCommission,
    );
  }
}

/// Record representing a reconciled commission settlement payment.
class DemoCommissionSettlementRecord {
  final String settlementReference;
  final String jobReference;
  final String serviceName;
  final double amountCollected;
  final DateTime settlementDate;
  final String paymentMethod;
  final String receiptReference;
  final String status;

  const DemoCommissionSettlementRecord({
    required this.settlementReference,
    required this.jobReference,
    required this.serviceName,
    required this.amountCollected,
    required this.settlementDate,
    required this.paymentMethod,
    required this.receiptReference,
    this.status = 'Collected',
  });

  String get id => settlementReference;

  String get formattedAmount =>
      OlympusCommissionCalculator.formatCurrency(amountCollected);

  String get formattedDate =>
      '${settlementDate.year}-${settlementDate.month.toString().padLeft(2, '0')}-${settlementDate.day.toString().padLeft(2, '0')}';

  String get formattedTime =>
      '${settlementDate.hour.toString().padLeft(2, '0')}:${settlementDate.minute.toString().padLeft(2, '0')}';
}
