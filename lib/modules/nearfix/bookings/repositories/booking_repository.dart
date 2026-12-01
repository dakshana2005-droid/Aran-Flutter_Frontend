import '../models/customer_booking_lifecycle.dart';
import '../../feedback/models/booking_review.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/storage/local_booking_storage.dart';
import '../models/booking_draft.dart';
import '../models/booking_model.dart';
import '../models/customer_chat.dart';
import '../screens/new_requests_screen.dart';
import '../utils/booking_schedule_utils.dart';
import '../../providers/models/transport_fee_model.dart';
import '../../providers/repositories/transport_fee_repository.dart';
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

enum CustomerProviderEventType {
  cancellationConfirmed,
  arrivalConfirmed,
  startRejected,
  quotationApproved,
  quotationRejected,
  completionConfirmed,
  completionRejected,
}

/// Local outgoing event for an integration to deliver to the assigned provider.
typedef CustomerProviderEvent = ({
  String id,
  String bookingId,
  String providerId,
  CustomerProviderEventType type,
  DateTime timestamp,
  String? reason,
});

/// Repository managing customer booking requests and demo submissions with
/// local demo persistence scoped to the customer.
class BookingRepository {
  BookingRepository._();

  static final List<BookingModel> _bookings = [];
  static bool _hasLoadedFromStorage = false;
  static bool _monitorExpiry = false;
  static Timer? _expiryTimer;
  static const _demoMode = bool.fromEnvironment(
    'NEARFIX_DEMO_MODE',
    defaultValue: true,
  );
  static bool get isDemoMode => _demoMode;

  /// Global notifier incremented whenever bookings change in the repository.
  static final ValueNotifier<int> repositoryRevision = ValueNotifier<int>(0);

  /// Broadcast stream for provider response simulation events.
  static final StreamController<BookingResponseEvent> _responseStreamController =
      StreamController<BookingResponseEvent>.broadcast();

  /// Stream of provider response events.
  static Stream<BookingResponseEvent> get responseStream =>
      _responseStreamController.stream;

  static final _customerProviderEvents =
      StreamController<CustomerProviderEvent>.broadcast();

  static Stream<CustomerProviderEvent> get customerProviderEvents =>
      _customerProviderEvents.stream;

  static void publishCustomerProviderEvent(
    BookingModel booking, CustomerProviderEventType type, DateTime timestamp, {
    String? reason,
  }) {
    _customerProviderEvents.add((
      id: '${booking.id}:${type.name}:${timestamp.toIso8601String()}',
      bookingId: booking.id,
      providerId: booking.providerId,
      type: type,
      timestamp: timestamp,
      reason: reason,
    ));
  }

  static void initializeCustomerWorkflowEvents() {
    DemoQuoteStore.canReviseCustomerQuote = (existing, draft) {
      final booking = getBookingById(draft.requestId);
      return booking?.customerLifecycle != null &&
          booking!.status == BookingStatus.confirmed &&
          !booking.customerLifecycle!.cancellationPending &&
          !booking.isQuoteApproved && booking.providerId == draft.providerId &&
          draft.savedAt.isAfter(existing.savedAt);
    };
    DemoQuoteStore.onSubmitted = (draft) {
      final booking = getBookingById(draft.requestId);
      final lifecycle = booking?.customerLifecycle;
      if (booking == null || lifecycle == null || !booking.isActive ||
          lifecycle.cancellationPending || booking.isQuoteApproved ||
          draft.providerId != booking.providerId ||
          draft.quoteStatus != DemoQuoteStatus.awaitingApproval) {
        return;
      }
      updateBooking(booking.copyWith(customerLifecycle: lifecycle.withChanges({
        'quotation': draft.toCustomerJson(),
      })));
    };
  }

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

  static final _workflowScenarioId = RegExp(
    '^${BookingModel.workflowDemoIdPrefix}'
    r'(PROGRESS|CASH|ONLINE)(-[0-9]+)?$',
  );
  static Future<void>? _workflowReset;

  /// Starts a fresh customer workflow demo session at app startup.
  static Future<void> resetWorkflowDemoFixtures() =>
      _workflowReset ??= _resetWorkflowDemoFixtures().whenComplete(() {
        _workflowReset = null;
      });

  static Future<void> _resetWorkflowDemoFixtures() async {
    if (!_demoMode) return;
    _ensureLoaded();

    final staleFixtures = _bookings.where(
      (booking) =>
          booking.isWorkflowDemo &&
          _workflowScenarioId.hasMatch(booking.id) &&
          (booking.isActive ||
              (booking.isPending && !booking.isCancelledDeclinedOrExpired)),
    ).toSet();
    final archive = {
      for (final booking in LocalBookingStorage.loadWorkflowPaymentArchive())
        booking.id: booking,
    };
    final paidFixtures = staleFixtures.where(
      (booking) => booking.demoPaymentConfirmedAt != null,
    );
    if (paidFixtures.isNotEmpty) {
      for (final booking in paidFixtures) {
        archive[booking.id] = booking;
      }
      // Save the original transactions before taking them out of Active.
      if (!await LocalBookingStorage.saveWorkflowPaymentArchive(
        archive.values.toList(),
      )) {
        return;
      }
    }

    final previousIds = [
      ..._bookings.map((booking) => booking.id),
      ...archive.keys,
    ];
    final now = BookingClock.now();
    final demos = <BookingModel>[];
    for (final scenario in ['PROGRESS', 'CASH', 'ONLINE']) {
      final workFinished = scenario != 'PROGRESS';
      final scenarioId = '${BookingModel.workflowDemoIdPrefix}$scenario';
      var generation = 1;
      for (final previousId in previousIds) {
        final id = previousId.toUpperCase();
        if (!id.startsWith('$scenarioId-')) continue;
        final previous = int.tryParse(id.substring(scenarioId.length + 1));
        if (previous != null && previous >= generation) generation = previous + 1;
      }
      demos.add(
        BookingModel(
          id: '$scenarioId-$generation',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi AC Service',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: const ['AC Service'],
          category: 'AC Repair',
          location: 'Colombo, Sri Lanka',
          locationLabel: 'Home',
          scheduledDate: now,
          timeSlot: '10:00 AM - 12:00 PM',
          status: BookingStatus.inProgress,
          requestStatus: BookingRequestStatus.accepted,
          createdAt: now,
          customerId: CustomerChatSession.id,
          estimatedTotal: 4800,
          approvedQuoteAmount: 4800,
          serviceCharge: 4800,
          isQuoteApproved: true,
          isWorkFinished: workFinished,
          serviceProgress: workFinished ? 'Work Finished' : 'Work in Progress',
          paymentStatus: 'Unpaid',
          providerResponseTimestamp: now,
          customerLifecycle: CustomerBookingLifecycle(
            arrivalConfirmedAt: now,
            quotationApprovedAt: now,
            completionRequestedAt: workFinished ? now : null,
          ),
          isSimulated: true,
          hasShownResponsePopup: true,
        ),
      );
    }

    _bookings.removeWhere(staleFixtures.contains);
    _bookings.insertAll(0, demos);
    await _saveToStorage();
    _notify();
  }

  static void _ensureLoaded() {
    if (!_hasLoadedFromStorage) {
      _hasLoadedFromStorage = true;
      final loaded = LocalBookingStorage.loadBookings();
      if (loaded.isNotEmpty) {
        _bookings.clear();
        _bookings.addAll(loaded);
        for (final booking in loaded) {
          final quotation = booking.customerLifecycle?.quotation;
          if (quotation != null) DemoQuoteStore.restoreCustomerQuote(quotation);
        }
      } else if (_demoMode) {
        // Initial demo seed bookings representing the 4 status categories
        _bookings.clear();
        _bookings.addAll(_initialDemoBookings());
        _saveToStorage();
      }
    }
  }

  static List<BookingModel> _initialDemoBookings({
    bool includeGeneratedHistory = true,
  }) {
    final slNow = getSriLankaNow();
    final today = DateTime(slNow.year, slNow.month, slNow.day, 10, 0);
    final yesterday = today.subtract(const Duration(days: 1));
    final List<BookingModel> seed = [
      // Demo bookings include pre-existing completed payment history.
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
        status: BookingStatus.completed,
        requestStatus: BookingRequestStatus.accepted,
        createdAt: yesterday,
        estimatedTotal: 4800,
        approvedQuoteAmount: 4800,
        isQuoteApproved: true,
        isWorkFinished: true,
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
        scheduledDate: today.add(const Duration(days: 1)),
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
        paymentStatus: 'Unpaid',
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
        estimatedTotal: 7200,
        approvedQuoteAmount: 7200,
        isQuoteApproved: true,
        isWorkFinished: true,
        selectedPaymentMethod: 'Cash on Completion (Demo)',
        paymentStatus: 'Paid (Demo)',
        hasSavedBill: true,
        billReference: '#INV-61204',
        isSimulated: true,
        hasShownResponsePopup: true,
        fullAddress: 'No. 55, Main Road, Jaffna, Sri Lanka',
        landmark: 'Near Jaffna Library',
        latitude: 9.6615,
        longitude: 80.0255,
        customerName: 'Madhavi Rajan',
        customerPhone: '+94 72 222 3333',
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
    if (!includeGeneratedHistory) return seed;

    // Generate 120 completed demo bookings for the demo provider (ravi_ac_01)
    const int completedCount = 120;
    const int cancelledCount = 5;
    final List<String> serviceCategories = ['Electrical', 'Plumbing', 'Vehicle Service', 'AC Repair', 'Painting', 'Appliance Repair', 'Cleaning Service', 'Pest Control', 'Locksmith'];
    const Map<String, String> categoryServiceName = {
      'Electrical': 'Electrical Repair',
      'Plumbing': 'Plumbing Repair',
      'Vehicle Service': 'Vehicle Service',
      'AC Repair': 'AC Service',
      'Painting': 'House Painting',
      'Appliance Repair': 'Appliance Repair',
      'Cleaning Service': 'Home Cleaning',
      'Pest Control': 'Pest Control',
      'Locksmith': 'Lock Repair',
    };
    final random = math.Random(0); // deterministic seed
    final List<BookingModel> generated = [];
    for (int i = 0; i < completedCount; i++) {
      final daysAgo = random.nextInt(365) + 1; // 1..365 days ago
      final scheduled = DateTime(slNow.year, slNow.month, slNow.day).subtract(Duration(days: daysAgo));
      final category = serviceCategories[i % serviceCategories.length];
      final serviceName = categoryServiceName[category] ?? category;
      generated.add(
        BookingModel(
          id: 'NF-HIST-COMP-${i.toString().padLeft(3, '0')}',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi AC Service',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: [serviceName],
          category: category,
          location: 'Colombo, Sri Lanka',
          locationLabel: 'Home',
          scheduledDate: scheduled,
          timeSlot: '${scheduled.day}/${scheduled.month}/${scheduled.year}',
          status: BookingStatus.completed,
          requestStatus: BookingRequestStatus.accepted,
          createdAt: scheduled.subtract(const Duration(days: 1)),
          estimatedTotal: 5000,
          approvedQuoteAmount: 5000,
          isQuoteApproved: true,
          isWorkFinished: true,
          selectedPaymentMethod: 'Credit / Debit Card (Demo)',
          paymentStatus: 'Paid (Demo)',
          hasSavedBill: true,
          billReference: '#INV-HIST-COMP-${i.toString().padLeft(3, '0')}',
          isSimulated: true,
          hasShownResponsePopup: true,
          fullAddress: 'No. 10, Main St, Colombo, Sri Lanka',
          landmark: 'Near City Hall',
          latitude: 6.9271,
          longitude: 79.8612,
          customerName: 'Demo Customer ${i + 1}',
          customerPhone: '+94 70 ${i % 1000}'.padLeft(10, '0'),
          isContactAuthorized: true,
          isLocationAuthorized: true,
        ),
      );
    }
    // Generate 5 cancelled demo bookings for the same provider
    for (int i = 0; i < cancelledCount; i++) {
      final daysAgo = random.nextInt(365) + 1;
      final scheduled = DateTime(slNow.year, slNow.month, slNow.day).subtract(Duration(days: daysAgo));
      final category = serviceCategories[i % serviceCategories.length];
      final serviceName = categoryServiceName[category] ?? category;
      generated.add(
        BookingModel(
          id: 'NF-HIST-CANC-${i.toString().padLeft(3, '0')}',
          providerId: 'ravi_ac_01',
          providerName: 'Ravi AC Service',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: [serviceName],
          category: category,
          location: 'Colombo, Sri Lanka',
          locationLabel: 'Home',
          scheduledDate: scheduled,
          timeSlot: '${scheduled.day}/${scheduled.month}/${scheduled.year}',
          status: BookingStatus.cancelled,
          requestStatus: BookingRequestStatus.declined,
          createdAt: scheduled.subtract(const Duration(days: 1)),
          estimatedTotal: 0,
          approvedQuoteAmount: 0,
          isQuoteApproved: false,
          isWorkFinished: false,
          selectedPaymentMethod: '',
          paymentStatus: 'Cancelled',
          hasSavedBill: false,
          billReference: '',
          isSimulated: true,
          hasShownResponsePopup: true,
          fullAddress: 'No. 10, Main St, Colombo, Sri Lanka',
          landmark: 'Near City Hall',
          latitude: 6.9271,
          longitude: 79.8612,
          customerName: 'Demo Customer Cancel ${i + 1}',
          customerPhone: '+94 70 ${i % 1000}'.padLeft(10, '0'),
          isContactAuthorized: true,
          isLocationAuthorized: true,
        ),
      );
    }
    // Combine seed and generated bookings
    return [...seed, ...generated];
  }

  /// Reconciles saved requests on startup and expires pending demo requests
  /// while the app is running, even when no countdown is visible.
  static void startExpiryMonitoring() {
    _monitorExpiry = true;
    checkAndExpireRequests();
    _scheduleNextExpiry();
  }

  static void _scheduleNextExpiry() {
    if (!_monitorExpiry) return;
    _expiryTimer?.cancel();
    _expiryTimer = null;

    DateTime? nextDeadline;
    for (final booking in _bookings) {
      if (!booking.isSimulated || !booking.isAwaitingAcceptance) continue;
      final deadline = booking.requestExpiryTimestamp!;
      if (nextDeadline == null || deadline.isBefore(nextDeadline)) {
        nextDeadline = deadline;
      }
    }
    if (nextDeadline == null) return;

    _expiryTimer = Timer(nextDeadline.difference(BookingClock.now()), () {
      if (checkAndExpireRequests().isEmpty) _scheduleNextExpiry();
    });
  }

  static Future<void> _saveToStorage() async {
    _scheduleNextExpiry();
    await LocalBookingStorage.saveBookings(_bookings);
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
      if (b.isSimulated && b.isAwaitingAcceptance) {
        if (b.requestExpiryTimestamp != null &&
            !now.isBefore(b.requestExpiryTimestamp!)) {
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
      _notify();
    }

    return newlyExpired;
  }

  /// Submits a booking request from the customer's draft.
  /// Validates scheduled time, sets the booking response deadline,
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
      customerId: CustomerChatSession.id,
      estimatedTotal: estimatedTotal,
      isQuoteApproved: false, // Quotation requires separate provider prep & approval
      isWorkFinished: false,
      isSimulated: true,
      otherServiceDescription: draft.otherServiceDescription,
      hasSavedBill: false,
      selectedPaymentMethod: null,
      paymentStatus: 'Unpaid',
      customerLifecycle: const CustomerBookingLifecycle(),
      hasShownResponsePopup: false,
    );

    _bookings.insert(0, booking);
    await _saveToStorage();
    _notify();
    return booking;
  }

  /// Retrieves all submitted bookings, automatically refreshing expiry states.
  static List<BookingModel> getAllBookings() {
    _ensureLoaded();
    checkAndExpireRequests();
    return List.unmodifiable(
      _bookings.where((booking) => _demoMode || !booking.isSimulated),
    );
  }

  /// Finds a specific booking by its request ID.
  static BookingModel? getBookingById(String id) {
    _ensureLoaded();
    checkAndExpireRequests();
    try {
      final clean = id.replaceAll('#', '').trim().toLowerCase();
      return _bookings.firstWhere((b) {
        if (!_demoMode && b.isSimulated) return false;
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
    _notify();
  }

  /// Filters bookings matching a specific My Bookings tab.
  static List<BookingModel> getBookingsForTab(dynamic tab) {
    final bookings = getAllBookings();
    final tabName = tab.toString().split('.').last.toLowerCase();
    switch (tabName) {
      case 'pending':
        return bookings.where((b) => b.isPending).toList();
      case 'active':
        return bookings.where((b) => b.isActive).toList();
      case 'completed':
        return bookings.where((b) => b.status == BookingStatus.completed).toList();
      case 'cancelled':
        return bookings.where((b) => b.status == BookingStatus.cancelled).toList();
      default:
        return bookings;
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

    if (!b.isSimulated || b.status == BookingStatus.cancelled) return false;
    if (b.isRequestAccepted) return true;
    if (!b.isAwaitingAcceptance) return false;

    final updated = b.copyWith(
      requestStatus: BookingRequestStatus.accepted,
      status: BookingStatus.confirmed,
      serviceProgress: b.customerLifecycle == null
          ? 'Provider Confirmed'
          : 'Provider Accepted – Awaiting Provider Arrival',
      providerResponseTimestamp: now,
      isQuoteApproved: false, // Provider acceptance ALONE does not approve quote!
      hasSavedBill: false,
      clearBillReference: true,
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

    if (!b.isSimulated || !b.isAwaitingAcceptance) return false;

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
    if (b.customerLifecycle != null &&
        (b.status != BookingStatus.confirmed || b.isQuoteApproved ||
            b.customerLifecycle!.cancellationPending)) {
      return false;
    }


    // Ensure booking has an established, non-blank provider identity
    if (b.providerId.trim().isEmpty) {
      return false;
    }

    // Cannot approve quote for cancelled or completed booking
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed ||
        b.isCustomerConfirmationPending) {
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

    if (b.customerLifecycle?.cancellationPending == true) return false;
    final startsWork = b.customerLifecycle?.arrivalConfirmedAt != null;

    // Update quotation draft only after all validation passed
    final success = DemoQuoteStore.approveQuote(draft.requestId);
    if (!success) return false;

    final billItems = <String, num>{};
    for (final item in draft.items) {
      final label = '${item.category}: ${item.description}';
      billItems.update(label, (amount) => amount + item.amount,
          ifAbsent: () => item.amount);
    }
    _bookings[idx] = b.copyWith(
      isQuoteApproved: true,
      approvedQuoteAmount: effectiveApprovedAmount,
      serviceCharge: draft.labour,
      transportFee: draft.travel,
      approvedBillItems: Map.unmodifiable(billItems),
      status: startsWork ? BookingStatus.inProgress : null,
      serviceProgress: startsWork ? 'Work in Progress' : null,
      customerLifecycle: b.customerLifecycle?.withChanges({
        'quotationApprovedAt': BookingClock.now().toIso8601String(),
        'quotation': DemoQuoteStore.getDraft(draft.requestId)?.toCustomerJson(),
      }),
    );
    _saveToStorage();
    _notify();
    if (b.customerLifecycle != null) {
      publishCustomerProviderEvent(b, CustomerProviderEventType.quotationApproved, BookingClock.now());
    }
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
    if (b.customerLifecycle != null &&
        (b.status != BookingStatus.confirmed || b.isQuoteApproved ||
            b.customerLifecycle!.cancellationPending)) {
      return false;
    }

    if (b.customerLifecycle?.cancellationPending == true) return false;

    // Ensure booking has an established, non-blank provider identity
    if (b.providerId.trim().isEmpty) {
      return false;
    }

    // Cannot reject quotation for already cancelled or completed booking
    if (b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.completed ||
        b.isCustomerConfirmationPending) {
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
      customerLifecycle: b.customerLifecycle?.withChanges({
        'quotation': DemoQuoteStore.getDraft(b.id)?.toCustomerJson(),
      }),
    );
    _saveToStorage();
    _notify();
    if (b.customerLifecycle != null) {
      publishCustomerProviderEvent(b, CustomerProviderEventType.quotationRejected, BookingClock.now());
    }
    return true;
  }

  /// Simulates provider starting the job on site (moves to Active tab).
  static bool simulateWorkStarted(String id) => startJob(id);

  /// True only for a current customer's approved, unfinished demo job.
  static bool canSimulateProviderFinishingWork(BookingModel booking) =>
      booking.isSimulated &&
      (booking.customerId == null || booking.customerId == CustomerChatSession.id) &&
      booking.isProviderAccepted &&
      booking.isQuoteApproved &&
      (booking.status == BookingStatus.confirmed ||
          (booking.status == BookingStatus.inProgress && !booking.isWorkFinished));

  /// Demo customer shortcut for testing the provider milestone without a backend.
  static bool simulateProviderFinishingWork(String id) {
    final booking = getBookingById(id);
    if (booking == null || !canSimulateProviderFinishingWork(booking)) {
      return false;
    }
    if (booking.status == BookingStatus.confirmed &&
        !startJob(booking.id, providerId: booking.providerId)) {
      return false;
    }
    return booking.isWorkFinished || simulateWorkFinished(booking.id);
  }

  /// Simulates technician completing the service work on site.
  /// Validates that:
  /// - The booking exists and is not already cancelled or completed.
  /// - Only in-progress jobs can have work finished.
  /// - Quotation must be approved before work can be finished.
  static bool simulateWorkFinished(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final b = _bookings[idx];
    if (b.status != BookingStatus.inProgress ||
        b.isWorkFinished) {
      return false;
    }
    if (!b.isQuoteApproved) {
      return false;
    }
    final lifecycle = b.customerLifecycle;
    if (lifecycle != null &&
        (lifecycle.cancellationPending || lifecycle.arrivalConfirmedAt == null)) {
      return false;
    }
    _bookings[idx] = b.copyWith(
      isWorkFinished: true,
      customerLifecycle: lifecycle?.withChanges({
        'issueReviewAt': null,
        'completionRequestedAt': _nextWorkflowEvent(
          lifecycle.completionRejectedAt,
        ).toIso8601String(),
      }),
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
      if (b.customerLifecycle != null) return false;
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
        paymentStatus: wasAccepted && !b.hasUnconfirmedPaidLabel
            ? b.paymentStatus
            : 'Not Paid',
        clearRefundStatus: !wasAccepted,
        clearSelectedPaymentMethod: !wasAccepted,
        isQuoteApproved: wasAccepted ? b.isQuoteApproved : false,
        clearApprovedQuoteAmount: !wasAccepted,
        hasSavedBill: wasAccepted && !b.hasUnconfirmedPaidLabel && b.hasSavedBill,
        clearBillReference: !wasAccepted || b.hasUnconfirmedPaidLabel,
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
  static List<BookingModel> getUpcomingTodayBookings({
    DateTime? referenceDate,
    String? providerId,
  }) {
    _ensureLoaded();
    final eligible = _bookings.where((b) {
      if (providerId != null &&
          providerId.isNotEmpty &&
          b.providerId != providerId) {
        return false;
      }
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

  /// Returns true if the given provider has any active booking (confirmed or inProgress).
  /// Used to enforce the one-active-booking restriction.
  static bool hasActiveBookingForProvider(String providerId) {
    _ensureLoaded();
    if (providerId.isEmpty) return false;
    return _bookings.any((b) =>
        b.providerId == providerId &&
        (b.status == BookingStatus.confirmed ||
            b.status == BookingStatus.inProgress));
  }

  /// Returns the count of active bookings for a specific provider (should be 0 or 1).
  static int activeBookingCountForProvider(String providerId) {
    _ensureLoaded();
    if (providerId.isEmpty) return 0;
    return _bookings
        .where((b) =>
            b.providerId == providerId &&
            (b.status == BookingStatus.confirmed ||
                b.status == BookingStatus.inProgress))
        .length;
  }

  /// Returns the first active booking for the given provider, if any.
  static BookingModel? getActiveBookingForProvider(String providerId) {
    _ensureLoaded();
    if (providerId.isEmpty) return null;
    try {
      return _bookings.firstWhere((b) =>
          b.providerId == providerId &&
          (b.status == BookingStatus.confirmed ||
              b.status == BookingStatus.inProgress));
    } catch (_) {
      return null;
    }
  }

  /// Starts an active job, transitioning its status to inProgress.
  /// Work cannot start unless the quotation is approved and (if provided)
  /// [providerId] matches the assigned provider.
  static bool startJob(String id, {String? providerId}) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      if (providerId != null &&
          providerId.isNotEmpty &&
          b.providerId != providerId) {
        return false;
      }
      if (b.status != BookingStatus.confirmed) {
        return false;
      }
      final lifecycle = b.customerLifecycle;
      if (lifecycle != null) {
        if (!b.isProviderAccepted || lifecycle.cancellationPending ||
            lifecycle.awaitingStart || lifecycle.arrivalConfirmedAt != null) {
          return false;
        }
        updateBooking(b.copyWith(
          serviceProgress: 'Awaiting Start Confirmation',
          customerLifecycle: lifecycle.withChanges({
            'startRequestedAt': _nextWorkflowEvent(
              lifecycle.startRejectedAt,
            ).toIso8601String(),
          }),
        ));
        return true;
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
  /// - If [providerId] is provided, it matches the assigned provider.
  /// - Work cannot be completed unless quotation is approved (for quotation-required jobs).
  /// - Only in-progress jobs can transition to completed.
  /// Customer payment status remains strictly separate and is not automatically marked paid.
  static bool completeJob(String id, {String? providerId}) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      if (providerId != null &&
          providerId.isNotEmpty &&
          b.providerId != providerId) {
        return false;
      }
      if (b.status != BookingStatus.inProgress) {
        return false;
      }
      // Quotation must be approved before job can be completed
      if (!b.isQuoteApproved) {
        return false;
      }
      if (b.customerLifecycle != null || (b.isSimulated && b.customerId != null)) {
        return simulateWorkFinished(id);
      }
      _bookings[idx] = b.copyWith(
        status: BookingStatus.completed,
        isWorkFinished: true,
        serviceProgress: 'Completed',
        completionDateTime: BookingClock.now(),
        // Old pre-completion paid labels cannot become valid on completion.
        paymentStatus: b.hasUnconfirmedPaidLabel ? 'Unpaid' : b.paymentStatus,
        clearBillReference: b.hasUnconfirmedPaidLabel,
        hasSavedBill: !b.hasUnconfirmedPaidLabel && b.hasSavedBill,
      );
      _saveToStorage();
      _notify();
      return true;
    }
    return false;
  }

  static DateTime _nextWorkflowEvent(DateTime? previous) {
    final now = BookingClock.now();
    return previous == null || now.isAfter(previous)
        ? now
        : previous.add(const Duration(microseconds: 1));
  }

  /// Records a successful explicit local demo payment against the latest booking.
  static BookingModel? confirmDemoPayment(
    String id, {
    required String method,
    bool allowBeforeCustomerConfirmation = false,
  }) {
    if (!_demoMode) return null;
    if (allowBeforeCustomerConfirmation &&
        method != 'Credit / Debit Card (Demo)' &&
        method != 'Mobile Wallet (Demo)') {
      return null;
    }
    final booking = getBookingById(id);
    if (booking == null ||
        !booking.isOnlinePaymentEligible ||
        (!booking.isFinalAmountConfirmed && !allowBeforeCustomerConfirmation) ||
        (booking.customerLifecycle != null &&
            (allowBeforeCustomerConfirmation
                ? !booking.usesOnlinePayment
                : booking.selectedPaymentMethod != 'Cash Payment'))) {
      return null;
    }

    final paid = booking.copyWith(
      status: booking.customerLifecycle == null ? null : BookingStatus.completed,
      completionDateTime: booking.customerLifecycle == null ? null : BookingClock.now(),
      serviceProgress: booking.customerLifecycle == null ? null : 'Completed',
      paymentStatus: 'Paid (Simulated)',
      demoPaymentConfirmedAt: BookingClock.now(),
      selectedPaymentMethod: method,
      hasSavedBill: true,
      billReference: booking.billReference ??
          '#INV-${booking.id.replaceAll(RegExp(r'^(REQ-|NF-)'), '')}',
    );
    updateBooking(paid);
    return paid;
  }

  static BookingModel? confirmCustomerCompletion(
    String id,
    String notes, {
    DateTime? expectedRequestAt,
  }) {
    final booking = getBookingById(id);
    if (booking == null ||
        (booking.customerId != null &&
            booking.customerId != CustomerChatSession.id) ||
        !booking.canConfirmCustomerCompletion ||
        notes.characters.length > 500) {
      return null;
    }
    final lifecycle = booking.customerLifecycle;
    if (lifecycle != null) {
      if (expectedRequestAt != null && lifecycle.completionRequestedAt != expectedRequestAt) {
        return null;
      }
      final confirmed = booking.copyWith(
        customerId: booking.customerId ?? CustomerChatSession.id,
        customerCompletionNotes: notes.trim(),
        serviceProgress: 'Customer Confirmed Completion',
        customerLifecycle: lifecycle.withChanges({
          'completionConfirmedAt': BookingClock.now().toIso8601String(),
        }),
      );
      updateBooking(confirmed);
      publishCustomerProviderEvent(
        confirmed, CustomerProviderEventType.completionConfirmed,
        confirmed.customerLifecycle!.completionConfirmedAt!,
      );
      return confirmed;
    }
    final completed = booking.copyWith(
      status: BookingStatus.completed,
      completionDateTime: BookingClock.now(),
      customerId: booking.customerId ?? CustomerChatSession.id,
      customerCompletionNotes: notes.trim(),
      serviceProgress: 'Completed',
      paymentStatus: booking.hasUnconfirmedPaidLabel
          ? 'Unpaid'
          : booking.paymentStatus,
      clearBillReference: booking.hasUnconfirmedPaidLabel,
      hasSavedBill: !booking.hasUnconfirmedPaidLabel && booking.hasSavedBill,
    );
    updateBooking(completed);
    return completed;
  }

  static bool canReview(BookingModel booking) =>
      booking.isSimulated &&
      booking.status == BookingStatus.completed &&
      booking.customerId == CustomerChatSession.id &&
      booking.providerId.trim().isNotEmpty &&
      booking.customerReview == null;

  static Future<bool> saveCustomerReview(String id, BookingReview review) async {
    final booking = getBookingById(id);
    if (booking == null ||
        !canReview(booking) ||
        review.rating < 1 ||
        review.rating > 5 ||
        review.comment.characters.length > 500 ||
        !BookingReview.qualities.toSet().containsAll(review.qualityTags)) {
      return false;
    }
    final index = _bookings.indexOf(booking);
    _bookings[index] = booking.copyWith(customerReview: review);
    if (!await LocalBookingStorage.saveBookings(_bookings)) {
      final current = _bookings.indexWhere((entry) => entry.id == booking.id);
      if (current != -1 && identical(_bookings[current].customerReview, review)) {
        _bookings[current] = _bookings[current].copyWith(clearCustomerReview: true);
        await LocalBookingStorage.saveBookings(_bookings);
      }
      return false;
    }
    _notify();
    return true;
  }

  /// Confirms a booking for an accepted DemoRequest and stores it in the shared state.
  /// Accepting a request creates a confirmed booking, but leaves quotation approval
  /// as separate (isQuoteApproved: false) until customer approval is simulated or received,
  /// unless the existing booking was already approved.
  static BookingModel confirmRequestBooking(
    DemoRequest request, {
    bool isDirectCharge = false,
  }) {
    _ensureLoaded();
    checkAndExpireRequests();
    final effectiveId = request.effectiveId;
    final existingIdx = _bookings.indexWhere((b) =>
        b.id.toLowerCase() == effectiveId.toLowerCase() ||
        b.id.toLowerCase() == request.id.toLowerCase());

    if (existingIdx != -1) {
      final existing = _bookings[existingIdx];
      if (existing.isCancelledDeclinedOrExpired) {
        throw StateError(existing.outcomeDescription);
      }
      // Guard: reject re-confirmation if provider already has a *different* active booking
      final otherActive = _bookings.any((b) =>
          b.id != existing.id &&
          b.providerId == existing.providerId &&
          (b.status == BookingStatus.confirmed ||
              b.status == BookingStatus.inProgress));
      if (otherActive) {
        throw StateError(
            'Provider ${existing.providerId} already has an active booking. '
            'Complete or cancel it before accepting another request.');
      }
      if (existing.isAwaitingAcceptance) {
        if (!simulateProviderAcceptance(existing.id)) {
          throw StateError(
            getBookingById(existing.id)?.outcomeDescription ??
                'This booking request is no longer available.',
          );
        }
        return _bookings[existingIdx];
      }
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

    final assignedProviderId = request.providerId ?? 'ravi_ac_01';

    // Guard: block new booking creation if provider already has an active booking
    if (hasActiveBookingForProvider(assignedProviderId)) {
      throw StateError(
          'Provider already has an active booking. '
          'Complete or cancel it before accepting another request.');
    }

    final slNow = getSriLankaNow();
    final isTomorrow = request.time.toLowerCase().contains('tomorrow');
    final scheduledDate = isTomorrow
        ? DateTime(slNow.year, slNow.month, slNow.day).add(const Duration(days: 1))
        : DateTime(slNow.year, slNow.month, slNow.day);

    // Snapshot agreed service charge and transport fee at acceptance time
    final num? agreedServiceCharge = request.serviceCharge;
    num? agreedTransportFee;
    final transportRepo = TransportFeeRepository.instance;
    if (transportRepo.hasConfiguredSettings(assignedProviderId)) {
      final settings = transportRepo.getSettings(assignedProviderId);
      if (settings.feeType == TransportFeeType.free) {
        agreedTransportFee = 0;
      } else if (settings.feeType == TransportFeeType.fixed) {
        agreedTransportFee = settings.calculateFee(request.distanceKm ?? 0);
      } else if (settings.feeType == TransportFeeType.distanceBased &&
          request.distanceKm != null) {
        agreedTransportFee = settings.calculateFee(request.distanceKm!);
      }
    }

    final num computedEstimatedTotal =
        (agreedServiceCharge ?? 0) + (agreedTransportFee ?? 0);

    final newBooking = BookingModel(
      id: effectiveId,
      providerId: assignedProviderId,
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
      estimatedTotal: computedEstimatedTotal,
      serviceCharge: agreedServiceCharge,
      transportFee: agreedTransportFee,
      isQuoteApproved: isDirectCharge, // Direct-charge request acceptance skips separate quote approval; quotation path leaves false.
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
    _scheduleNextExpiry();
  }

  /// Resets demo state (useful for tests).
  static void resetDemoState({bool includeGeneratedHistory = true}) {
    _bookings.clear();
    _bookings.addAll(
      _initialDemoBookings(includeGeneratedHistory: includeGeneratedHistory),
    );
    _hasLoadedFromStorage = true;
    _saveToStorage();
    _notify();
  }

  /// Clears in-memory and persisted bookings (for testing/reset).
  static void clear() {
    _bookings.clear();
    LocalBookingStorage.clear();
    _scheduleNextExpiry();
    _hasLoadedFromStorage = true;
    _notify();
  }
}
