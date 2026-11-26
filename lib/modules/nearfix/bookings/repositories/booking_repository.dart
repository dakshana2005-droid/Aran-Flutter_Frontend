import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/storage/local_booking_storage.dart';
import '../models/booking_draft.dart';
import '../models/booking_model.dart';
import '../screens/new_requests_screen.dart';
import '../utils/booking_schedule_utils.dart';
import '../../quotations/models/demo_quote.dart';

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

  /// Notifier triggered when bookings are created, confirmed, updated, or reset.
  static final ValueNotifier<int> bookingsNotifier = ValueNotifier<int>(0);

  static void _notify() {
    try {
      final binding = WidgetsBinding.instance;
      if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks ||
          binding.schedulerPhase == SchedulerPhase.midFrameMicrotasks) {
        binding.addPostFrameCallback((_) {
          bookingsNotifier.value++;
          repositoryRevision.value++;
        });
      } else {
        bookingsNotifier.value++;
        repositoryRevision.value++;
      }
    } catch (_) {
      bookingsNotifier.value++;
      repositoryRevision.value++;
    }
  }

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

  static List<BookingModel> get _initialDemoBookings {
    final slNow = getSriLankaNow();
    final today = DateTime(slNow.year, slNow.month, slNow.day, 10, 0);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    return [
      BookingModel(
        id: 'NF-88242',
        providerId: 'ravi_ac_01',
        providerName: 'Ravi AC Service',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Service'],
        category: 'AC Repair',
        location: 'Colombo, Sri Lanka',
        locationLabel: 'Home',
        scheduledDate: today,
        timeSlot: 'Today; 10:00 AM',
        status: BookingStatus.confirmed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: yesterday,
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        isQuoteApproved: true,
        isWorkFinished: false,
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        paymentStatus: 'Paid (Demo)',
        hasSavedBill: true,
        billReference: '#INV-88242',
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 45/2, Galle Road, Colombo 03, Sri Lanka',
        landmark: 'Opposite Liberty Plaza',
        latitude: 6.9085,
        longitude: 79.8524,
        customerName: 'Nimal Perera',
        customerPhone: '+94 77 123 4567',
        isContactAuthorized: true,
        isLocationAuthorized: true,
      ),
      BookingModel(
        id: 'NF-88243',
        providerId: 'priyantha_paint_01',
        providerName: 'Priyantha Painters',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['House Painting'],
        category: 'Painting',
        location: 'Negombo, Sri Lanka',
        locationLabel: 'Home',
        scheduledDate: tomorrow,
        timeSlot: 'Tomorrow; 09:00 AM',
        status: BookingStatus.confirmed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: yesterday,
        estimatedTotal: 15000,
        approvedQuoteAmount: 15000,
        isQuoteApproved: true,
        isWorkFinished: false,
        paymentStatus: 'Pending',
        hasSavedBill: false,
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 128, Sea Street, Negombo, Sri Lanka',
        landmark: 'Near St. Mary’s Church',
        latitude: 7.2088,
        longitude: 79.8358,
        customerName: 'Sunil Fernando',
        customerPhone: '+94 71 987 6543',
        isContactAuthorized: true,
        isLocationAuthorized: true,
      ),
      BookingModel(
        id: 'NF-88241',
        providerId: 'kandy_cool_01',
        providerName: 'Kandy Cool Tech',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['Refrigerator Repair'],
        category: 'Appliance Repair',
        location: 'Kandy, Sri Lanka',
        locationLabel: 'Home',
        scheduledDate: today,
        timeSlot: 'Today; 02:00 PM',
        status: BookingStatus.inProgress,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: yesterday,
        estimatedTotal: 5200,
        approvedQuoteAmount: 5200,
        isQuoteApproved: true,
        isWorkFinished: false,
        serviceProgress: 'Work in Progress',
        selectedPaymentMethod: 'Cash on Completion (Demo)',
        paymentStatus: 'Pending',
        hasSavedBill: true,
        billReference: '#INV-88241',
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 18, Peradeniya Road, Kandy, Sri Lanka',
        landmark: 'Next to Kandy City Centre',
        latitude: 7.2906,
        longitude: 80.6337,
        customerName: 'Kamal Silva',
        customerPhone: '+94 76 555 4321',
        isContactAuthorized: true,
        isLocationAuthorized: true,
      ),
      BookingModel(
        id: 'NF-61204',
        providerId: 'jaffna_craft_01',
        providerName: 'Jaffna Craft Woodworks',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['Furniture Assembly'],
        category: 'Carpentry',
        location: 'Jaffna, Sri Lanka',
        locationLabel: 'Home',
        scheduledDate: yesterday,
        timeSlot: 'Yesterday; 11:00 AM',
        status: BookingStatus.completed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: yesterday.subtract(const Duration(days: 1)),
        estimatedTotal: 3800,
        approvedQuoteAmount: 3800,
        isQuoteApproved: true,
        isWorkFinished: true,
        selectedPaymentMethod: 'Credit / Debit Card (Demo)',
        paymentStatus: 'Pending',
        hasSavedBill: true,
        billReference: '#INV-61204',
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 82, Hospital Road, Jaffna, Sri Lanka',
        landmark: 'Near Jaffna Teaching Hospital',
        latitude: 9.6615,
        longitude: 80.0255,
        customerName: 'K. Thangarajah',
        customerPhone: '+94 77 444 3322',
        isContactAuthorized: true,
        isLocationAuthorized: true,
      ),
      BookingModel(
        id: 'NF-50192',
        providerId: 'galle_green_01',
        providerName: 'Galle Green Gardens',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['Garden Maintenance'],
        category: 'Gardening',
        location: 'Galle, Sri Lanka',
        locationLabel: 'Home',
        scheduledDate: yesterday,
        timeSlot: 'Yesterday; 03:00 PM',
        status: BookingStatus.cancelled,
        requestStatus: BookingRequestStatus.cancelled,
        createdAt: yesterday.subtract(const Duration(days: 2)),
        cancellationDateTime: yesterday,
        cancelledBy: 'Customer',
        cancellationReason: 'Customer requested reschedule due to conflict',
        estimatedTotal: 3500,
        isQuoteApproved: false,
        isWorkFinished: false,
        paymentStatus: 'Pending',
        hasSavedBill: false,
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 54, Rampart Street, Galle Fort, Sri Lanka',
        landmark: 'Near Galle Lighthouse',
        latitude: 6.0270,
        longitude: 80.2170,
        customerName: 'Anura De Silva',
        customerPhone: '+94 72 333 2211',
        isContactAuthorized: false,
        isLocationAuthorized: false,
      ),
    ];
  }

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
    _notify();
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
    _notify();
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
    _notify();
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
    _notify();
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
    _notify();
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
  /// Validates that the quotation exists, is awaiting approval, and synchronizes
  /// both the BookingModel and DemoQuoteStore.
  /// Simulates approving a provider's quotation.
  /// Validates that an exact booking exists, a valid submitted quotation exists in DemoQuoteStore,
  /// provider identity matches, and synchronizes both the BookingModel and DemoQuoteStore.
  static bool simulateQuoteApproval(
    String id, {
    num? approvedAmount,
    String? providerId,
  }) {
    _ensureLoaded();
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return false;
    final normalizedId = trimmedId.startsWith('#')
        ? trimmedId.substring(1).trim().toLowerCase()
        : trimmedId.toLowerCase();
    if (normalizedId.isEmpty) return false;

    // Exact booking identifier match - no loose substring or prefix stripping
    // Reject ambiguous booking matches - must match exactly one booking
    final matches =
        _bookings.where((b) => b.id.toLowerCase() == normalizedId).toList();
    if (matches.length != 1) return false;

    final idx = _bookings.indexWhere((b) => b.id.toLowerCase() == normalizedId);
    if (idx == -1) return false;
    final b = _bookings[idx];

    // Ensure booking has an established, non-blank provider identity
    if (b.providerId.trim().isEmpty) {
      return false;
    }

    // Cannot approve quote for cancelled or completed booking
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed) {
      return false;
    }

    // Provider isolation check: if providerId is supplied, it cannot be blank and must match the booking
    if (providerId != null) {
      if (providerId.trim().isEmpty ||
          providerId.trim().toLowerCase() != b.providerId.trim().toLowerCase()) {
        return false;
      }
    }

    // A quotation-required booking must have an actual submitted quotation awaiting customer approval
    // Check if quotation draft exists for this exact booking in DemoQuoteStore
    final draft = DemoQuoteStore.getDraft(b.id);
    if (draft == null) {
      // Approval cannot occur without an actual submitted quotation
      return false;
    }

    // Quotation draft must be awaiting approval
    if (draft.quoteStatus != DemoQuoteStatus.awaitingApproval) {
      return false;
    }

    // Provider isolation check: linked quotation must establish a valid, non-blank provider identity matching the booking provider
    if (draft.providerId == null ||
        draft.providerId!.trim().isEmpty ||
        draft.providerId!.trim().toLowerCase() !=
            b.providerId.trim().toLowerCase()) {
      return false;
    }

    // Submitted quotation total must be finite and positive
    if (draft.total <= 0 || !draft.total.isFinite) {
      return false;
    }

    // An external amount parameter cannot override the submitted quotation total with an incorrect amount
    if (approvedAmount != null) {
      if (approvedAmount <= 0 ||
          !approvedAmount.isFinite ||
          (approvedAmount - draft.total).abs() > 0.01) {
        return false;
      }
    }

    final effectiveApprovedAmount = draft.total;

    // Update quotation draft only after all validation passed
    final success = DemoQuoteStore.approveQuote(draft.requestId);
    if (!success) return false;

    _bookings[idx] = b.copyWith(
      isQuoteApproved: true,
      approvedQuoteAmount: effectiveApprovedAmount,
    );
    _saveToStorage();
    _notify();
    return true;
  }

  /// Simulates customer rejecting a provider's quotation.
  /// Updates DemoQuoteStore and marks isQuoteApproved: false with null approvedQuoteAmount.
  static bool simulateQuoteRejection(
    String id, {
    String? rejectionReason,
    String? providerId,
  }) {
    _ensureLoaded();
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return false;
    final normalizedId = trimmedId.startsWith('#')
        ? trimmedId.substring(1).trim().toLowerCase()
        : trimmedId.toLowerCase();
    if (normalizedId.isEmpty) return false;

    // Exact booking identifier match - no loose substring or prefix stripping
    // Reject ambiguous booking matches - must match exactly one booking
    final matches =
        _bookings.where((b) => b.id.toLowerCase() == normalizedId).toList();
    if (matches.length != 1) return false;

    final idx = _bookings.indexWhere((b) => b.id.toLowerCase() == normalizedId);
    if (idx == -1) return false;
    final b = _bookings[idx];

    // Ensure booking has an established, non-blank provider identity
    if (b.providerId.trim().isEmpty) {
      return false;
    }

    // Cannot reject quotation for already cancelled or completed booking
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed) {
      return false;
    }

    // Provider isolation check: if providerId is supplied, it cannot be blank and must match the booking
    if (providerId != null) {
      if (providerId.trim().isEmpty ||
          providerId.trim().toLowerCase() != b.providerId.trim().toLowerCase()) {
        return false;
      }
    }

    final draft = DemoQuoteStore.getDraft(b.id);
    if (draft == null || draft.quoteStatus != DemoQuoteStatus.awaitingApproval) {
      return false;
    }

    // Provider isolation check: linked quotation must establish a valid, non-blank provider identity matching the booking provider
    if (draft.providerId == null ||
        draft.providerId!.trim().isEmpty ||
        draft.providerId!.trim().toLowerCase() !=
            b.providerId.trim().toLowerCase()) {
      return false;
    }

    // Transition quotation draft to rejected only after all validation passed
    final success = DemoQuoteStore.rejectQuote(draft.requestId);
    if (!success) return false;

    _bookings[idx] = b.copyWith(
      isQuoteApproved: false,
      clearApprovedQuoteAmount: true,
    );
    _saveToStorage();
    _notify();
    return true;
  }

  /// Simulates provider starting the job on site (moves to Active tab).
  static bool simulateWorkStarted(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed) {
      return false;
    }
    // Pending and rejected quotations cannot authorize work
    if (!b.isQuoteApproved) {
      return false;
    }
    _bookings[idx] = b.copyWith(
      status: BookingStatus.inProgress,
      serviceProgress: 'Work in Progress',
    );
    _saveToStorage();
    _notify();
    return true;
  }

  /// Simulates technician completing the service work on site.
  /// Validates that:
  /// - The booking exists and is not already cancelled or completed.
  /// - Only inProgress jobs (or confirmed jobs) can have work finished.
  /// - Quotation must be approved before work can be finished.
  static bool simulateWorkFinished(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed ||
        b.isWorkFinished) {
      return false;
    }
    if (!b.isQuoteApproved) {
      return false;
    }
    _bookings[idx] = b.copyWith(
      isWorkFinished: true,
    );
    _saveToStorage();
    _notify();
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
      _notify();
      return true;
    }
    return false;
  }

  /// Returns the current DateTime in Sri Lanka Standard Time (UTC+05:30).
  static DateTime getSriLankaNow([DateTime? referenceDate]) {
    final now = referenceDate ?? DateTime.now();
    final utc = now.isUtc ? now : now.toUtc();
    return utc.add(const Duration(hours: 5, minutes: 30));
  }

  /// Checks if a booking is scheduled for today in Sri Lanka time.
  static bool isScheduledToday(BookingModel booking, {DateTime? referenceDate}) {
    final timeLower = booking.timeSlot.toLowerCase();
    if (timeLower.contains('today')) {
      return true;
    }
    if (timeLower.contains('tomorrow')) {
      return false;
    }
    final slNow = getSriLankaNow(referenceDate);
    final scheduled = booking.scheduledDate;
    final slScheduled = scheduled.isUtc
        ? scheduled.add(const Duration(hours: 5, minutes: 30))
        : scheduled;
    return slScheduled.year == slNow.year &&
        slScheduled.month == slNow.month &&
        slScheduled.day == slNow.day;
  }

  /// Retrieves confirmed bookings scheduled for today (Sri Lanka time),
  /// excluding started (inProgress), completed, and cancelled bookings.
  /// Deduplicates by booking ID to prevent duplicate job cards.
  static List<BookingModel> getUpcomingTodayBookings({DateTime? referenceDate}) {
    _ensureLoaded();
    final eligible = _bookings.where((b) {
      // Must be confirmed; remove started, completed, or cancelled jobs
      if (b.status != BookingStatus.confirmed) {
        return false;
      }
      return isScheduledToday(b, referenceDate: referenceDate);
    }).toList();

    final seen = <String>{};
    final distinct = <BookingModel>[];
    for (final b in eligible) {
      final key = b.id.trim().toLowerCase();
      if (!seen.contains(key)) {
        seen.add(key);
        distinct.add(b);
      }
    }
    return distinct;
  }

  /// Active count of bookings for the provider dashboard
  /// (confirmed and inProgress only).
  /// Completed and cancelled jobs are excluded.
  static int get activeJobsCount {
    _ensureLoaded();
    return _bookings
        .where((b) =>
            b.status == BookingStatus.confirmed ||
            b.status == BookingStatus.inProgress)
        .length;
  }

  /// Starts an active job, transitioning its status to inProgress.
  /// Work cannot start unless the quotation is approved.
  static bool startJob(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      if (b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.completed) {
        return false;
      }
      if (!b.isQuoteApproved) {
        return false;
      }
      _bookings[idx] = b.copyWith(
        status: BookingStatus.inProgress,
        serviceProgress: 'Work in Progress',
      );
      _saveToStorage();
      _notify();
      return true;
    }
    return false;
  }

  /// Completes an active job, transitioning its status to completed.
  /// Validates that:
  /// - The booking exists and is not already completed or cancelled.
  /// - Work cannot be completed unless quotation is approved (for quotation-required jobs).
  /// - Only confirmed or inProgress jobs can transition to completed.
  /// Customer payment status remains strictly separate and is not automatically marked paid.
  static bool completeJob(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      // Prevent completing already completed or cancelled bookings
      if (b.status == BookingStatus.completed ||
          b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.pendingConfirmation) {
        return false;
      }
      // Quotation must be approved before job can be completed
      if (!b.isQuoteApproved) {
        return false;
      }
      _bookings[idx] = b.copyWith(
        status: BookingStatus.completed,
        isWorkFinished: true,
        serviceProgress: 'Completed',
      );
      _saveToStorage();
      _notify();
      return true;
    }
    return false;
  }

  /// Confirms a booking for an accepted DemoRequest and stores it in the shared state.
  /// Accepting a request creates a confirmed booking, but leaves quotation approval
  /// as separate (isQuoteApproved: false) until customer approval is simulated or received,
  /// unless the existing booking was already approved.
  static BookingModel confirmRequestBooking(DemoRequest request) {
    _ensureLoaded();
    final effectiveId = request.effectiveId;
    final existingIdx = _bookings.indexWhere((b) =>
        b.id.toLowerCase() == effectiveId.toLowerCase() ||
        b.id.toLowerCase() == request.id.toLowerCase());

    if (existingIdx != -1) {
      final existing = _bookings[existingIdx];
      // Preserve existing approval status if it was previously approved
      final updated = existing.copyWith(
        status: BookingStatus.confirmed,
        isQuoteApproved: existing.isQuoteApproved,
        clearApprovedQuoteAmount: !existing.isQuoteApproved,
      );
      _bookings[existingIdx] = updated;
      _saveToStorage();
      _notify();
      return updated;
    }

    final slNow = getSriLankaNow();
    final isTomorrow = request.time.toLowerCase().contains('tomorrow');
    final scheduledDate = isTomorrow
        ? DateTime(slNow.year, slNow.month, slNow.day).add(const Duration(days: 1))
        : DateTime(slNow.year, slNow.month, slNow.day);

    final newBooking = BookingModel(
      id: effectiveId,
      providerId: 'ravi_ac_01',
      providerName: 'NearFix Provider',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: [request.title],
      category: request.service,
      location: request.location.split(' - ').first.trim(),
      locationLabel: 'Home',
      scheduledDate: scheduledDate,
      timeSlot: request.time,
      status: BookingStatus.confirmed,
      createdAt: DateTime.now(),
      estimatedTotal: 3500,
      isQuoteApproved: false, // Request acceptance ALONE does not approve quotation!
      isWorkFinished: false,
      isSimulated: true,
      fullAddress: request.fullAddress ??
          (request.location.contains('-')
              ? 'No. 24, ${request.location.split('-').first.trim()}, Sri Lanka'
              : 'No. 24, ${request.location.trim()}'),
      landmark: request.landmark,
      latitude: request.latitude,
      longitude: request.longitude,
      customerName: request.customerName,
      customerPhone: request.customerPhone,
      isContactAuthorized: request.isContactAuthorized,
      isLocationAuthorized: request.isLocationAuthorized,
    );

    _bookings.insert(0, newBooking);
    _saveToStorage();
    _notify();
    return newBooking;
  }

  /// Forces reloading from local storage (used to simulate a Chrome refresh).
  static void forceReload() {
    _hasLoadedFromStorage = false;
    _ensureLoaded();
  }

  /// Resets demo state (useful for tests).
  static void resetDemoState() {
    _bookings.clear();
    _bookings.addAll(_initialDemoBookings);
    _hasLoadedFromStorage = true;
    _saveToStorage();
    _notify();
  }

  /// Clears in-memory and persisted bookings (for testing/reset).
  static void clear() {
    _bookings.clear();
    LocalBookingStorage.clear();
    _hasLoadedFromStorage = true;
    _notify();
  }
}
