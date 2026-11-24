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
          createdAt: DateTime(2026, 11, 21, 8, 30),
          estimatedTotal: 4800,
          approvedQuoteAmount: 4800,
          isQuoteApproved: true,
          isWorkFinished: false,
          selectedPaymentMethod: 'Credit / Debit Card (Demo)',
          paymentStatus: 'Paid (Demo)',
          hasSavedBill: true,
          billReference: '#INV-88242',
          isSimulated: true,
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
          createdAt: DateTime(2026, 11, 20, 9, 30),
          estimatedTotal: 4800,
          approvedQuoteAmount: 4800,
          isQuoteApproved: true,
          isWorkFinished: false,
          serviceProgress: 'Work in Progress',
          selectedPaymentMethod: 'Credit / Debit Card (Demo)',
          paymentStatus: 'Paid (Demo)',
          hasSavedBill: true,
          billReference: '#INV-88241',
          isSimulated: true,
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
          scheduledDate: DateTime(2026, 11, 25),
          timeSlot: '02:00 PM – 04:00 PM',
          status: BookingStatus.pendingConfirmation,
          createdAt: DateTime(2026, 11, 20, 14, 00),
          estimatedTotal: 3200,
          isQuoteApproved: false,
          isWorkFinished: false,
          paymentStatus: 'Pending',
          hasSavedBill: false,
          isSimulated: true,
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
          createdAt: DateTime(2026, 11, 18, 11, 15),
          cancellationDateTime: DateTime(2026, 11, 18, 16, 45),
          cancelledBy: 'Customer',
          cancellationReason: 'Customer requested reschedule due to conflict',
          estimatedTotal: 2500,
          isQuoteApproved: false,
          isWorkFinished: false,
          paymentStatus: 'Pending',
          hasSavedBill: false,
          isSimulated: true,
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
          createdAt: DateTime(2026, 11, 17, 14, 30),
          cancellationDateTime: DateTime(2026, 11, 18, 10, 15),
          cancelledBy: 'Provider',
          cancellationReason: 'Specialist technician unavailable',
          estimatedTotal: 2670,
          approvedQuoteAmount: 2670,
          isQuoteApproved: true,
          isWorkFinished: false,
          selectedPaymentMethod: 'Credit / Debit Card (Demo)',
          paymentStatus: 'Paid (Demo)',
          hasSavedBill: true,
          billReference: '#INV-40821',
          isSimulated: true,
        ),
      ];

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
  /// (confirmed, inProgress, and pendingConfirmation).
  static int get activeJobsCount {
    _ensureLoaded();
    return _bookings
        .where((b) =>
            b.status == BookingStatus.confirmed ||
            b.status == BookingStatus.inProgress ||
            b.status == BookingStatus.pendingConfirmation)
        .length;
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
