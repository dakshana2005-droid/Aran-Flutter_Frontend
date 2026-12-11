import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../earnings/services/demo_earnings_store.dart';
import 'cash_on_delivery_bill_screen.dart';
import 'online_payment_screen.dart';

Future<String?> showCustomerPaymentMethod(
  BuildContext context, {
  String initialMethod = '',
}) {
  final paymentMethods = [
    {
      'title': 'Cash Payment',
      'subtitle': 'Pay in cash after service completion',
      'icon': Icons.payments_rounded,
    },
    {
      'title': 'Online Payment',
      'subtitle': 'Pay online (Demo only)',
      'icon': Icons.credit_card_rounded,
    },
  ];

  String tempSelected = initialMethod;

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          final canApply = paymentMethods.any(
            (method) => method['title'] == tempSelected,
          );
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                key: const ValueKey('payment_method_sheet'),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NearFixCustomerText(
                                'Choose Payment Method',
                                style: TextStyle(
                                  color: AppTheme.darkNavy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 4),
                              NearFixCustomerText(
                                'Choose how you would like to pay for this service.',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('close_payment_sheet_button'),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF94A3B8),
                          ),
                          splashRadius: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...paymentMethods.map((method) {
                      final title = method['title'] as String;
                      final subtitle = method['subtitle'] as String;
                      final icon = method['icon'] as IconData;
                      final isSelected = tempSelected == title;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          key: ValueKey('payment_tile_$title'),
                          onTap: () {
                            setSheetState(() {
                              tempSelected = title;
                            });
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFFF7ED)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.primaryOrange
                                    : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primaryOrange.withAlpha(25)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: isSelected
                                        ? AppTheme.primaryOrange
                                        : AppTheme.darkNavy,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      NearFixCustomerText(
                                        title,
                                        style: TextStyle(
                                          color: isSelected
                                              ? AppTheme.primaryOrange
                                              : AppTheme.darkNavy,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      NearFixCustomerText(
                                        subtitle,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: isSelected
                                      ? AppTheme.primaryOrange
                                      : const Color(0xFF94A3B8),
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        key: const ValueKey('confirm_payment_method_button'),
                        onPressed: canApply
                            ? () => Navigator.of(sheetContext).pop(tempSelected)
                            : null,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                        ),
                        child: SizedBox(
                          height: 38,
                          width: double.infinity,
                          child: Ink(
                            decoration: BoxDecoration(
                              color: canApply ? null : const Color(0xFF64748B),
                              gradient: canApply
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFE5800),
                                        Color(0xFFF59E0B),
                                      ],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    )
                                  : null,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                if (canApply)
                                  BoxShadow(
                                    color: const Color(0xFFFE5800)
                                        .withAlpha(80),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                              ],
                            ),
                            child: const Center(
                              child: NearFixCustomerText(
                                'Apply Payment Method',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> resumeCustomerPayment(BuildContext context, String id) async {
  var booking = BookingRepository.getBookingById(id);
  if (booking == null ||
      !booking.isFinalAmountConfirmed ||
      booking.isCancellationPending) {
    return;
  }
  // An existing paid booking resumes directly at its bill.
  final method = booking.hasActualPayment
      ? 'Cash Payment'
      : await showCustomerPaymentMethod(context);
  if (!context.mounted || method == null) return;
  booking = BookingRepository.getBookingById(id);
  if (booking == null ||
      !booking.isFinalAmountConfirmed ||
      booking.isCancellationPending) {
    return;
  }
  var paymentStatus = 'Unpaid';
  if (!booking.isSimulated &&
      method == 'Cash Payment' &&
      !booking.hasActualPayment) {
    // Live booking: record the cash choice on the server; the provider then
    // confirms receipt, which marks the bill Paid.
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final api = container.read(nearFixBookingApiRepositoryProvider);
      final job = (await api.getJobs())
          .where((item) => item['bookingId']?.toString() == id)
          .firstOrNull;
      final jobId = job?['jobId']?.toString();
      if (jobId == null) throw StateError('Live job not found.');
      try {
        await api.payCash(jobId);
      } on AppException catch (error) {
        // 409: a cash payment was already recorded for this job.
        if (error.statusCode != 409) rethrow;
      }
      paymentStatus = 'Payment Pending';
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cash payment could not be recorded. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    if (!context.mounted) return;
  }
  if (!booking.hasActualPayment) {
    booking = booking.copyWith(
      selectedPaymentMethod: method,
      paymentStatus: paymentStatus,
    );
    BookingRepository.updateBooking(booking);
    if (method == 'Cash Payment' && booking.isSimulated) {
      DemoEarningsStore.recordCompletedService(booking);
    }
  }
  final online = method == 'Online Payment' && !booking.hasActualPayment;
  final target = online ? '/nearfix/payments/online' : '/nearfix/bookings/bill';
  final paymentBooking = booking;
  if (GoRouter.maybeOf(context) != null) {
    await context.push(
      '$target?id=${Uri.encodeComponent(id)}',
      extra: paymentBooking,
    );
  } else {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => online
            ? OnlinePaymentScreen(booking: paymentBooking, bookingId: id)
            : CashOnDeliveryBillScreen(booking: paymentBooking, bookingId: id),
      ),
    );
  }
}
