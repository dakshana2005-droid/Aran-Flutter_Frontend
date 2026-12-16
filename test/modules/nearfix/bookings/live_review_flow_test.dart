import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/feedback/models/booking_review.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/feedback/screens/booking_review_screens.dart';
import 'package:aran/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Live booking: bill -> Rate & Review -> Service Completed -> Home.
void main() {
  const id = 'live-review-1';

  BookingModel liveBooking() => BookingModel(
    id: id,
    providerId: 'provider-live-1',
    providerName: 'Jeeva',
    providerAvatar: '',
    serviceNames: const ['Car wash and interior cleaning'],
    category: 'Vehicle Service',
    location: 'Colombo',
    locationLabel: 'Home',
    scheduledDate: DateTime(2026, 12, 17),
    timeSlot: '09:00 AM',
    status: BookingStatus.completed,
    createdAt: DateTime(2026, 12, 16),
    estimatedTotal: 3000,
    isSimulated: false,
    customerLifecycle: const CustomerBookingLifecycle(),
  );

  setUp(() {
    BookingRepository.clear();
    BookingRepository.updateBooking(liveBooking());
  });

  GoRouter router() => GoRouter(
    initialLocation: '/bill',
    routes: [
      GoRoute(
        path: '/bill',
        builder: (_, _) => const CashOnDeliveryBillScreen(bookingId: id),
      ),
      GoRoute(
        path: '/nearfix/bookings/completed',
        builder: (_, state) =>
            ServiceCompletedScreen(bookingId: state.uri.queryParameters['id']!),
      ),
      GoRoute(
        path: '/nearfix/bookings/review',
        builder: (_, state) =>
            RateBookingScreen(bookingId: state.uri.queryParameters['id']!),
      ),
      GoRoute(
        path: '/nearfix/home',
        builder: (_, _) => const Scaffold(body: Text('NearFix Customer Home')),
      ),
    ],
  );

  testWidgets('live completed booking can be reviewed', (tester) async {
    expect(BookingRepository.canReview(liveBooking()), isTrue);
  });

  testWidgets('bill Rate & Review -> submit -> Service Completed -> Home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final r = router();
    addTearDown(r.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: r));
    await tester.pumpAndSettle();

    final rate = find.text('Rate & Review');
    expect(rate, findsOneWidget);
    await tester.ensureVisible(rate);
    await tester.tap(rate);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('review_star_5')));
    await tester.tap(find.byKey(const ValueKey('review_star_5')));
    await tester.pump();
    final submit = find.byKey(const ValueKey('submit_booking_review'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byType(ServiceCompletedScreen), findsOneWidget);
    expect(find.text('Service Completed!'), findsOneWidget);
    expect(find.text('Review Submitted'), findsOneWidget);
    expect(BookingRepository.getBookingById(id)!.customerReview!.rating, 5);

    final home = find.byKey(const ValueKey('service_completed_home_button'));
    await tester.ensureVisible(home);
    await tester.tap(home);
    await tester.pumpAndSettle();
    expect(find.text('NearFix Customer Home'), findsOneWidget);
  });

  testWidgets('a reviewed booking shows Home on the bill', (tester) async {
    BookingRepository.updateBooking(
      liveBooking().copyWith(
        customerReview: BookingReview(
          rating: 4,
          comment: '',
          qualityTags: const [],
        ),
      ),
    );
    final r = router();
    addTearDown(r.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: r));
    await tester.pumpAndSettle();
    expect(find.text('Rate & Review'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });
}
