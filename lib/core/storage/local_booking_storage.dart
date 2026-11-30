import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'web_storage_stub.dart' if (dart.library.html) 'web_storage_web.dart';
import '../../modules/nearfix/bookings/models/booking_model.dart';
import '../../modules/nearfix/bookings/models/customer_chat.dart';

/// Scoped local persistence service for NearFix customer demo bookings.
/// Allows demo bookings and bills to survive reloads and restarts without
/// storing sensitive card/wallet payment credentials.
class LocalBookingStorage {
  static const String _storageKey = 'nearfix_customer_demo_bookings_v5';
  static SharedPreferences? _nativePreferences;

  static Future<void> initialize() async {
    if (!kIsWeb) {
      try {
        _nativePreferences = await SharedPreferences.getInstance();
      } catch (_) {
        // Fall back to session storage when the platform plugin is unavailable.
      }
    }
    final savedId =
        _nativePreferences?.getString(_sessionKey) ??
        LocalBookingStoragePlatform.readString(_sessionKey);
    if (savedId != null && savedId.isNotEmpty) {
      CustomerChatSession.restore(savedId);
    }
    await saveCustomerSession();
  }

  static const _sessionKey = 'nearfix_customer_demo_session';

  static Future<void> saveCustomerSession() async {
    try {
      final preferences = _nativePreferences;
      if (preferences != null) {
        await preferences.setString(_sessionKey, CustomerChatSession.id);
      } else {
        LocalBookingStoragePlatform.saveString(
          _sessionKey,
          CustomerChatSession.id,
        );
      }
    } catch (_) {}
  }

  /// Saves the current list of demo bookings into local storage.
  static Future<bool> saveBookings(List<BookingModel> bookings) async {
    try {
      final encoded = jsonEncode(
        bookings.map((booking) => booking.toJson()).toList(),
      );
      final preferences = _nativePreferences;
      if (preferences != null) {
        return await preferences.setString(_storageKey, encoded);
      }
      LocalBookingStoragePlatform.saveString(_storageKey, encoded);
      return LocalBookingStoragePlatform.readString(_storageKey) == encoded;
    } catch (_) {
      return false;
    }
  }

  /// Loads previously saved demo bookings from local storage.
  static List<BookingModel> loadBookings() {
    try {
      final raw =
          _nativePreferences?.getString(_storageKey) ??
          LocalBookingStoragePlatform.readString(_storageKey);
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = decoded
            .whereType<Map<String, dynamic>>()
            .map((item) => BookingModel.fromJson(item))
            .toList();
        // Sanitize demo bookings
        return list.map((b) {
          // Repair legacy demo requests that acquired a paid label or invoice
          // before the service was completed.
          if (b.isSimulated &&
              (b.status == BookingStatus.confirmed ||
                  b.status == BookingStatus.inProgress) &&
              ((b.id == 'NF-88241' && !b.hasActualPayment) ||
                  b.hasUnconfirmedPaidLabel)) {
            b = b.copyWith(
              paymentStatus: 'Unpaid',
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
  static Future<void> clear() async {
    try {
      LocalBookingStoragePlatform.removeString(_storageKey);
      await _nativePreferences?.remove(_storageKey);
    } catch (_) {}
  }
}
