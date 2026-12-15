import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/feedback/models/booking_rating.dart';
import 'package:aran/modules/nearfix/feedback/services/booking_rating_service.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRatingService implements BookingRatingService {
  final submissions = <int>[];

  @override
  Future<String?> findCompletedJobId(String bookingId,
          {CancelToken? cancelToken}) async =>
      'job-1';

  @override
  Future<SubmittedBookingRating?> findOwnRating(String jobId,
          {CancelToken? cancelToken}) async =>
      null;

  @override
  Future<SubmittedBookingRating> submitRating(String jobId,
      {required int stars, String? reviewText, CancelToken? cancelToken}) async {
    submissions.add(stars);
    return SubmittedBookingRating(
      ratingId: 'r-1',
      jobId: jobId,
      direction: BookingRatingDirection.customerToProvider,
      stars: stars,
      reviewText: reviewText,
      isOwnRating: true,
      submittedAt: DateTime(2026, 12, 14),
    );
  }
}

BookingModel _booking({required bool completed}) => BookingModel(
      id: 'b7a0c1d2-0000-4000-8000-000000000009',
      providerId: 'p-1',
      providerName: 'Ano',
      providerAvatar: '',
      serviceNames: const ['Room painting'],
      category: 'NearFix',
      location: 'Colombo',
      locationLabel: 'Customer location',
      scheduledDate: DateTime(2026, 12, 15),
      timeSlot: '09:00',
      status: completed ? BookingStatus.completed : BookingStatus.inProgress,
      createdAt: DateTime(2026, 12, 14),
      estimatedTotal: 8000,
      serviceCharge: 8000,
      transportFee: 0,
      isSimulated: false,
      selectedPaymentMethod: 'Cash Payment',
      paymentStatus: 'Payment Pending',
      customerLifecycle: const CustomerBookingLifecycle(),
    );

Future<_FakeRatingService> _pump(WidgetTester tester, BookingModel booking) async {
  final service = _FakeRatingService();
  BookingRepository.updateBooking(booking);
  await tester.pumpWidget(ProviderScope(
    overrides: [bookingRatingServiceProvider.overrideWithValue(service)],
    child: MaterialApp(
      home: CashOnDeliveryBillScreen(booking: booking, bookingId: booking.id),
    ),
  ));
  await tester.pumpAndSettle();
  return service;
}

void main() {
  setUp(BookingRepository.clear);

  testWidgets('completed booking: rating is offered on the bill right after choosing cash',
      (tester) async {
    final service = await _pump(tester, _booking(completed: true));
    expect(find.text('Rate Your Experience'), findsOneWidget);

    final star = find.byKey(const ValueKey('rate_experience_star_5'));
    await tester.ensureVisible(star);
    await tester.tap(star);
    await tester.pump();
    final submit = find.byKey(const ValueKey('rate_experience_submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(service.submissions, [5]);
  });

  testWidgets('work not completed yet: no rating on the bill', (tester) async {
    await _pump(tester, _booking(completed: false));
    expect(find.text('Rate Your Experience'), findsNothing);
  });
}
