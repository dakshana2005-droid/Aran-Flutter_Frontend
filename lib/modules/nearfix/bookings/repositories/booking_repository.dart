import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../../../core/storage/local_booking_storage.dart';
import '../models/booking_draft.dart';
import '../models/booking_model.dart';
import '../utils/booking_schedule_utils.dart';

/// Response types emitted when a provider response event occurs.
enum BookingResponseType {
  accepted,
  declined,
  expired,
}

/// Event payload carrying booking response notification.
class BookingResponseEvent {
  final BookingModel booking;
  final BookingResponseType type;

  const BookingResponseEvent(this.booking, this.type);
}

/// Repository managing customer booking requests and demo submissions with
/// local demo persistence scoped to the customer.
class BookingRepository {
  BookingRepository._();

  static final List<BookingModel> _bookings = [];
  static bool _hasLoadedFromStorage = false;

  /// Global notifier incremented whenever bookings change in the repository.
  static final ValueNotifier<int> repositoryRevision = ValueNotifier<int>(0);

  /// Broadcast stream for provider response simulation events.
  static final StreamController<BookingResponseEvent> _responseStreamController =
      StreamController<BookingResponseEvent>.broadcast();

  /// Stream of provider response events.
  static Stream<BookingResponseEvent> get responseStream =>
      _responseStreamController.stream;

  static void _ensureLoaded() {
    if (!_hasLoadedFromStorage) {
      _hasLoadedFromStorage = true;
      final loaded = LocalBookingStorage.loadBookings();
      if (loaded.isNotEmpty) {
        _bookings.clear();
        _bookings.addAll(loaded);
      } else {
        // Initial demo seed bookings representing the 4 status categories
        _bookings.clear();
        _bookings.addAll(_initialDemoBookings);
        _saveToStorage();
      }
    }
  }

  static List<BookingModel> get _initialDemoBookings => [
        BookingModel(
          id: 'NF-88242',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi AC Service',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['AC Repair & Service'],
          category: 'AC Repair',
          location: 'No. 42, Galle Road, Colombo 03',
          locationLabel: 'Home',
          scheduledDate: DateTime(2026, 11, 28),
          timeSlot: '10:00 AM – 12:00 PM',
          status: BookingStatus.confirmed,
          requestStatus: BookingRequestStatus.accepted,
          createdAt: DateTime(2026, 11, 21, 8, 30),
          estimatedTotal: 4800,
          approvedQuoteAmount: 4800,
          isQuoteApproved: true,
          isWorkFinished: false,
          selectedPaymentMethod: null,
          paymentStatus: 'Not Paid',
          hasSavedBill: false,
          billReference: null,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-88241',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi AC Service',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['AC Repair & Service'],
          category: 'AC Repair',
          location: 'No. 42, Galle Road, Colombo 03',
          locationLabel: 'Home',
          scheduledDate: DateTime(2026, 11, 24),
          timeSlot: '10:00 AM – 12:00 PM',
          status: BookingStatus.inProgress,
          requestStatus: BookingRequestStatus.accepted,
          createdAt: DateTime(2026, 11, 20, 9, 30),
          estimatedTotal: 4800,
          approvedQuoteAmount: 4800,
          isQuoteApproved: true,
          isWorkFinished: false,
          serviceProgress: 'Work in Progress',
          selectedPaymentMethod: null,
          paymentStatus: 'Not Paid',
          hasSavedBill: false,
          billReference: null,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-73910',
          providerId: 'lanka_power_01',
          providerName: 'Lanka Power Electricals',
          providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
          serviceNames: const ['Wiring Inspection & Repair'],
          category: 'Electrical',
          location: 'No. 18, Havelock Road, Colombo 05',
          locationLabel: 'Home',
          scheduledDate: DateTime.now().add(const Duration(days: 2)),
          timeSlot: '02:00 PM – 04:00 PM',
          status: BookingStatus.pendingConfirmation,
          requestStatus: BookingRequestStatus.pendingAcceptance,
          createdAt: DateTime.now().subtract(const Duration(hours: 4)),
          requestExpiryTimestamp: DateTime.now().add(const Duration(hours: 20)),
          estimatedTotal: 3200,
          isQuoteApproved: false,
          isWorkFinished: false,
          paymentStatus: 'Pending',
          hasSavedBill: false,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-61204',
          providerId: 'colombo_pipe_02',
          providerName: 'Colombo Pipe Experts',
          providerAvatar: 'assets/images/nearfix/colombo_pipe_02.jpg',
          serviceNames: const ['Pipe Leak Repair'],
          category: 'Plumbing',
          location: 'No. 5, Marine Drive, Colombo 04',
          locationLabel: 'Office',
          scheduledDate: DateTime(2026, 11, 18),
          timeSlot: '09:00 AM – 11:00 AM',
          status: BookingStatus.completed,
          requestStatus: BookingRequestStatus.accepted,
          createdAt: DateTime(2026, 11, 17, 10, 00),
          estimatedTotal: 5500,
          approvedQuoteAmount: 5500,
          isQuoteApproved: true,
          isWorkFinished: true,
          selectedPaymentMethod: 'Credit / Debit Card (Demo)',
          paymentStatus: 'Paid (Demo)',
          hasSavedBill: true,
          billReference: '#INV-61204',
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-50192',
          providerId: 'smart_ac_03',
          providerName: 'Smart AC Solutions',
          providerAvatar: 'assets/images/nearfix/smart_ac_03.jpg',
          serviceNames: const ['Filter Cleaning'],
          category: 'AC Repair',
          location: 'No. 12, Flower Road, Colombo 07',
          locationLabel: 'Home',
          scheduledDate: DateTime(2026, 11, 19),
          timeSlot: '01:00 PM – 03:00 PM',
          status: BookingStatus.cancelled,
          requestStatus: BookingRequestStatus.cancelled,
          createdAt: DateTime(2026, 11, 18, 11, 15),
          cancellationDateTime: DateTime(2026, 11, 18, 16, 45),
          cancelledBy: 'Customer',
          cancellationReason: 'Customer requested reschedule due to conflict',
          estimatedTotal: 2500,
          isQuoteApproved: false,
          isWorkFinished: false,
          paymentStatus: 'Not Paid',
          hasSavedBill: false,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-40821',
          providerId: 'lanka_power_01',
          providerName: 'Lanka Power Electricals',
          providerAvatar: 'assets/images/nearfix/lanka_power_01.jpg',
          serviceNames: const ['Lighting Setup'],
          category: 'Electrical',
          location: 'No. 24, Duplication Road, Colombo 04',
          locationLabel: 'Apartment',
          scheduledDate: DateTime(2026, 11, 19),
          timeSlot: '02:00 PM – 04:00 PM',
          status: BookingStatus.cancelled,
          requestStatus: BookingRequestStatus.declined,
          createdAt: DateTime(2026, 11, 17, 14, 30),
          cancellationDateTime: DateTime(2026, 11, 18, 10, 15),
          cancelledBy: 'Provider',
          cancellationReason: 'Specialist technician unavailable',
          refundStatus: null,
          estimatedTotal: 2670,
          approvedQuoteAmount: null,
          isQuoteApproved: false,
          isWorkFinished: false,
          selectedPaymentMethod: null,
          paymentStatus: 'Not Paid',
          hasSavedBill: false,
          billReference: null,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
        BookingModel(
          id: 'NF-30519',
          providerId: 'colombo_pipe_02',
          providerName: 'Colombo Pipe Experts',
          providerAvatar: 'assets/images/nearfix/colombo_pipe_02.jpg',
          serviceNames: const ['Drain Cleaning'],
          category: 'Plumbing',
          location: 'No. 8, Station Road, Colombo 04',
          locationLabel: 'Home',
          scheduledDate: DateTime(2026, 11, 15),
          timeSlot: '10:00 AM – 12:00 PM',
          status: BookingStatus.cancelled,
          requestStatus: BookingRequestStatus.expired,
          createdAt: DateTime(2026, 11, 14, 08, 00),
          requestExpiryTimestamp: DateTime(2026, 11, 15, 08, 00),
          cancellationDateTime: DateTime(2026, 11, 15, 08, 00),
          cancelledBy: 'System',
          cancellationReason:
              'The provider did not respond before the deadline.',
          estimatedTotal: 3000,
          isQuoteApproved: false,
          isWorkFinished: false,
          paymentStatus: 'Not Paid',
          hasSavedBill: false,
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
      ];

  static void _saveToStorage() {
    LocalBookingStorage.saveBookings(_bookings);
  }

  /// Checks all pending bookings against their expiry deadline and transitions
  /// expired ones to BookingRequestStatus.expired.
  static List<BookingModel> checkAndExpireRequests({DateTime? atTime}) {
    _ensureLoaded();
    final now = atTime ?? BookingClock.now();
    final List<BookingModel> newlyExpired = [];
    bool changed = false;

    for (int i = 0; i < _bookings.length; i++) {
      final b = _bookings[i];
      if (b.requestStatus == BookingRequestStatus.pendingAcceptance &&
          b.status != BookingStatus.cancelled) {
        if (b.requestExpiryTimestamp != null &&
            now.isAfter(b.requestExpiryTimestamp!)) {
          final updated = b.copyWith(
            requestStatus: BookingRequestStatus.expired,
            status: BookingStatus.cancelled,
            cancellationDateTime: b.requestExpiryTimestamp,
            cancelledBy: 'System',
            cancellationReason:
                'The provider did not respond before the booking request deadline.',
            hasShownResponsePopup: false,
            paymentStatus: 'Not Paid',
            clearRefundStatus: true,
            clearSelectedPaymentMethod: true,
            isQuoteApproved: false,
            clearApprovedQuoteAmount: true,
            hasSavedBill: false,
            clearBillReference: true,
          );
          _bookings[i] = updated;
          newlyExpired.add(updated);
          changed = true;
          _responseStreamController.add(
            BookingResponseEvent(updated, BookingResponseType.expired),
          );
        }
      }
    }

    if (changed) {
      _saveToStorage();
      repositoryRevision.value++;
    }

    return newlyExpired;
  }

  /// Submits a booking request from the customer's draft.
  /// Validates scheduled time, calculates 24-hour response deadline,
  /// generates unique request ID, and sets status to pendingAcceptance.
  static Future<BookingModel> createBookingRequest(
    BookingDraft draft, {
    required String providerName,
    required String providerAvatar,
    required String category,
    required num estimatedTotal,
  }) async {
    _ensureLoaded();

    final now = BookingClock.now();

    // 1. Validate selected scheduled time is strictly in future
    final isFuture = BookingScheduleUtils.isScheduledInFuture(
      draft.scheduledDate,
      draft.timeSlot,
      now,
    );
    if (!isFuture) {
      throw ArgumentError(
        'Scheduled date and time must be in the future.',
      );
    }

    final randomNum = math.Random().nextInt(90000) + 10000;
    final requestId = 'NF-$randomNum';

    // 2. Calculate expiry deadline using whichever occurs first:
    // - Request creation time + 24 hours
    // - Scheduled service start time
    final expiryDeadline = BookingScheduleUtils.calculateExpiryDeadline(
      now,
      draft.scheduledDate,
      draft.timeSlot,
    );

    final booking = BookingModel(
      id: requestId,
      providerId: draft.providerId,
      providerName: providerName,
      providerAvatar: providerAvatar,
      serviceNames: draft.serviceNames.isNotEmpty
          ? List<String>.from(draft.serviceNames)
          : (draft.otherServiceDescription != null &&
                  draft.otherServiceDescription!.trim().isNotEmpty
              ? ['Other: ${draft.otherServiceDescription!}']
              : ['Custom Service']),
      category: category,
      location: draft.location,
      locationLabel: draft.locationLabel,
      scheduledDate: draft.scheduledDate,
      timeSlot: draft.timeSlot,
      status: BookingStatus.pendingConfirmation,
      requestStatus: BookingRequestStatus.pendingAcceptance,
      createdAt: now,
      requestExpiryTimestamp: expiryDeadline,
      estimatedTotal: estimatedTotal,
      isQuoteApproved: false, // Quotation requires separate provider prep & approval
      isWorkFinished: false,
      isSimulated: true,
      otherServiceDescription: draft.otherServiceDescription,
      hasSavedBill: false,
      selectedPaymentMethod: null,
      paymentStatus: 'Pending',
      hasShownResponsePopup: false,
    );

    _bookings.insert(0, booking);
    _saveToStorage();
    repositoryRevision.value++;
    return booking;
  }

  /// Retrieves all submitted bookings, automatically refreshing expiry states.
  static List<BookingModel> getAllBookings() {
    _ensureLoaded();
    checkAndExpireRequests();
    return List.unmodifiable(_bookings);
  }

  /// Finds a specific booking by its request ID.
  static BookingModel? getBookingById(String id) {
    _ensureLoaded();
    checkAndExpireRequests();
    try {
      final clean = id.replaceAll('#', '').trim().toLowerCase();
      return _bookings.firstWhere((b) {
        final bId = b.id.replaceAll('#', '').trim().toLowerCase();
        return bId == clean ||
            bId.replaceAll('req-', '') == clean.replaceAll('req-', '');
      });
    } catch (_) {
      return null;
    }
  }

  /// Adds or prepends a booking to repository storage.
  static void addBooking(BookingModel booking) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == booking.id);
    if (idx != -1) {
      _bookings[idx] = booking;
    } else {
      _bookings.insert(0, booking);
    }
    _saveToStorage();
    repositoryRevision.value++;
  }

  /// Filters bookings matching a specific My Bookings tab.
  static List<BookingModel> getBookingsForTab(dynamic tab) {
    _ensureLoaded();
    checkAndExpireRequests();
    final tabName = tab.toString().split('.').last.toLowerCase();
    switch (tabName) {
      case 'pending':
        return _bookings.where((b) {
          if (b.status == BookingStatus.completed ||
              b.status == BookingStatus.cancelled ||
              b.status == BookingStatus.inProgress) {
            return false;
          }
          if (b.status == BookingStatus.pendingConfirmation) return true;
          if (b.isScheduled) return true;
          return false;
        }).toList();
      case 'active':
        return _bookings.where((b) {
          if (b.status == BookingStatus.completed ||
              b.status == BookingStatus.cancelled) {
            return false;
          }
          if (b.status == BookingStatus.pendingConfirmation || b.isScheduled) {
            return false;
          }
          return b.status == BookingStatus.inProgress;
        }).toList();
      case 'completed':
        return _bookings.where((b) => b.status == BookingStatus.completed).toList();
      case 'cancelled':
        return _bookings.where((b) => b.status == BookingStatus.cancelled).toList();
      default:
        return List.unmodifiable(_bookings);
    }
  }

  /// Updates an existing booking.
  static void updateBooking(BookingModel updated) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      _bookings[idx] = updated;
    } else {
      _bookings.insert(0, updated);
    }
    _saveToStorage();
    repositoryRevision.value++;
  }

  /// Simulates provider accepting a pending booking request.
  /// Prevents invalid transitions from expired, cancelled, or declined states.
  static bool simulateProviderAcceptance(
    String id, {
    DateTime? responseTime,
  }) {
    _ensureLoaded();
    final now = responseTime ?? BookingClock.now();
    checkAndExpireRequests(atTime: now);

    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];

    // Invalid transition checks
    if (b.status == BookingStatus.cancelled ||
        b.requestStatus == BookingRequestStatus.expired ||
        b.requestStatus == BookingRequestStatus.declined ||
        b.requestStatus == BookingRequestStatus.cancelled) {
      return false;
    }

    if (b.requestStatus == BookingRequestStatus.accepted) {
      return true; // Already accepted
    }

    // Do not allow acceptance at or after expiry deadline
    if (b.requestExpiryTimestamp != null &&
        now.isAfter(b.requestExpiryTimestamp!)) {
      checkAndExpireRequests(atTime: now);
      return false;
    }

    final updated = b.copyWith(
      requestStatus: BookingRequestStatus.accepted,
      status: BookingStatus.confirmed,
      serviceProgress: 'Provider Confirmed',
      providerResponseTimestamp: now,
      isQuoteApproved: false, // Provider acceptance ALONE does not approve quote!
      hasSavedBill: false,
      selectedPaymentMethod: null,
      hasShownResponsePopup: false,
    );
    _bookings[idx] = updated;
    _saveToStorage();
    repositoryRevision.value++;
    _responseStreamController.add(
      BookingResponseEvent(updated, BookingResponseType.accepted),
    );
    return true;
  }

  /// Simulates provider declining a pending booking request.
  static bool simulateProviderDecline(
    String id, {
    String? reason,
    DateTime? responseTime,
  }) {
    _ensureLoaded();
    final now = responseTime ?? BookingClock.now();
    checkAndExpireRequests(atTime: now);

    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];

    if (b.status == BookingStatus.completed ||
        b.requestStatus == BookingRequestStatus.accepted ||
        b.requestStatus == BookingRequestStatus.expired) {
      return false;
    }

    final updated = b.copyWith(
      requestStatus: BookingRequestStatus.declined,
      status: BookingStatus.cancelled,
      cancellationDateTime: now,
      cancelledBy: 'Provider',
      cancellationReason:
          reason ?? 'The provider is unable to accept your booking request.',
      providerResponseTimestamp: now,
      hasShownResponsePopup: false,
      paymentStatus: 'Not Paid',
      clearRefundStatus: true,
      clearSelectedPaymentMethod: true,
      isQuoteApproved: false,
      clearApprovedQuoteAmount: true,
      hasSavedBill: false,
      clearBillReference: true,
    );
    _bookings[idx] = updated;
    _saveToStorage();
    repositoryRevision.value++;
    _responseStreamController.add(
      BookingResponseEvent(updated, BookingResponseType.declined),
    );
    return true;
  }

  /// Simulates response deadline expiry for a booking.
  static bool simulateRequestExpiry(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    if (b.requestStatus != BookingRequestStatus.pendingAcceptance) {
      return false;
    }

    final expiryTime = BookingClock.now();
    final updated = b.copyWith(
      requestStatus: BookingRequestStatus.expired,
      status: BookingStatus.cancelled,
      requestExpiryTimestamp: expiryTime,
      cancellationDateTime: expiryTime,
      cancelledBy: 'System',
      cancellationReason:
          'The provider did not respond before the booking request deadline.',
      hasShownResponsePopup: false,
      paymentStatus: 'Not Paid',
      clearRefundStatus: true,
      clearSelectedPaymentMethod: true,
      isQuoteApproved: false,
      clearApprovedQuoteAmount: true,
      hasSavedBill: false,
      clearBillReference: true,
    );
    _bookings[idx] = updated;
    _saveToStorage();
    repositoryRevision.value++;
    _responseStreamController.add(
      BookingResponseEvent(updated, BookingResponseType.expired),
    );
    return true;
  }

  /// Marks that a response popup has been displayed for this booking,
  /// preventing duplicate dialog appearances across navigation or rebuilds.
  static void markResponsePopupShown(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      _bookings[idx] = _bookings[idx].copyWith(hasShownResponsePopup: true);
      _saveToStorage();
    }
  }

  /// Simulates approving a provider's quotation.
  static bool simulateQuoteApproval(String id, {num? approvedAmount}) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    _bookings[idx] = b.copyWith(
      isQuoteApproved: true,
      approvedQuoteAmount: approvedAmount ?? b.estimatedTotal,
    );
    _saveToStorage();
    repositoryRevision.value++;
    return true;
  }

  /// Simulates provider starting the job on site (moves to Active tab).
  static bool simulateWorkStarted(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    _bookings[idx] = b.copyWith(
      status: BookingStatus.inProgress,
      serviceProgress: 'Work in Progress',
    );
    _saveToStorage();
    repositoryRevision.value++;
    return true;
  }

  /// Simulates technician completing the service work on site.
  static bool simulateWorkFinished(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    _bookings[idx] = b.copyWith(
      isWorkFinished: true,
    );
    _saveToStorage();
    repositoryRevision.value++;
    return true;
  }

  /// Cancels an eligible booking (e.g. Pending confirmation or Active).
  /// Completed and already cancelled bookings cannot be cancelled.
  static bool cancelBooking(
    String id, {
    String? reason,
    String? cancelledBy,
  }) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      if (b.status == BookingStatus.completed ||
          b.status == BookingStatus.cancelled) {
        return false;
      }
      final wasAccepted = b.requestStatus == BookingRequestStatus.accepted;
      _bookings[idx] = b.copyWith(
        status: BookingStatus.cancelled,
        requestStatus: wasAccepted
            ? BookingRequestStatus.accepted
            : BookingRequestStatus.cancelled,
        cancellationDateTime: BookingClock.now(),
        cancelledBy: cancelledBy ?? 'Customer',
        cancellationReason: reason ?? 'Cancelled by customer request',
        hasShownResponsePopup: true, // No response popup for cancelled requests
        paymentStatus: wasAccepted ? b.paymentStatus : 'Not Paid',
        clearRefundStatus: !wasAccepted,
        clearSelectedPaymentMethod: !wasAccepted,
        isQuoteApproved: wasAccepted ? b.isQuoteApproved : false,
        clearApprovedQuoteAmount: !wasAccepted,
        hasSavedBill: wasAccepted ? b.hasSavedBill : false,
        clearBillReference: !wasAccepted,
      );
      _saveToStorage();
      repositoryRevision.value++;
      return true;
    }
    return false;
  }

  /// Forces reloading from local storage (used to simulate a Chrome refresh).
  static void forceReload() {
    _hasLoadedFromStorage = false;
    _ensureLoaded();
  }

  /// Clears in-memory and persisted bookings (for testing/reset).
  static void clear() {
    _bookings.clear();
    LocalBookingStorage.clear();
    _hasLoadedFromStorage = true;
    repositoryRevision.value++;
  }
}
