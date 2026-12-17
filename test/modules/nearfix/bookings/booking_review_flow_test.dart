import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/feedback/models/booking_review.dart';
import 'package:aran/modules/nearfix/feedback/screens/booking_review_screens.dart';
import 'package:aran/modules/nearfix/providers/repositories/provider_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const id = 'NF-review';
  late BookingModel booking;
  late String owner;

  setUp(() {
    BookingRepository.clear();
    owner = CustomerChatSession.id;
    booking = BookingModel(
      id: id,
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: '',
      serviceNames: const ['AC Repair'],
      category: 'AC Repair',
      location: 'Colombo',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 28),
      timeSlot: '10:00 AM',
      status: BookingStatus.completed,
      createdAt: DateTime(2026, 11, 27),
      estimatedTotal: 4800,
      isSimulated: true,
      customerId: owner,
      paymentStatus: 'Paid (Simulated)',
      selectedPaymentMethod: 'Credit / Debit Card (Demo)',
      billReference: '#TEST',
    );
    BookingRepository.updateBooking(booking);
  });

  GoRouter appRouter(String location) => GoRouter(
    initialLocation: location,
    routes: [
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
        path: '/nearfix/bookings',
        builder: (_, _) =>
            const MyBookingsScreen(initialTab: BookingFilterTab.completed),
      ),
      GoRoute(
        path: '/nearfix/home',
        builder: (_, _) => const Scaffold(body: Text('NearFix Customer Home')),
      ),
    ],
  );

  const success = '/nearfix/bookings/completed?id=$id';
  const review = '/nearfix/bookings/review?id=$id';

  testWidgets(
    'Completed booking leads to a private review, then customer home',
    (tester) async {
      final router = appRouter(success);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('Service Completed!'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('service_completed_home_button')),
        findsOneWidget,
      );
      await tester.tap(find.text('Rate & Review'));
      await tester.pumpAndSettle();

      final submit = find.byKey(const ValueKey('submit_booking_review'));
      final home = find.widgetWithText(OutlinedButton, 'Home');
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('#NF-review'), findsOneWidget);
      await tester.ensureVisible(submit);
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
      expect(
        tester.getTopLeft(submit).dy,
        lessThan(tester.getTopLeft(home).dy),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('review_star_1')));

      const labels = ['Poor', 'Fair', 'Good', 'Very Good', 'Excellent'];
      for (int value = 1; value <= labels.length; value++) {
        await tester.tap(find.byKey(ValueKey('review_star_$value')));
        await tester.pump();
        expect(
          find.text('${labels[value - 1]} · $value out of 5'),
          findsOneWidget,
        );
      }

      final comment = find.byKey(const ValueKey('booking_review_comment'));
      await tester.ensureVisible(comment);
      await tester.enterText(comment, List.filled(501, 'a').join());
      await tester.pump();
      expect(tester.widget<TextField>(comment).controller!.text.length, 500);
      expect(find.text('500/500'), findsOneWidget);

      for (final tag in ['Friendly', 'On Time', 'Friendly', 'Clean Work']) {
        final chip = find.widgetWithText(FilterChip, tag);
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pump();
      }
      final ratingBefore = ProviderRepository.getProviderById(
        booking.providerId,
      ).rating;
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('NearFix Customer Home'), findsOneWidget);
      expect(find.text('Review Saved (Demo)'), findsOneWidget);
      BookingRepository.forceReload();
      final saved = BookingRepository.getBookingById(id)!;
      expect(saved.customerReview!.rating, 5);
      expect(
        saved.customerReview!.qualityTags,
        unorderedEquals(['On Time', 'Clean Work']),
      );
      expect(saved.customerReview!.comment.length, 500);
      expect(saved.status, BookingStatus.completed);
      expect(saved.hasActualPayment, isTrue);
      expect(saved.billReference, '#TEST');
      expect(
        ProviderRepository.getProviderById(booking.providerId).rating,
        ratingBefore,
      );
      expect(
        await BookingRepository.saveCustomerReview(
          id,
          BookingReview(rating: 1, comment: '', qualityTags: []),
        ),
        isFalse,
      );
    },
  );

  for (final size in [const Size(320, 600), const Size(1360, 900)]) {
    testWidgets(
      'Review fits ${size.width.toInt()} logical pixels and Home can skip',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = appRouter(review);
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        final comment = find.byKey(const ValueKey('booking_review_comment'));
        await tester.ensureVisible(comment);
        await tester.enterText(comment, 'Test draft');
        final home = find.widgetWithText(OutlinedButton, 'Home');
        await tester.ensureVisible(home);
        await tester.tap(home);
        await tester.pumpAndSettle();
        expect(find.text('Discard review?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(comment).controller!.text,
          'Test draft',
        );
        await tester.ensureVisible(home);
        await tester.tap(home);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.text('NearFix Customer Home'), findsOneWidget);
        final saved = BookingRepository.getBookingById(id)!;
        expect(saved.customerReview, isNull);
        expect(saved.status, BookingStatus.completed);
        expect(saved.hasActualPayment, isTrue);
        router.go('/nearfix/bookings?tab=completed');
        await tester.pumpAndSettle();
        final later = find.byKey(const ValueKey('rate_booking_$id'));
        await tester.ensureVisible(later);
        await tester.tap(later);
        await tester.pumpAndSettle();
        expect(find.text('Service Completed!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('Review submission is scoped to the completed booking owner', () async {
    final feedback = BookingReview(rating: 4, comment: '', qualityTags: []);
    CustomerChatSession.renew();
    addTearDown(() => CustomerChatSession.restore(owner));
    expect(await BookingRepository.saveCustomerReview(id, feedback), isFalse);
    expect(BookingRepository.canReview(booking), isFalse);
    CustomerChatSession.restore(owner);
    expect(await BookingRepository.saveCustomerReview(id, feedback), isTrue);
    expect(BookingRepository.getBookingById(id)!.customerReview!.rating, 4);
  });

  test('Review labels are localized in English and Tamil', () {
    final english = NearFixLocalizations(const Locale('en'));
    final tamil = NearFixLocalizations(const Locale('ta'));
    for (final label in [
      'Rate & Review',
      'Submit Review',
      '5 out of 5',
      'Discard review?',
      'Review Saved (Demo)',
    ]) {
      expect(english.customerText(label), label);
      expect(tamil.customerText(label), isNot(label));
    }
  });
}
