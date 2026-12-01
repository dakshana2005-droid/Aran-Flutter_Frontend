import 'package:characters/characters.dart';

import '../../earnings/services/demo_earnings_store.dart';
import '../models/booking_model.dart';
import '../models/customer_booking_lifecycle.dart';
import '../models/customer_chat.dart';
import '../utils/booking_schedule_utils.dart';
import 'booking_repository.dart';

enum CustomerCancellationOption { free, options, arrivalReview, underReview }

/// Local customer-side event adapter. Production integrations must authenticate
/// incoming events and apply these checks on the server.
class CustomerBookingWorkflow {
  static DateTime? freeCancellationDeadline(BookingModel booking) =>
      booking.directCancellationDeadline;

  static CustomerCancellationOption? cancellationOption(
    BookingModel booking, {
    DateTime? now,
  }) {
    final lifecycle = booking.customerLifecycle;
    if (lifecycle == null ||
        booking.isCancelledDeclinedOrExpired ||
        booking.status == BookingStatus.completed ||
        lifecycle.completionConfirmedAt != null ||
        booking.hasActualPayment) {
      return null;
    }
    if (booking.isCancellationPending) {
      return CustomerCancellationOption.underReview;
    }
    if (lifecycle.arrivalConfirmedAt != null ||
        lifecycle.startRejectedAt != null ||
        booking.status == BookingStatus.inProgress) {
      return CustomerCancellationOption.arrivalReview;
    }
    final deadline = freeCancellationDeadline(booking);
    if (booking.isAwaitingAcceptance ||
        (deadline != null && (now ?? BookingClock.now()).isBefore(deadline))) {
      return CustomerCancellationOption.free;
    }
    return CustomerCancellationOption.options;
  }

  static BookingModel? _owned(String id) {
    final booking = BookingRepository.getBookingById(id);
    return booking?.customerLifecycle != null &&
            (booking!.customerId == null ||
                booking.customerId == CustomerChatSession.id)
        ? booking
        : null;
  }

  static bool cancelFree(String id) {
    final booking = _owned(id);
    if (booking == null ||
        cancellationOption(booking) != CustomerCancellationOption.free) {
      return false;
    }
    _cancel(booking, 'Cancelled by customer request');
    return true;
  }

  static void _cancel(BookingModel booking, String reason) {
    final now = BookingClock.now();
    BookingRepository.updateBooking(
      booking.copyWith(
        status: BookingStatus.cancelled,
        requestStatus: booking.isProviderAccepted
            ? BookingRequestStatus.accepted
            : BookingRequestStatus.cancelled,
        cancellationDateTime: now,
        cancellationReason: reason,
        cancelledBy: 'Customer',
        hasShownResponsePopup: true,
        paymentStatus: 'Unpaid',
      ),
    );
    BookingRepository.publishCustomerProviderEvent(
      booking,
      CustomerProviderEventType.cancellationConfirmed,
      now,
      reason: reason,
    );
  }

  static bool requestCancellation(
    String id,
    String reason, {
    String? category,
    String? evidence,
  }) {
    final booking = _owned(id);
    final option = booking == null ? null : cancellationOption(booking);
    final detail = reason.trim();
    if (booking == null ||
        (option != CustomerCancellationOption.options &&
            option != CustomerCancellationOption.arrivalReview) ||
        (option == CustomerCancellationOption.arrivalReview &&
            (category == null || category.trim().isEmpty)) ||
        detail.isEmpty ||
        detail.characters.length > 500) {
      return false;
    }
    final lifecycle = booking.customerLifecycle!;
    final now = BookingClock.now();
    final previous = lifecycle.cancellationRequestedAt;
    final requestAt = previous == null || now.isAfter(previous)
        ? now
        : previous.add(const Duration(microseconds: 1));
    BookingRepository.updateBooking(
      booking.copyWith(
        customerLifecycle: lifecycle.withChanges({
          'cancellationRequestedAt': requestAt.toIso8601String(),
          'cancellationState': CustomerCancellationState.requested.name,
          'cancellationReason': category == null
              ? detail
              : '$category — $detail',
          'cancellationEvidence': evidence,
          'cancellationDecidedAt': null,
          'cancellationDecisionReason': null,
        }),
      ),
    );
    return true;
  }

  static bool decideDemoCancellation(
    String id, {
    required DateTime requestAt,
    required bool approved,
    String reason = '',
    num transport = 0,
    num fine = 0,
  }) {
    final booking = BookingRepository.getBookingById(id);
    final lifecycle = booking?.customerLifecycle;
    if (!BookingRepository.isDemoMode ||
        booking == null ||
        !booking.isSimulated ||
        lifecycle == null ||
        !booking.isCancellationPending ||
        lifecycle.cancellationRequestedAt != requestAt ||
        !transport.isFinite ||
        transport < 0 ||
        !fine.isFinite ||
        fine < 0 ||
        !(transport + fine).isFinite ||
        (!approved && reason.trim().isEmpty)) {
      return false;
    }
    final updated = booking.copyWith(
      customerLifecycle: lifecycle.withChanges({
        'cancellationState':
            (approved
                    ? CustomerCancellationState.approved
                    : CustomerCancellationState.rejected)
                .name,
        'cancellationDecidedAt': BookingClock.now().toIso8601String(),
        'cancellationDecisionReason': reason.trim(),
        'cancellationTransport': approved ? transport : 0,
        'cancellationFine': approved ? fine : 0,
      }),
    );
    if (approved) {
      _cancel(updated, lifecycle.cancellationReason!);
    } else {
      BookingRepository.updateBooking(updated);
    }
    return true;
  }

  static bool payDemoCancellation(String id) {
    final booking = _owned(id);
    final state = booking?.customerLifecycle;
    if (!BookingRepository.isDemoMode ||
        booking == null ||
        !booking.isSimulated ||
        booking.status != BookingStatus.cancelled ||
        state?.cancellationState != CustomerCancellationState.approved ||
        state!.cancellationTotal <= 0 ||
        state.cancellationPaidAt != null) {
      return false;
    }
    BookingRepository.updateBooking(
      booking.copyWith(
        customerLifecycle: state.withChanges({
          'cancellationPaidAt': BookingClock.now().toIso8601String(),
        }),
      ),
    );
    return true;
  }

  static bool receiveDemoEnRoute(String id, {required String providerId}) {
    final booking = BookingRepository.getBookingById(id);
    final lifecycle = booking?.customerLifecycle;
    if (!BookingRepository.isDemoMode ||
        booking == null ||
        !booking.isSimulated ||
        booking.status != BookingStatus.confirmed ||
        booking.providerId != providerId ||
        lifecycle == null ||
        booking.isCancellationPending ||
        lifecycle.arrivalConfirmedAt != null ||
        lifecycle.enRouteAt != null ||
        lifecycle.awaitingStart) {
      return false;
    }
    BookingRepository.updateBooking(
      booking.copyWith(
        serviceProgress: 'Provider On the Way',
        customerLifecycle: lifecycle.withChanges({
          'enRouteAt': BookingClock.now().toIso8601String(),
        }),
      ),
    );
    return true;
  }

  static bool flagDemoIssueForReview(String id, DateTime rejectedAt) {
    final booking = BookingRepository.getBookingById(id);
    final state = booking?.customerLifecycle;
    if (!BookingRepository.isDemoMode ||
        booking == null ||
        !booking.isSimulated ||
        !booking.isActive ||
        state == null ||
        state.cancellationPending ||
        state.awaitingCompletion ||
        state.completionConfirmedAt != null ||
        state.completionRejectedAt != rejectedAt ||
        state.issueReviewAt != null) {
      return false;
    }
    BookingRepository.updateBooking(
      booking.copyWith(
        serviceProgress: 'Service Issue Under Review',
        customerLifecycle: state.withChanges({
          'issueReviewAt': BookingClock.now().toIso8601String(),
        }),
      ),
    );
    return true;
  }

  /// Simulated provider cash receipt event. No customer payment action calls it.
  static bool confirmDemoCashReceipt(String id, {required String providerId}) {
    final booking = BookingRepository.getBookingById(id);
    if (booking == null ||
        !booking.isSimulated ||
        booking.customerLifecycle == null ||
        booking.providerId != providerId ||
        booking.selectedPaymentMethod != 'Cash Payment') {
      return false;
    }
    final paid = BookingRepository.confirmDemoPayment(
      id,
      method: 'Cash Payment',
    );
    if (paid == null) return false;
    DemoEarningsStore.recordCompletedService(paid);
    DemoEarningsStore.recordCustomerPayment(
      paid.id,
      method: paid.selectedPaymentMethod,
    );
    return true;
  }

  static bool respondToStart(
    String id,
    DateTime requestAt, {
    required bool arrived,
  }) {
    final booking = _owned(id);
    final lifecycle = booking?.customerLifecycle;
    if (booking == null ||
        !booking.isActive ||
        lifecycle == null ||
        !lifecycle.awaitingStart ||
        booking.isCancellationPending ||
        lifecycle.startRequestedAt != requestAt) {
      return false;
    }
    final startsWork = arrived && booking.isQuoteApproved;
    final now = BookingClock.now();
    final responseAt = now.isBefore(requestAt) ? requestAt : now;
    BookingRepository.updateBooking(
      booking.copyWith(
        status: startsWork ? BookingStatus.inProgress : BookingStatus.confirmed,
        arrivalConfirmationStatus: arrived
            ? ArrivalConfirmationStatus.confirmed
            : ArrivalConfirmationStatus.rejected,
        jobStartTimestamp: startsWork ? responseAt : null,
        clearArrivalRejectionMessage: arrived,
        arrivalRejectionMessage: arrived ? null : 'Provider Has Not Arrived',
        serviceProgress: startsWork
            ? 'Work in Progress'
            : arrived
            ? 'Awaiting Quotation Approval'
            : 'Awaiting Provider Arrival Confirmation',
        customerLifecycle: lifecycle.withChanges({
          (arrived ? 'arrivalConfirmedAt' : 'startRejectedAt'):
              responseAt.toIso8601String(),
        }),
      ),
    );
    BookingRepository.publishCustomerProviderEvent(
      booking,
      arrived
          ? CustomerProviderEventType.arrivalConfirmed
          : CustomerProviderEventType.startRejected,
      responseAt,
    );
    return true;
  }

  static bool rejectCompletion(
    String id,
    DateTime requestAt,
    String reason, {
    String? category,
    String? evidence,
  }) {
    final booking = _owned(id);
    final lifecycle = booking?.customerLifecycle;
    final detail = reason.trim();
    if (booking == null ||
        !booking.canConfirmCustomerCompletion ||
        lifecycle?.completionRequestedAt != requestAt ||
        category == null ||
        category.trim().isEmpty ||
        detail.isEmpty ||
        detail.characters.length > 500) {
      return false;
    }
    final now = BookingClock.now();
    final responseAt = now.isBefore(requestAt) ? requestAt : now;
    BookingRepository.updateBooking(
      booking.copyWith(
        isWorkFinished: false,
        serviceProgress: 'Completion Rejected',
        completionConfirmationStatus: CompletionConfirmationStatus.rejected,
        completionRejectionMessage: '$category: $detail',
        customerLifecycle: lifecycle!.withChanges({
          'completionRejectedAt': responseAt.toIso8601String(),
          'completionRejectionReason': '$category — $detail',
          'completionEvidence': evidence,
        }),
      ),
    );
    BookingRepository.publishCustomerProviderEvent(
      booking,
      CustomerProviderEventType.completionRejected,
      responseAt,
      reason: '$category — $detail',
    );
    return true;
  }
}
