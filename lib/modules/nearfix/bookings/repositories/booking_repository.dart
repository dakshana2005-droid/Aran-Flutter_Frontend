import 'dart:math' as math;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/storage/local_booking_storage.dart';
import '../models/booking_draft.dart';
import '../models/booking_model.dart';
import '../screens/new_requests_screen.dart';

/// Repository managing customer booking requests and demo submissions with
/// local demo persistence scoped to the customer.
class BookingRepository {
  BookingRepository._();

  static final List<BookingModel> _bookings = [];
  static bool _hasLoadedFromStorage = false;

  /// Notifier triggered when bookings are created, confirmed, updated, or reset.
  static final ValueNotifier<int> bookingsNotifier = ValueNotifier<int>(0);

  static void _notify() {
    try {
      final binding = WidgetsBinding.instance;
      if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks ||
          binding.schedulerPhase == SchedulerPhase.midFrameMicrotasks) {
        binding.addPostFrameCallback((_) {
          bookingsNotifier.value++;
        });
      } else {
        bookingsNotifier.value++;
      }
    } catch (_) {
      bookingsNotifier.value++;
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
        createdAt: yesterday,
        estimatedTotal: 15000,
        approvedQuoteAmount: 15000,
        isQuoteApproved: true,
        isWorkFinished: false,
        paymentStatus: 'Pending',
        hasSavedBill: false,
        isSimulated: true,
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

  /// Submits a booking request from the customer's draft.
  /// Generates a unique request ID and marks it as simulated (demo mode).
  static Future<BookingModel> createBookingRequest(
    BookingDraft draft, {
    required String providerName,
    required String providerAvatar,
    required String category,
    required num estimatedTotal,
  }) async {
    _ensureLoaded();

    // Simulate brief network delay for realistic user feedback
    await Future<void>.delayed(const Duration(milliseconds: 350));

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
      createdAt: DateTime.now(),
      estimatedTotal: estimatedTotal,
      isSimulated: true,
      otherServiceDescription: draft.otherServiceDescription,
      hasSavedBill: false,
    );

    _bookings.insert(0, booking);
    _saveToStorage();
    _notify();
    return booking;
  }

  /// Retrieves all submitted bookings.
  static List<BookingModel> getAllBookings() {
    _ensureLoaded();
    return List.unmodifiable(_bookings);
  }

  /// Finds a specific booking by its request ID.
  static BookingModel? getBookingById(String id) {
    _ensureLoaded();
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

  /// Updates an existing booking (e.g. payment method, payment status, completion).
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
      _bookings[idx] = b.copyWith(
        status: BookingStatus.cancelled,
        cancellationDateTime: DateTime.now(),
        cancelledBy: cancelledBy ?? 'Customer',
        cancellationReason: reason ?? 'Cancelled by customer request',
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
  static bool startJob(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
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
  /// Customer payment status remains separate and is not automatically marked paid.
  static bool completeJob(String id) {
    _ensureLoaded();
    final idx = _bookings.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final b = _bookings[idx];
      _bookings[idx] = b.copyWith(
        status: BookingStatus.completed,
        isWorkFinished: true,
      );
      _saveToStorage();
      _notify();
      return true;
    }
    return false;
  }

  /// Confirms a booking for an accepted DemoRequest and stores it in the shared state.
  static BookingModel confirmRequestBooking(DemoRequest request) {
    _ensureLoaded();
    final effectiveId = request.effectiveId;
    final existingIdx = _bookings.indexWhere((b) =>
        b.id.toLowerCase() == effectiveId.toLowerCase() ||
        b.id.toLowerCase() == request.id.toLowerCase());

    if (existingIdx != -1) {
      final existing = _bookings[existingIdx];
      final updated = existing.copyWith(
        status: BookingStatus.confirmed,
        isQuoteApproved: true,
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
      isQuoteApproved: true,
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
