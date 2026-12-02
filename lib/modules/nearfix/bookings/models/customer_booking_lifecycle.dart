import '../../quotations/models/demo_quote.dart';

enum CustomerCancellationState { requested, approved, rejected }

/// Customer confirmations and cancellation records stored with the booking.
class CustomerBookingLifecycle {
  const CustomerBookingLifecycle({
    this.enRouteAt,
    this.startRequestedAt,
    this.arrivalConfirmedAt,
    this.quotationApprovedAt,
    this.quotation,
    this.completionRequestedAt,
    this.completionConfirmedAt,
    this.startRejectedAt,
    this.completionRejectedAt,
    this.completionRejectionReason,
    this.completionEvidence,
    this.issueReviewAt,
    this.cancellationRequestedAt,
    this.cancellationDecidedAt,
    this.cancellationState,
    this.cancellationReason,
    this.cancellationEvidence,
    this.cancellationDecisionReason,
    this.cancellationTransport = 0,
    this.cancellationFine = 0,
    this.cancellationPaidAt,
  });

  final DateTime? enRouteAt;
  final DateTime? startRequestedAt;
  final DateTime? arrivalConfirmedAt;
  final DateTime? quotationApprovedAt;
  final DemoQuoteDraft? quotation;
  final DateTime? completionRequestedAt;
  final DateTime? completionConfirmedAt;
  final DateTime? startRejectedAt;
  final DateTime? completionRejectedAt;
  final String? completionRejectionReason;
  final String? completionEvidence;
  final DateTime? issueReviewAt;
  final DateTime? cancellationRequestedAt;
  final DateTime? cancellationDecidedAt;
  final CustomerCancellationState? cancellationState;
  final String? cancellationReason;
  final String? cancellationEvidence;
  final String? cancellationDecisionReason;
  final num cancellationTransport;
  final num cancellationFine;
  final DateTime? cancellationPaidAt;

  bool get awaitingStart =>
      startRequestedAt != null &&
      arrivalConfirmedAt == null &&
      (startRejectedAt == null || startRequestedAt!.isAfter(startRejectedAt!));

  bool get awaitingCompletion =>
      completionRequestedAt != null &&
      completionConfirmedAt == null &&
      (completionRejectedAt == null ||
          completionRequestedAt!.isAfter(completionRejectedAt!));

  bool get cancellationPending =>
      cancellationState == CustomerCancellationState.requested;

  num get cancellationTotal => cancellationTransport + cancellationFine;

  CustomerBookingLifecycle withChanges(Map<String, Object?> changes) =>
      CustomerBookingLifecycle.fromJson({...toJson(), ...changes});

  Map<String, Object?> toJson() => {
    'enRouteAt': enRouteAt?.toIso8601String(),
    'startRequestedAt': startRequestedAt?.toIso8601String(),
    'arrivalConfirmedAt': arrivalConfirmedAt?.toIso8601String(),
    'quotationApprovedAt': quotationApprovedAt?.toIso8601String(),
    'quotation': quotation?.toCustomerJson(),
    'completionRequestedAt': completionRequestedAt?.toIso8601String(),
    'completionConfirmedAt': completionConfirmedAt?.toIso8601String(),
    'startRejectedAt': startRejectedAt?.toIso8601String(),
    'completionRejectedAt': completionRejectedAt?.toIso8601String(),
    'completionRejectionReason': completionRejectionReason,
    'completionEvidence': completionEvidence,
    'issueReviewAt': issueReviewAt?.toIso8601String(),
    'cancellationRequestedAt': cancellationRequestedAt?.toIso8601String(),
    'cancellationDecidedAt': cancellationDecidedAt?.toIso8601String(),
    'cancellationState': cancellationState?.name,
    'cancellationReason': cancellationReason,
    'cancellationEvidence': cancellationEvidence,
    'cancellationDecisionReason': cancellationDecisionReason,
    'cancellationTransport': cancellationTransport,
    'cancellationFine': cancellationFine,
    'cancellationPaidAt': cancellationPaidAt?.toIso8601String(),
  };

  factory CustomerBookingLifecycle.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '');
    return CustomerBookingLifecycle(
      enRouteAt: time('enRouteAt'),
      startRequestedAt: time('startRequestedAt'),
      arrivalConfirmedAt: time('arrivalConfirmedAt'),
      quotationApprovedAt: time('quotationApprovedAt'),
      quotation: json['quotation'] is Map<String, dynamic>
          ? DemoQuoteDraft.fromCustomerJson(
              json['quotation'] as Map<String, dynamic>,
            )
          : null,
      completionRequestedAt: time('completionRequestedAt'),
      completionConfirmedAt: time('completionConfirmedAt'),
      startRejectedAt: time('startRejectedAt'),
      completionRejectedAt: time('completionRejectedAt'),
      completionRejectionReason: json['completionRejectionReason'] as String?,
      completionEvidence: json['completionEvidence'] as String?,
      issueReviewAt: time('issueReviewAt'),
      cancellationRequestedAt: time('cancellationRequestedAt'),
      cancellationDecidedAt: time('cancellationDecidedAt'),
      cancellationState: CustomerCancellationState.values
          .asNameMap()[json['cancellationState']],
      cancellationReason: json['cancellationReason'] as String?,
      cancellationEvidence: json['cancellationEvidence'] as String?,
      cancellationDecisionReason: json['cancellationDecisionReason'] as String?,
      cancellationTransport: json['cancellationTransport'] as num? ?? 0,
      cancellationFine: json['cancellationFine'] as num? ?? 0,
      cancellationPaidAt: time('cancellationPaidAt'),
    );
  }
}
