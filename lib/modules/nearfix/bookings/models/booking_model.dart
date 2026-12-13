import '../repositories/live_booking_meta.dart';
import 'customer_booking_lifecycle.dart';
import '../../feedback/models/booking_review.dart';
import '../utils/booking_schedule_utils.dart';

/// Status of a NearFix customer booking lifecycle.
enum BookingStatus {
  pendingConfirmation,
  confirmed,
  inProgress,
  completed,
  cancelled,
}

/// Request acceptance status representing provider response state.
enum BookingRequestStatus {
  pendingAcceptance,
  accepted,
  declined,
  expired,
  cancelled,
}

/// Method used when cancelling an accepted booking.
enum CancellationMethod {
  none,
  directWithinTwoHours,
  adminPermission,
  validReason,
}

/// Pending cancellation workflow state awaiting Admin or Valid Reason verification.
enum CancellationPendingType {
  none,
  adminPermission,
  validReason,
}

/// Customer confirmation state for provider arrival before starting work.
enum ArrivalConfirmationStatus {
  none,
  awaitingCustomer,
  confirmed,
  rejected,
}

/// Customer confirmation state for service completion before closing job.
enum CompletionConfirmationStatus {
  none,
  awaitingCustomer,
  confirmed,
  rejected,
}

enum BookingPaymentState {
  unpaid,
  pending,
  paid,
  failed,
  refunded,
}

/// Model representing a submitted customer booking request.
class BookingModel {
  BookingModel({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.providerAvatar,
    required this.serviceNames,
    required this.category,
    required this.location,
    required this.locationLabel,
    required this.scheduledDate,
    required this.timeSlot,
    required this.status,
    required this.createdAt,
    required this.estimatedTotal,
    this.approvedQuoteAmount,
    this.isQuoteApproved = true,
    this.isWorkFinished = true,
    this.selectedPaymentMethod,
    this.paymentStatus = 'Pending',
    this.isSimulated = true,
    this.otherServiceDescription,
    this.hasSavedBill = false,
    this.billReference,
    this.serviceProgress,
    this.cancellationDateTime,
    this.cancelledBy,
    this.cancellationReason,
    this.refundStatus,
    BookingRequestStatus? requestStatus,
    DateTime? requestExpiryTimestamp,
    this.providerResponseTimestamp,
    bool? hasShownResponsePopup,
    this.customerId,
    this.fullAddress,
    this.landmark,
    this.latitude,
    this.longitude,
    this.customerName,
    this.customerPhone,
    this.providerPhone,
    this.isContactAuthorized = true,
    this.isLocationAuthorized = true,
    this.completionDateTime,
    this.demoPaymentConfirmedAt,
    this.customerLifecycle,
    this.customerCompletionNotes,
    this.customerReview,
    this.approvedBillItems,
    this.serviceCharge,
    this.transportFee,
    this.acceptanceTimestamp,
    this.cancellationPendingType = CancellationPendingType.none,
    this.cancellationMethod = CancellationMethod.none,
    this.cancellationRejectionReason,
    this.selectedValidReasonCategory,
    this.cancellationExplanation,
    this.arrivalConfirmationStatus = ArrivalConfirmationStatus.none,
    this.arrivalRequestedAt,
    this.jobStartTimestamp,
    this.arrivalRejectionMessage,
    this.completionConfirmationStatus = CompletionConfirmationStatus.none,
    this.completionRequestedAt,
    this.completionRejectionMessage,
  })  : requestStatus = requestStatus ??
            ((status == BookingStatus.confirmed ||
                    status == BookingStatus.inProgress ||
                    status == BookingStatus.completed)
                ? BookingRequestStatus.accepted
                : BookingRequestStatus.pendingAcceptance),
        requestExpiryTimestamp = isSimulated &&
                status == BookingStatus.pendingConfirmation &&
                (requestStatus == null ||
                    requestStatus == BookingRequestStatus.pendingAcceptance)
            ? createdAt.add(bookingResponseTimeout)
            : requestExpiryTimestamp,
        hasShownResponsePopup = hasShownResponsePopup ??
            (status == BookingStatus.confirmed ||
                status == BookingStatus.inProgress ||
                status == BookingStatus.completed);

  final String id;
  final String providerId;
  final String providerName;
  final String providerAvatar;
  final List<String> serviceNames;
  final String category;
  final String location;
  final String locationLabel;
  final DateTime scheduledDate;
  final String timeSlot;
  final BookingStatus status;
  final DateTime createdAt;
  final num estimatedTotal;
  final num? approvedQuoteAmount;
  final bool isQuoteApproved;
  final bool isWorkFinished;
  final String? selectedPaymentMethod;
  final String paymentStatus;
  final bool isSimulated;
  final String? otherServiceDescription;
  final bool hasSavedBill;
  final String? billReference;
  final String? serviceProgress;
  final DateTime? cancellationDateTime;
  final String? cancelledBy;
  final String? cancellationReason;
  final String? refundStatus;
  final BookingRequestStatus requestStatus;
  final DateTime? requestExpiryTimestamp;
  final DateTime? providerResponseTimestamp;
  final bool hasShownResponsePopup;
  final String? customerId;
  final String? fullAddress;
  final String? landmark;
  final double? latitude;
  final double? longitude;
  final String? customerName;
  final String? customerPhone;

  /// Provider mobile shared by the backend while the booking is accepted
  /// and work has not started (customer view).
  final String? providerPhone;
  final bool isContactAuthorized;
  final bool isLocationAuthorized;
  final DateTime? completionDateTime;
  final DateTime? demoPaymentConfirmedAt;
  final CustomerBookingLifecycle? customerLifecycle;
  final String? customerCompletionNotes;
  final BookingReview? customerReview;
  final Map<String, num>? approvedBillItems;
  final num? serviceCharge;
  final num? transportFee;
  final DateTime? acceptanceTimestamp;
  final CancellationPendingType cancellationPendingType;
  final CancellationMethod cancellationMethod;
  final String? cancellationRejectionReason;
  final String? selectedValidReasonCategory;
  final String? cancellationExplanation;
  final ArrivalConfirmationStatus arrivalConfirmationStatus;
  final DateTime? arrivalRequestedAt;
  final DateTime? jobStartTimestamp;
  final String? arrivalRejectionMessage;
  final CompletionConfirmationStatus completionConfirmationStatus;
  final DateTime? completionRequestedAt;
  final String? completionRejectionMessage;

  DateTime? get effectiveAcceptanceTimestamp =>
      acceptanceTimestamp ?? providerResponseTimestamp;

  /// Free cancellation deadline: the server's (it depends on the booking
  /// type) for live bookings, otherwise 2 hours from acceptance.
  DateTime? get directCancellationDeadline =>
      (isSimulated ? null : LiveBookingMeta.of(id)?.cancellationDeadline) ??
      effectiveAcceptanceTimestamp?.add(const Duration(hours: 2));

  bool get isCancellationPending =>
      cancellationPendingType != CancellationPendingType.none ||
      customerLifecycle?.cancellationPending == true;

  bool get isAwaitingArrivalConfirmation =>
      status == BookingStatus.confirmed &&
      (customerLifecycle?.awaitingStart ??
          (arrivalConfirmationStatus == ArrivalConfirmationStatus.awaitingCustomer));

  bool get isAwaitingCompletionConfirmation =>
      status == BookingStatus.inProgress &&
      (customerLifecycle?.awaitingCompletion ??
          (completionConfirmationStatus == CompletionConfirmationStatus.awaitingCustomer));

  /// True only while the booking is confirmed (not started), not awaiting
  /// cancellation/arrival confirmation, and strictly before the 2-hour deadline.
  bool canCancelDirectly([DateTime? now]) {
    if (status != BookingStatus.confirmed) return false;
    if (isCancellationPending) return false;
    if (arrivalConfirmationStatus ==
        ArrivalConfirmationStatus.awaitingCustomer) {
      return false;
    }
    final deadline = directCancellationDeadline;
    if (deadline == null) return false;
    final current = now ?? BookingClock.now();
    return current.isBefore(deadline);
  }

  /// Remaining time before the 2-hour direct cancellation window expires.
  Duration remainingDirectCancellationTime([DateTime? now]) {
    final deadline = directCancellationDeadline;
    if (deadline == null || !canCancelDirectly(now)) return Duration.zero;
    final current = now ?? BookingClock.now();
    final diff = deadline.difference(current);
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get canRequestArrival =>
      status == BookingStatus.confirmed &&
      isQuoteApproved &&
      !isCancellationPending &&
      !isAwaitingArrivalConfirmation &&
      customerLifecycle?.arrivalConfirmedAt == null;

  bool get canRequestCompletion =>
      status == BookingStatus.inProgress &&
      !isCancellationPending &&
      !isAwaitingCompletionConfirmation &&
      (customerLifecycle == null || !isWorkFinished);

  BookingPaymentState get paymentState {
    final value = paymentStatus.trim().toLowerCase();
    switch (value) {
      case 'paid':
      case 'paid (demo)':
      case 'paid (simulated)':
        // Old demo data could contain a paid label before job completion.
        // Preserve completed and post-acceptance cancellation history.
        if ((isSimulated && demoPaymentConfirmedAt != null &&
                isActive && isWorkFinished) ||
            status == BookingStatus.completed ||
            (status == BookingStatus.cancelled &&
                requestStatus == BookingRequestStatus.accepted)) {
          return BookingPaymentState.paid;
        }
        return BookingPaymentState.unpaid;
      case 'failed':
      case 'payment failed':
        return BookingPaymentState.failed;
      case 'refunded':
        return BookingPaymentState.refunded;
      case 'payment pending':
        // Live cash: recorded on the backend, waiting for the provider to
        // confirm receipt.
        return usesOnlinePayment || !isSimulated
            ? BookingPaymentState.pending
            : BookingPaymentState.unpaid;
      case 'pending':
        return BookingPaymentState.unpaid;
      default:
        return BookingPaymentState.unpaid;
    }
  }

  bool get hasActualPayment => paymentState == BookingPaymentState.paid;

  bool get hasUnconfirmedPaidLabel =>
      !hasActualPayment &&
      const {'paid', 'paid (demo)', 'paid (simulated)'}
          .contains(paymentStatus.trim().toLowerCase());

  bool get isPaymentPending => paymentState == BookingPaymentState.pending;

  bool get isNotPaid => paymentState == BookingPaymentState.unpaid;

  String get displayPaymentStatus => switch (paymentState) {
        BookingPaymentState.unpaid => 'Unpaid',
        BookingPaymentState.pending => 'Payment Pending',
        BookingPaymentState.paid => isSimulated ? 'Paid (Demo)' : 'Paid',
        BookingPaymentState.failed => 'Payment Failed',
        BookingPaymentState.refunded => 'Refunded',
      };

  String get amountLabel {
    if (hasActualPayment) return 'Paid Amount';
    // The amount is final only after the customer confirms completion.
    if (isFinalAmountConfirmed) return 'Final Amount';
    if (isQuoteApproved) return 'Approved Quote';
    return 'Starting Price';
  }

  bool get isFinalAmountConfirmed =>
      (status == BookingStatus.completed || customerLifecycle?.completionConfirmedAt != null) &&
      isWorkFinished && isQuoteApproved;

  bool get isCustomerConfirmationPending =>
      isActive && isWorkFinished && isQuoteApproved &&
      (customerLifecycle == null ||
          (customerLifecycle!.awaitingCompletion &&
              !isCancellationPending));

  bool get usesOnlinePayment {
    final method = selectedPaymentMethod?.toLowerCase() ?? '';
    return method.contains('online') ||
        method.contains('card') ||
        method.contains('wallet');
  }

  bool get canConfirmCustomerCompletion =>
      isCustomerConfirmationPending &&
      (customerLifecycle != null || !usesOnlinePayment || hasActualPayment);

  /// Primary outcome title for cancelled, declined, or expired requests.
  String get outcomeTitle {
    if (requestStatus == BookingRequestStatus.expired) {
      return 'Expired – No Response';
    }
    if (requestStatus == BookingRequestStatus.declined) {
      return 'Declined';
    }
    return 'Cancelled';
  }

  /// Detailed outcome description, falling back to canonical defaults.
  String get outcomeDescription {
    if (cancellationReason != null && cancellationReason!.trim().isNotEmpty) {
      return cancellationReason!;
    }
    if (requestStatus == BookingRequestStatus.expired) {
      return 'The provider did not respond before the deadline.';
    }
    if (requestStatus == BookingRequestStatus.declined) {
      return 'The provider declined your booking request.';
    }
    return 'Your booking request has been cancelled.';
  }

  /// Resolves service progress title dynamically:
  /// - Work in Progress
  /// - On the Way
  /// - Provider Confirmed
  String get progressTitle {
    if (status == BookingStatus.completed) return 'Completed';
    final lifecycle = customerLifecycle;
    if (lifecycle != null) {
      if (lifecycle.cancellationPending) return 'Cancellation Under Review';
      if (lifecycle.completionConfirmedAt != null) {
        return selectedPaymentMethod == 'Cash Payment'
            ? 'Awaiting cash receipt confirmation (Demo)'
            : 'Customer Confirmed Completion';
      }
      if (isAwaitingAcceptance) return 'Awaiting Provider Acceptance';
      if (isCustomerConfirmationPending) return 'Awaiting Completion Confirmation';
      return serviceProgress ?? 'Provider Accepted – Awaiting Provider Arrival';
    }
    if (isCustomerConfirmationPending) return 'Awaiting Completion Confirmation';
    if (status != BookingStatus.inProgress) return 'Provider Confirmed';
    final progress = serviceProgress?.trim();
    if (progress != null && progress.isNotEmpty) {
      if (progress.toLowerCase().contains('way')) return 'On the Way';
      if (progress.toLowerCase().contains('confirm') ||
          progress.toLowerCase().contains('accept')) {
        return 'Provider Confirmed';
      }
      if (progress.toLowerCase().contains('progress') ||
          progress.toLowerCase().contains('start')) {
        return 'Work in Progress';
      }
      return progress;
    }
    if (status == BookingStatus.inProgress) {
      return 'Work in Progress';
    }
    return 'Provider Confirmed';
  }

  /// Resolves the description corresponding to the progress title.
  String get progressDescription {
    final title = progressTitle;
    if (isCustomerConfirmationPending) {
      return 'The provider has marked the service work as finished.';
    }
    if (title == 'On the Way') {
      return 'Your provider is on the way.';
    } else if (title == 'Provider Confirmed') {
      return 'Your provider has accepted the booking. Work has not started yet.';
    }
    return 'The technician has started the service. Work is not finished yet.';
  }

  /// Resolves the approved amount from the latest approved quote if present,
  /// otherwise falls back to the estimated total.
  num get effectiveAmount =>
      isQuoteApproved ? approvedQuoteAmount ?? estimatedTotal : estimatedTotal;

  /// True if the booking has a valid positive estimated service amount.
  bool get hasEstimatedAmount => estimatedTotal > 0;

  /// Returns true if booking is currently awaiting provider acceptance.
  bool get isAwaitingAcceptance =>
      requestStatus == BookingRequestStatus.pendingAcceptance &&
      status == BookingStatus.pendingConfirmation;

  /// Returns true if provider has accepted the request.
  bool get isRequestAccepted => requestStatus == BookingRequestStatus.accepted;

  /// Returns true if provider declined the request.
  bool get isRequestDeclined => requestStatus == BookingRequestStatus.declined;

  /// Returns true if booking request expired without a response.
  bool get isRequestExpired => requestStatus == BookingRequestStatus.expired;

  /// Returns true if booking has been accepted and scheduled for service
  /// (before work starts).
  bool get isScheduled =>
      status == BookingStatus.confirmed && !isWorkFinished &&
      customerLifecycle == null;

  bool get isPending =>
      status == BookingStatus.pendingConfirmation || isScheduled;

  bool get isActive =>
      !isCancelledDeclinedOrExpired &&
      (status == BookingStatus.inProgress ||
          (status == BookingStatus.confirmed &&
              (isWorkFinished || customerLifecycle != null)));

  static const workflowDemoIdPrefix = 'NF-DEMO-WORKFLOW-';

  bool get isWorkflowDemo =>
      isSimulated && id.startsWith(workflowDemoIdPrefix);

  /// Returns true if the booking was cancelled by the customer.
  bool get isCancelledByCustomer =>
      status == BookingStatus.cancelled &&
      (requestStatus == BookingRequestStatus.cancelled ||
          cancelledBy?.toLowerCase() == 'customer');

  /// Returns true if the booking was cancelled, declined, or expired
  /// before provider acceptance occurred.
  bool get isCancelledBeforeAcceptance {
    if (requestStatus == BookingRequestStatus.declined ||
        requestStatus == BookingRequestStatus.expired ||
        requestStatus == BookingRequestStatus.cancelled) {
      return true;
    }
    if (status == BookingStatus.cancelled &&
        requestStatus != BookingRequestStatus.accepted) {
      return true;
    }
    return false;
  }

  /// True if the booking is cancelled, declined, or expired.
  bool get isCancelledDeclinedOrExpired =>
      status == BookingStatus.cancelled ||
      requestStatus == BookingRequestStatus.cancelled ||
      requestStatus == BookingRequestStatus.declined ||
      requestStatus == BookingRequestStatus.expired;

  /// True if the provider has accepted the booking request.
  bool get isProviderAccepted {
    if (isCancelledDeclinedOrExpired) return false;
    if (isAwaitingAcceptance) return false;
    if (status == BookingStatus.pendingConfirmation) return false;
    return requestStatus == BookingRequestStatus.accepted ||
        status == BookingStatus.confirmed ||
        status == BookingStatus.inProgress ||
        status == BookingStatus.completed;
  }

  /// The provider has started (or already finished) the work.
  bool get hasWorkStarted =>
      jobStartTimestamp != null ||
      isWorkFinished ||
      status == BookingStatus.inProgress ||
      status == BookingStatus.completed;

  /// Accepted but work not yet started: the only window in which chat,
  /// call/SMS contact and normal cancellation are offered.
  bool get isInPreWorkWindow => isProviderAccepted && !hasWorkStarted;

  bool get isOnlinePaymentEligible =>
      isSimulated &&
      isProviderAccepted &&
      (customerLifecycle == null
          ? (isFinalAmountConfirmed || isCustomerConfirmationPending)
          : (isFinalAmountConfirmed && !isCancellationPending)) &&
      effectiveAmount.isFinite &&
      effectiveAmount > 0 &&
      paymentState != BookingPaymentState.paid &&
      paymentState != BookingPaymentState.refunded;

  /// Returns true if an unexpected payment or refund status is attached to a
  /// pre-acceptance cancellation.
  bool get hasPaymentInconsistency =>
      isCancelledBeforeAcceptance &&
      (hasActualPayment ||
          (refundStatus != null && refundStatus!.trim().isNotEmpty));

  /// Calculates the remaining response duration until the request expires.
  /// Never returns negative duration.
  /// When the pending request closes: the server deadline for live bookings
  /// (by booking type), else the local simulated expiry.
  DateTime? get effectiveResponseDeadline =>
      (isSimulated ? null : LiveBookingMeta.of(id)?.responseDeadline) ??
      requestExpiryTimestamp;

  Duration remainingResponseTime([DateTime? now]) {
    final deadline = effectiveResponseDeadline;
    if (deadline == null || !isAwaitingAcceptance) {
      return Duration.zero;
    }
    final current = now ?? BookingClock.now();
    final diff = deadline.difference(current);
    if (diff.isNegative) return Duration.zero;
    if (isSimulated && diff > bookingResponseTimeout) {
      return bookingResponseTimeout;
    }
    return diff;
  }

  /// Formats remaining response time as HH:MM:SS.
  String formatRemainingResponseTime([DateTime? now]) {
    final totalSeconds =
        (remainingResponseTime(now).inMicroseconds /
                Duration.microsecondsPerSecond)
            .ceil();
    final hours = totalSeconds ~/ Duration.secondsPerHour;
    final minutes = totalSeconds ~/ Duration.secondsPerMinute % 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Calculates progress fraction (0.0 to 1.0) of remaining response time.
  double responseTimeProgressFraction([DateTime? now]) {
    final deadline = effectiveResponseDeadline;
    if (deadline == null) return 0;
    final duration =
        isSimulated ? bookingResponseTimeout : deadline.difference(createdAt);
    if (duration <= Duration.zero) return 0;
    final fraction =
        remainingResponseTime(now).inMicroseconds / duration.inMicroseconds;
    return fraction.clamp(0.0, 1.0);
  }

  BookingModel copyWith({
    String? id,
    String? providerId,
    String? providerName,
    String? providerAvatar,
    List<String>? serviceNames,
    String? category,
    String? location,
    String? locationLabel,
    DateTime? scheduledDate,
    String? timeSlot,
    BookingStatus? status,
    DateTime? createdAt,
    num? estimatedTotal,
    num? approvedQuoteAmount,
    bool clearApprovedQuoteAmount = false,
    bool? isQuoteApproved,
    bool? isWorkFinished,
    String? selectedPaymentMethod,
    bool clearSelectedPaymentMethod = false,
    String? paymentStatus,
    bool? isSimulated,
    String? otherServiceDescription,
    bool? hasSavedBill,
    String? billReference,
    bool clearBillReference = false,
    String? serviceProgress,
    DateTime? cancellationDateTime,
    String? cancelledBy,
    String? cancellationReason,
    String? refundStatus,
    bool clearRefundStatus = false,
    BookingRequestStatus? requestStatus,
    DateTime? requestExpiryTimestamp,
    DateTime? providerResponseTimestamp,
    bool? hasShownResponsePopup,
    String? customerId,
    String? fullAddress,
    String? landmark,
    double? latitude,
    double? longitude,
    String? customerName,
    String? customerPhone,
    String? providerPhone,
    bool? isContactAuthorized,
    bool? isLocationAuthorized,
    DateTime? completionDateTime,
    DateTime? demoPaymentConfirmedAt,
    CustomerBookingLifecycle? customerLifecycle,
    String? customerCompletionNotes,
    BookingReview? customerReview,
    bool clearCustomerReview = false,
    Map<String, num>? approvedBillItems,
    num? serviceCharge,
    num? transportFee,
    DateTime? acceptanceTimestamp,
    CancellationPendingType? cancellationPendingType,
    CancellationMethod? cancellationMethod,
    String? cancellationRejectionReason,
    bool clearCancellationRejectionReason = false,
    String? selectedValidReasonCategory,
    String? cancellationExplanation,
    ArrivalConfirmationStatus? arrivalConfirmationStatus,
    DateTime? arrivalRequestedAt,
    DateTime? jobStartTimestamp,
    String? arrivalRejectionMessage,
    bool clearArrivalRejectionMessage = false,
    CompletionConfirmationStatus? completionConfirmationStatus,
    DateTime? completionRequestedAt,
    String? completionRejectionMessage,
    bool clearCompletionRejectionMessage = false,
  }) {
    return BookingModel(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      providerName: providerName ?? this.providerName,
      providerAvatar: providerAvatar ?? this.providerAvatar,
      serviceNames: serviceNames ?? this.serviceNames,
      category: category ?? this.category,
      location: location ?? this.location,
      locationLabel: locationLabel ?? this.locationLabel,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      timeSlot: timeSlot ?? this.timeSlot,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      estimatedTotal: estimatedTotal ?? this.estimatedTotal,
      approvedQuoteAmount: clearApprovedQuoteAmount
          ? null
          : (approvedQuoteAmount ?? this.approvedQuoteAmount),
      isQuoteApproved: isQuoteApproved ?? this.isQuoteApproved,
      isWorkFinished: isWorkFinished ?? this.isWorkFinished,
      selectedPaymentMethod: clearSelectedPaymentMethod
          ? null
          : (selectedPaymentMethod ?? this.selectedPaymentMethod),
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isSimulated: isSimulated ?? this.isSimulated,
      otherServiceDescription:
          otherServiceDescription ?? this.otherServiceDescription,
      hasSavedBill: hasSavedBill ?? this.hasSavedBill,
      billReference:
          clearBillReference ? null : (billReference ?? this.billReference),
      serviceProgress: serviceProgress ?? this.serviceProgress,
      cancellationDateTime:
          cancellationDateTime ?? this.cancellationDateTime,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundStatus:
          clearRefundStatus ? null : (refundStatus ?? this.refundStatus),
      requestStatus: requestStatus ?? this.requestStatus,
      requestExpiryTimestamp:
          requestExpiryTimestamp ?? this.requestExpiryTimestamp,
      providerResponseTimestamp:
          providerResponseTimestamp ?? this.providerResponseTimestamp,
      hasShownResponsePopup:
          hasShownResponsePopup ?? this.hasShownResponsePopup,
      customerId: customerId ?? this.customerId,
      fullAddress: fullAddress ?? this.fullAddress,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      providerPhone: providerPhone ?? this.providerPhone,
      isContactAuthorized: isContactAuthorized ?? this.isContactAuthorized,
      isLocationAuthorized: isLocationAuthorized ?? this.isLocationAuthorized,
      completionDateTime: completionDateTime ?? this.completionDateTime,
      demoPaymentConfirmedAt: demoPaymentConfirmedAt ?? this.demoPaymentConfirmedAt,
      customerLifecycle: customerLifecycle ?? this.customerLifecycle,
      customerCompletionNotes:
          customerCompletionNotes ?? this.customerCompletionNotes,
      customerReview: clearCustomerReview
          ? null
          : customerReview ?? this.customerReview,
      approvedBillItems: approvedBillItems ?? this.approvedBillItems,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      transportFee: transportFee ?? this.transportFee,
      acceptanceTimestamp: acceptanceTimestamp ?? this.acceptanceTimestamp,
      cancellationPendingType:
          cancellationPendingType ?? this.cancellationPendingType,
      cancellationMethod: cancellationMethod ?? this.cancellationMethod,
      cancellationRejectionReason: clearCancellationRejectionReason
          ? null
          : (cancellationRejectionReason ?? this.cancellationRejectionReason),
      selectedValidReasonCategory:
          selectedValidReasonCategory ?? this.selectedValidReasonCategory,
      cancellationExplanation:
          cancellationExplanation ?? this.cancellationExplanation,
      arrivalConfirmationStatus:
          arrivalConfirmationStatus ?? this.arrivalConfirmationStatus,
      arrivalRequestedAt: arrivalRequestedAt ?? this.arrivalRequestedAt,
      jobStartTimestamp: jobStartTimestamp ?? this.jobStartTimestamp,
      arrivalRejectionMessage: clearArrivalRejectionMessage
          ? null
          : (arrivalRejectionMessage ?? this.arrivalRejectionMessage),
      completionConfirmationStatus:
          completionConfirmationStatus ?? this.completionConfirmationStatus,
      completionRequestedAt:
          completionRequestedAt ?? this.completionRequestedAt,
      completionRejectionMessage: clearCompletionRejectionMessage
          ? null
          : (completionRejectionMessage ?? this.completionRejectionMessage),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'providerId': providerId,
      'providerName': providerName,
      'providerAvatar': providerAvatar,
      'serviceNames': serviceNames,
      'category': category,
      'location': location,
      'locationLabel': locationLabel,
      'scheduledDate': scheduledDate.toIso8601String(),
      'timeSlot': timeSlot,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'estimatedTotal': estimatedTotal,
      'approvedQuoteAmount': approvedQuoteAmount,
      'isQuoteApproved': isQuoteApproved,
      'isWorkFinished': isWorkFinished,
      'selectedPaymentMethod': selectedPaymentMethod,
      'paymentStatus': paymentStatus,
      'isSimulated': isSimulated,
      'otherServiceDescription': otherServiceDescription,
      'hasSavedBill': hasSavedBill,
      'billReference': billReference,
      'serviceProgress': serviceProgress,
      'cancellationDateTime': cancellationDateTime?.toIso8601String(),
      'cancelledBy': cancelledBy,
      'cancellationReason': cancellationReason,
      'refundStatus': refundStatus,
      'requestStatus': requestStatus.name,
      'requestExpiryTimestamp': requestExpiryTimestamp?.toIso8601String(),
      'providerResponseTimestamp': providerResponseTimestamp?.toIso8601String(),
      'hasShownResponsePopup': hasShownResponsePopup,
      'customerId': customerId,
      'fullAddress': fullAddress,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'providerPhone': providerPhone,
      'isContactAuthorized': isContactAuthorized,
      'isLocationAuthorized': isLocationAuthorized,
      'completionDateTime': completionDateTime?.toIso8601String(),
      'demoPaymentConfirmedAt': demoPaymentConfirmedAt?.toIso8601String(),
      if (customerLifecycle != null)
        'customerLifecycle': customerLifecycle!.toJson(),
      'customerCompletionNotes': customerCompletionNotes,
      'customerReview': customerReview?.toJson(),
      'approvedBillItems': approvedBillItems,
      'serviceCharge': serviceCharge,
      'transportFee': transportFee,
      'acceptanceTimestamp': acceptanceTimestamp?.toIso8601String(),
      'cancellationPendingType': cancellationPendingType.name,
      'cancellationMethod': cancellationMethod.name,
      'cancellationRejectionReason': cancellationRejectionReason,
      'selectedValidReasonCategory': selectedValidReasonCategory,
      'cancellationExplanation': cancellationExplanation,
      'arrivalConfirmationStatus': arrivalConfirmationStatus.name,
      'arrivalRequestedAt': arrivalRequestedAt?.toIso8601String(),
      'jobStartTimestamp': jobStartTimestamp?.toIso8601String(),
      'arrivalRejectionMessage': arrivalRejectionMessage,
      'completionConfirmationStatus': completionConfirmationStatus.name,
      'completionRequestedAt': completionRequestedAt?.toIso8601String(),
      'completionRejectionMessage': completionRejectionMessage,
    };
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final status = BookingStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => BookingStatus.pendingConfirmation,
    );

    // Resolve request status gracefully from explicit field or inferred lifecycle
    BookingRequestStatus resolvedRequestStatus;
    if (status == BookingStatus.confirmed ||
        status == BookingStatus.inProgress ||
        status == BookingStatus.completed) {
      resolvedRequestStatus = BookingRequestStatus.accepted;
    } else if (json['requestStatus'] != null) {
      resolvedRequestStatus = BookingRequestStatus.values.firstWhere(
        (r) => r.name == json['requestStatus'],
        orElse: () => BookingRequestStatus.pendingAcceptance,
      );
    } else if (status == BookingStatus.cancelled) {
      final by = (json['cancelledBy'] as String?)?.toLowerCase();
      if (by == 'provider') {
        resolvedRequestStatus = BookingRequestStatus.declined;
      } else if (by == 'system') {
        resolvedRequestStatus = BookingRequestStatus.expired;
      } else {
        resolvedRequestStatus = BookingRequestStatus.cancelled;
      }
    } else {
      resolvedRequestStatus = BookingRequestStatus.pendingAcceptance;
    }

    final createdAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
        : DateTime.now();

    final expiry =
        DateTime.tryParse(json['requestExpiryTimestamp']?.toString() ?? '');

    return BookingModel(
      id: json['id'] as String? ?? 'NF-00000',
      providerId: json['providerId'] as String? ?? '',
      providerName: json['providerName'] as String? ?? 'Provider',
      providerAvatar: json['providerAvatar'] as String? ?? '',
      serviceNames: (json['serviceNames'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      category: json['category'] as String? ?? 'Service',
      location: json['location'] as String? ?? '',
      locationLabel: json['locationLabel'] as String? ?? 'Home',
      scheduledDate: json['scheduledDate'] != null
          ? DateTime.tryParse(json['scheduledDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeSlot: json['timeSlot'] as String? ?? '10:00 AM – 12:00 PM',
      status: status,
      createdAt: createdAt,
      estimatedTotal: (json['estimatedTotal'] as num?) ?? 0,
      approvedQuoteAmount: json['approvedQuoteAmount'] as num?,
      isQuoteApproved: (json['isQuoteApproved'] as bool?) ?? true,
      isWorkFinished: (json['isWorkFinished'] as bool?) ?? true,
      selectedPaymentMethod: json['selectedPaymentMethod'] as String?,
      paymentStatus: json['paymentStatus'] as String? ?? 'Pending',
      isSimulated: (json['isSimulated'] as bool?) ?? true,
      otherServiceDescription: json['otherServiceDescription'] as String?,
      hasSavedBill: (json['hasSavedBill'] as bool?) ??
          (json['selectedPaymentMethod'] != null),
      billReference: json['billReference'] as String?,
      serviceProgress: json['serviceProgress'] as String?,
      cancellationDateTime: json['cancellationDateTime'] != null
          ? DateTime.tryParse(json['cancellationDateTime'].toString())
          : null,
      cancelledBy: json['cancelledBy'] as String?,
      cancellationReason: json['cancellationReason'] as String?,
      refundStatus: json['refundStatus'] as String?,
      requestStatus: resolvedRequestStatus,
      requestExpiryTimestamp: expiry,
      providerResponseTimestamp: json['providerResponseTimestamp'] != null
          ? DateTime.tryParse(json['providerResponseTimestamp'].toString())
          : null,
      hasShownResponsePopup: (json['hasShownResponsePopup'] as bool?) ?? false,
      customerId: json['customerId'] as String?,
      fullAddress: json['fullAddress'] as String?,
      landmark: json['landmark'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      providerPhone: json['providerPhone'] as String?,
      isContactAuthorized: (json['isContactAuthorized'] as bool?) ?? true,
      isLocationAuthorized: (json['isLocationAuthorized'] as bool?) ?? true,
      completionDateTime: json['completionDateTime'] != null
          ? DateTime.tryParse(json['completionDateTime'].toString())
          : null,
      demoPaymentConfirmedAt:
          DateTime.tryParse(json['demoPaymentConfirmedAt']?.toString() ?? ''),
      customerLifecycle: json['customerLifecycle'] is Map<String, dynamic>
          ? CustomerBookingLifecycle.fromJson(json['customerLifecycle'] as Map<String, dynamic>)
          : null,
      customerCompletionNotes: json['customerCompletionNotes'] as String?,
      customerReview: json['customerReview'] is Map<String, dynamic>
          ? BookingReview.fromJson(json['customerReview'] as Map<String, dynamic>)
          : null,
      approvedBillItems:
          (json['approvedBillItems'] as Map?)?.cast<String, num>(),
      serviceCharge: json['serviceCharge'] as num?,
      transportFee: json['transportFee'] as num?,
      acceptanceTimestamp: json['acceptanceTimestamp'] != null
          ? DateTime.tryParse(json['acceptanceTimestamp'].toString())
          : null,
      cancellationPendingType: CancellationPendingType.values.firstWhere(
        (v) => v.name == json['cancellationPendingType'],
        orElse: () => CancellationPendingType.none,
      ),
      cancellationMethod: CancellationMethod.values.firstWhere(
        (v) => v.name == json['cancellationMethod'],
        orElse: () => CancellationMethod.none,
      ),
      cancellationRejectionReason:
          json['cancellationRejectionReason'] as String?,
      selectedValidReasonCategory:
          json['selectedValidReasonCategory'] as String?,
      cancellationExplanation: json['cancellationExplanation'] as String?,
      arrivalConfirmationStatus: ArrivalConfirmationStatus.values.firstWhere(
        (v) => v.name == json['arrivalConfirmationStatus'],
        orElse: () => ArrivalConfirmationStatus.none,
      ),
      arrivalRequestedAt: json['arrivalRequestedAt'] != null
          ? DateTime.tryParse(json['arrivalRequestedAt'].toString())
          : null,
      jobStartTimestamp: json['jobStartTimestamp'] != null
          ? DateTime.tryParse(json['jobStartTimestamp'].toString())
          : null,
      arrivalRejectionMessage: json['arrivalRejectionMessage'] as String?,
      completionConfirmationStatus:
          CompletionConfirmationStatus.values.firstWhere(
        (v) => v.name == json['completionConfirmationStatus'],
        orElse: () => CompletionConfirmationStatus.none,
      ),
      completionRequestedAt: json['completionRequestedAt'] != null
          ? DateTime.tryParse(json['completionRequestedAt'].toString())
          : null,
      completionRejectionMessage:
          json['completionRejectionMessage'] as String?,
    );
  }
}
