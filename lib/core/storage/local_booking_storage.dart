import 'dart:convert';
import 'web_storage_stub.dart'
    if (dart.library.html) 'web_storage_web.dart';
import '../../modules/nearfix/bookings/models/booking_model.dart';

/// Scoped local persistence service for NearFix customer demo bookings.
/// Allows demo bookings and bills to survive page reloads on Chrome without
/// storing sensitive card/wallet payment credentials.
class LocalBookingStorage {
  static const String _storageKey = 'nearfix_customer_demo_bookings_v5';

  /// Saves the current list of demo bookings into local storage.
  static void saveBookings(List<BookingModel> bookings) {
    try {
      final jsonList = bookings.map((b) => b.toJson()).toList();
      final encoded = jsonEncode(jsonList);
      LocalBookingStoragePlatform.saveString(_storageKey, encoded);
    } catch (_) {}
  }

  /// Loads previously saved demo bookings from local storage.
  static List<BookingModel> loadBookings() {
    try {
      final raw = LocalBookingStoragePlatform.readString(_storageKey);
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = decoded
            .whereType<Map<String, dynamic>>()
            .map((item) => BookingModel.fromJson(item))
            .toList();
        // Sanitize demo bookings
        return list.map((b) {
          // Sanitize active demo booking if work is not finished and payment was not genuinely made
          if (b.id == 'NF-88241' && !b.isWorkFinished && !b.hasActualPayment) {
            b = b.copyWith(
              paymentStatus: 'Not Paid',
              clearSelectedPaymentMethod: true,
              hasSavedBill: false,
              clearBillReference: true,
            );
          }
          // Sanitize pre-acceptance cancelled/declined/expired demo bookings (e.g. NF-40821)
          if (b.isCancelledBeforeAcceptance || b.id == 'NF-40821') {
            if (b.isSimulated || b.id == 'NF-40821') {
              b = b.copyWith(
                paymentStatus: 'Not Paid',
                clearRefundStatus: true,
                clearSelectedPaymentMethod: true,
                hasSavedBill: false,
                clearBillReference: true,
                isQuoteApproved: false,
                clearApprovedQuoteAmount: true,
              );
            }
          }
          return b;
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Clears stored demo bookings.
  static void clear() {
    try {
      LocalBookingStoragePlatform.removeString(_storageKey);
    } catch (_) {}
  }
}
