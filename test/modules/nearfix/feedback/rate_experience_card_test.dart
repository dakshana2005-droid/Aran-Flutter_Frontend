import 'dart:async';

import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_booking_lifecycle.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/feedback/controllers/booking_rating_controller.dart';
import 'package:aran/modules/nearfix/feedback/l10n/booking_rating_strings.dart';
import 'package:aran/modules/nearfix/feedback/models/booking_rating.dart';
import 'package:aran/modules/nearfix/feedback/screens/booking_review_screens.dart';
import 'package:aran/modules/nearfix/feedback/services/booking_rating_service.dart';
import 'package:aran/modules/nearfix/feedback/widgets/rate_experience_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory stand-in for the server's rating endpoints.
class _FakeRatingService implements BookingRatingService {
  String? jobId = 'job-1';
  SubmittedBookingRating? own;
  Object? lookupError;
  Object? submitError;
  Completer<void>? submitGate;
  int lookups = 0;
  final submissions = <({String jobId, int stars, String? reviewText})>[];

  @override
  Future<String?> findCompletedJobId(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    lookups++;
    if (lookupError case final error?) throw error;
    return jobId;
  }

  @override
  Future<SubmittedBookingRating?> findOwnRating(
    String jobId, {
    CancelToken? cancelToken,
  }) async => own;

  @override
  Future<SubmittedBookingRating> submitRating(
    String jobId, {
    required int stars,
    String? reviewText,
    CancelToken? cancelToken,
  }) async {
    submissions.add((jobId: jobId, stars: stars, reviewText: reviewText));
    await submitGate?.future;
    if (submitError case final error?) throw error;
    return own = _rating(jobId: jobId, stars: stars, reviewText: reviewText);
  }
}

SubmittedBookingRating _rating({
  String jobId = 'job-1',
  int stars = 4,
  String? reviewText,
  bool published = false,
}) => SubmittedBookingRating(
  ratingId: 'rating-1',
  jobId: jobId,
  direction: BookingRatingDirection.customerToProvider,
  stars: stars,
  reviewText: reviewText,
  isOwnRating: true,
  submittedAt: DateTime(2026, 12, 13),
  publishedAt: published ? DateTime(2026, 12, 13) : null,
);

const _bookingId = 'b7a0c1d2-0000-4000-8000-000000000001';

BookingModel _booking({bool simulated = false}) => BookingModel(
  id: _bookingId,
  providerId: 'f1e2d3c4-0000-4000-8000-000000000002',
  providerName: 'Kamal Electricals',
  providerAvatar: '',
  serviceNames: const ['Wiring Repair'],
  category: 'Electrical',
  location: 'Colombo',
  locationLabel: 'Home',
  scheduledDate: DateTime(2026, 12, 10),
  timeSlot: '10:00',
  status: BookingStatus.completed,
  createdAt: DateTime(2026, 12, 9),
  estimatedTotal: 3500,
  isSimulated: simulated,
  customerId: CustomerChatSession.id,
  paymentStatus: 'Paid',
  customerLifecycle: simulated ? null : const CustomerBookingLifecycle(),
);

Finder _key(String key) => find.byKey(ValueKey(key));

Color? _starColor(WidgetTester tester, int value) => tester
    .widget<Icon>(
      find.descendant(
        of: _key('rate_experience_star_$value'),
        matching: find.byType(Icon),
      ),
    )
    .color;

VoidCallback? _onPressed(WidgetTester tester, String key) =>
    tester.widget<ButtonStyleButton>(_key(key)).onPressed;

Future<void> _pumpCard(
  WidgetTester tester,
  _FakeRatingService service, {
  BookingModel? booking,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: RateExperienceCard(
            booking: booking ?? _booking(),
            service: service,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}

void main() {
  late _FakeRatingService service;

  setUp(() => service = _FakeRatingService());

  group('RateExperienceCard', () {
    testWidgets(
      'shows five stars and keeps Submit disabled until a star is chosen',
      (tester) async {
        await _pumpCard(tester, service);

        expect(find.text('Rate Your Experience'), findsOneWidget);
        expect(
          find.text('How was your service with Kamal Electricals?'),
          findsOneWidget,
        );
        for (var value = 1; value <= 5; value++) {
          expect(_key('rate_experience_star_$value'), findsOneWidget);
          expect(_starColor(tester, value), RateExperienceCard.starEmpty);
        }
        expect(find.text('Tap a star to rate'), findsOneWidget);
        expect(_key('rate_experience_review_field'), findsOneWidget);
        expect(find.text('Submit Review'), findsOneWidget);
        expect(find.text('Skip for Now'), findsOneWidget);
        expect(_onPressed(tester, 'rate_experience_submit'), isNull);

        await _tap(tester, _key('rate_experience_submit'));
        await tester.pumpAndSettle();
        expect(service.submissions, isEmpty);
      },
    );

    testWidgets('highlights selected stars in gold and describes each rating', (
      tester,
    ) async {
      await _pumpCard(tester, service);

      const labels = ['Very Poor', 'Poor', 'Average', 'Good', 'Excellent'];
      for (var selected = 1; selected <= 5; selected++) {
        await _tap(tester, _key('rate_experience_star_$selected'));
        await tester.pump();
        expect(find.text(labels[selected - 1]), findsOneWidget);
        for (var value = 1; value <= 5; value++) {
          expect(
            _starColor(tester, value),
            value <= selected
                ? RateExperienceCard.starGold
                : RateExperienceCard.starEmpty,
          );
        }
        expect(_onPressed(tester, 'rate_experience_submit'), isNotNull);
      }

      await _tap(tester, _key('rate_experience_star_3'));
      await tester.pump();
      expect(find.text('Average'), findsOneWidget);
      expect(_starColor(tester, 4), RateExperienceCard.starEmpty);
    });

    testWidgets('shows the thank-you message only after the server confirms', (
      tester,
    ) async {
      service.submitGate = Completer<void>();
      await _pumpCard(tester, service);

      await _tap(tester, _key('rate_experience_star_4'));
      await tester.pump();
      await tester.enterText(
        _key('rate_experience_review_field'),
        '  Fixed the wiring quickly.  ',
      );
      await _tap(tester, _key('rate_experience_submit'));
      await tester.pump();

      // Request in flight: no success yet and the form is locked.
      expect(_key('rate_experience_submitting'), findsOneWidget);
      expect(find.text('Thank you for your review!'), findsNothing);
      expect(_onPressed(tester, 'rate_experience_submit'), isNull);
      expect(_onPressed(tester, 'rate_experience_skip'), isNull);
      expect(
        tester.widget<IconButton>(_key('rate_experience_star_1')).onPressed,
        isNull,
      );
      expect(
        tester.widget<TextField>(_key('rate_experience_review_field')).enabled,
        isFalse,
      );

      service.submitGate!.complete();
      await tester.pumpAndSettle();

      expect(service.submissions, [
        (jobId: 'job-1', stars: 4, reviewText: 'Fixed the wiring quickly.'),
      ]);
      expect(find.text('Thank you for your review!'), findsOneWidget);
      expect(_key('rate_experience_saved_stars'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
      expect(_key('rate_experience_pending_publish'), findsOneWidget);
      expect(_key('rate_experience_submit'), findsNothing);
      expect(_key('rate_experience_review_field'), findsNothing);
    });

    testWidgets('submits a rating without a written review', (tester) async {
      await _pumpCard(tester, service);

      await _tap(tester, _key('rate_experience_star_5'));
      await tester.pump();
      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();

      expect(service.submissions, [
        (jobId: 'job-1', stars: 5, reviewText: null),
      ]);
      expect(find.text('Thank you for your review!'), findsOneWidget);
    });

    testWidgets(
      'keeps the form and shows the error when the server rejects it',
      (tester) async {
        service.submitError = const ServerException(
          message:
              'Something went wrong on the server. Please try again later.',
        );
        await _pumpCard(tester, service);

        await _tap(tester, _key('rate_experience_star_2'));
        await tester.pump();
        await tester.enterText(_key('rate_experience_review_field'), 'Late.');
        await _tap(tester, _key('rate_experience_submit'));
        await tester.pumpAndSettle();

        expect(find.text('Thank you for your review!'), findsNothing);
        expect(
          find.text(
            'Something went wrong on the server. Please try again later.',
          ),
          findsOneWidget,
        );
        expect(find.text('Poor'), findsOneWidget);
        expect(find.text('Late.'), findsOneWidget);
        expect(_onPressed(tester, 'rate_experience_submit'), isNotNull);

        service.submitError = null;
        await _tap(tester, _key('rate_experience_submit'));
        await tester.pumpAndSettle();

        expect(service.submissions, hasLength(2));
        expect(find.text('Thank you for your review!'), findsOneWidget);
        expect(_key('rate_experience_error'), findsNothing);
      },
    );

    testWidgets('a network failure does not show success', (tester) async {
      service.submitError = const NetworkException();
      await _pumpCard(tester, service);

      await _tap(tester, _key('rate_experience_star_3'));
      await tester.pump();
      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();

      expect(find.text('Thank you for your review!'), findsNothing);
      expect(_key('rate_experience_error'), findsOneWidget);
    });

    testWidgets('a duplicate rejected by the server shows the saved review', (
      tester,
    ) async {
      await _pumpCard(tester, service);
      // Saved from another device after this card loaded.
      service
        ..own = _rating(stars: 5)
        ..submitError = const ConflictException(
          message: 'A rating was already submitted for this job and direction.',
        );

      await _tap(tester, _key('rate_experience_star_1'));
      await tester.pump();
      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();

      expect(find.text('Thank you for your review!'), findsNothing);
      expect(
        find.text('You have already reviewed this booking.'),
        findsOneWidget,
      );
      expect(find.text('Excellent'), findsOneWidget);
      expect(_key('rate_experience_submit'), findsNothing);
    });

    testWidgets(
      'a conflict that is not a duplicate keeps the form with its reason',
      (tester) async {
        service.submitError = const ConflictException(
          message: 'Only completed jobs can be rated.',
        );
        await _pumpCard(tester, service);

        await _tap(tester, _key('rate_experience_star_4'));
        await tester.pump();
        await _tap(tester, _key('rate_experience_submit'));
        await tester.pumpAndSettle();

        expect(find.text('Only completed jobs can be rated.'), findsOneWidget);
        expect(find.text('Thank you for your review!'), findsNothing);
        expect(_key('rate_experience_submit'), findsOneWidget);
      },
    );

    testWidgets(
      'allows only one review: an existing review replaces the form',
      (tester) async {
        service.own = _rating(stars: 3, reviewText: 'Okay job.');
        await _pumpCard(tester, service);

        expect(
          find.text('You have already reviewed this booking.'),
          findsOneWidget,
        );
        expect(find.text('Average'), findsOneWidget);
        expect(find.text('"Okay job."'), findsOneWidget);
        expect(_key('rate_experience_submit'), findsNothing);
        expect(_key('rate_experience_star_1'), findsNothing);
        expect(_key('rate_experience_skip'), findsNothing);
      },
    );

    testWidgets(
      'Skip for Now hides the form without saving, and Rate Now restores it',
      (tester) async {
        await _pumpCard(tester, service);

        await _tap(tester, _key('rate_experience_star_2'));
        await tester.pump();
        await tester.enterText(_key('rate_experience_review_field'), 'Draft');
        await _tap(tester, _key('rate_experience_skip'));
        await tester.pumpAndSettle();

        expect(_key('rate_experience_skipped'), findsOneWidget);
        expect(find.text('Rating skipped for now.'), findsOneWidget);
      // English still fits on one line beside the Rate Now button.
      expect(
        tester.getCenter(find.text('Rate Now')).dy,
        moreOrLessEquals(
          tester.getCenter(find.text('Rating skipped for now.')).dy,
          epsilon: 1,
        ),
      );
        expect(_key('rate_experience_card'), findsNothing);
        expect(_key('rate_experience_submit'), findsNothing);
        expect(service.submissions, isEmpty);

        await _tap(tester, _key('rate_experience_resume'));
        await tester.pumpAndSettle();

        expect(_key('rate_experience_card'), findsOneWidget);
        expect(find.text('Poor'), findsOneWidget);
        expect(find.text('Draft'), findsOneWidget);
        expect(_onPressed(tester, 'rate_experience_submit'), isNotNull);
      },
    );

    testWidgets(
      'explains when the server has no completed job for the booking',
      (tester) async {
        service.jobId = null;
        await _pumpCard(tester, service);

        expect(
          find.text('Rating is not available for this booking yet.'),
          findsOneWidget,
        );
        expect(_key('rate_experience_submit'), findsNothing);
      },
    );

    testWidgets('offers a retry when the review status cannot be loaded', (
      tester,
    ) async {
      service.lookupError = const NetworkException();
      await _pumpCard(tester, service);

      expect(_key('rate_experience_load_error'), findsOneWidget);
      expect(_key('rate_experience_submit'), findsNothing);

      service.lookupError = null;
      await _tap(tester, _key('rate_experience_retry'));
      await tester.pumpAndSettle();

      expect(_key('rate_experience_submit'), findsOneWidget);
      expect(service.lookups, 2);
    });

    testWidgets('is not shown for demo bookings', (tester) async {
      await _pumpCard(tester, service, booking: _booking(simulated: true));

      expect(find.text('Rate Your Experience'), findsNothing);
      expect(service.lookups, 0);
    });

    testWidgets('stays hidden without a ProviderScope or an injected service', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RateExperienceCard(booking: _booking())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rate Your Experience'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('BookingRatingController', () {
    test(
      'only accepts valid stars and submits after the server confirms',
      () async {
        final controller = BookingRatingController(
          bookingId: _bookingId,
          service: service,
        );
        addTearDown(controller.dispose);

        controller.selectStars(3);
        expect(controller.stars, 0, reason: 'not ready before loading');

        await controller.load();
        expect(controller.status, BookingRatingStatus.ready);
        expect(controller.canSubmit, isFalse);
        expect(await controller.submit(), isFalse);

        controller
          ..selectStars(0)
          ..selectStars(6);
        expect(controller.stars, 0);

        controller.selectStars(5);
        expect(controller.ratingDescription, 'Excellent');
        expect(controller.canSubmit, isTrue);

        expect(await controller.submit(reviewText: ' Great '), isTrue);
        expect(controller.status, BookingRatingStatus.submitted);
        expect(controller.savedRating!.stars, 5);
        expect(service.submissions.single.reviewText, 'Great');

        // Once submitted, no second review can be sent.
        expect(controller.canSubmit, isFalse);
        expect(await controller.submit(), isFalse);
        expect(service.submissions, hasLength(1));
      },
    );

    test(
      'rejects a review longer than the limit without calling the server',
      () async {
        final controller = BookingRatingController(
          bookingId: _bookingId,
          service: service,
        );
        addTearDown(controller.dispose);
        await controller.load();
        controller.selectStars(4);

        final tooLong = 'a' * (BookingRatingScale.maxReviewLength + 1);
        expect(await controller.submit(reviewText: tooLong), isFalse);
        expect(controller.errorMessage, isNotNull);
        expect(controller.status, BookingRatingStatus.ready);
        expect(service.submissions, isEmpty);
      },
    );
  });

  group('Translations', () {
    Future<void> pumpLocalized(
      WidgetTester tester,
      String language, {
      BookingModel? booking,
    }) async {
      final locale = NearFixCustomerLocale()..value = Locale(language);
      addTearDown(locale.dispose);
      await tester.pumpWidget(
        NearFixCustomerLocaleScope(
          locale: locale,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RateExperienceCard(
                  booking: booking ?? _booking(),
                  service: service,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    test('every rating label has Tamil and Sinhala text', () {
      final tamil = NearFixLocalizations(const Locale('ta'));
      final english = NearFixLocalizations(const Locale('en'));
      for (final label in BookingRatingStrings.all) {
        final ta = tamil.customerText(label);
        final si = bookingRatingSinhala[label];
        expect(english.customerText(label), label);
        expect(ta, isNot(label), reason: 'Tamil missing for "$label"');
        expect(si, isNotNull, reason: 'Sinhala missing for "$label"');
        expect(si, isNot(label), reason: 'Sinhala missing for "$label"');
        if (label.contains(BookingRatingStrings.providerPlaceholder)) {
          expect(ta, contains(BookingRatingStrings.providerPlaceholder));
          expect(si, contains(BookingRatingStrings.providerPlaceholder));
        }
      }
      expect(
        bookingRatingSinhala.keys.toSet(),
        BookingRatingStrings.all.toSet(),
        reason: 'no Sinhala entry without a matching card label',
      );
    });

    testWidgets('shows the card in Tamil through the customer language', (
      tester,
    ) async {
      await pumpLocalized(tester, 'ta');

      expect(find.text('Rate Your Experience'), findsNothing);
      expect(find.text('உங்கள் அனுபவத்தை மதிப்பிடுங்கள்'), findsOneWidget);
      expect(
        find.text('Kamal Electricals வழங்கிய சேவை எப்படி இருந்தது?'),
        findsOneWidget,
      );
      expect(
        find.text('மதிப்பிட ஒரு நட்சத்திரத்தைத் தட்டவும்'),
        findsOneWidget,
      );
      expect(
        find.text('மதிப்புரை எழுதுங்கள் (விருப்பத்தேர்வு)'),
        findsOneWidget,
      );
      expect(find.text('மதிப்புரையைச் சமர்ப்பிக்கவும்'), findsOneWidget);
      expect(find.text('இப்போதைக்குத் தவிர்'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_key('rate_experience_star_1')).tooltip,
        '5 இல் 1',
      );

      const labels = ['மிகவும் மோசம்', 'மோசம்', 'சராசரி', 'நன்று', 'சிறப்பு'];
      for (var value = 1; value <= 5; value++) {
        await _tap(tester, _key('rate_experience_star_$value'));
        await tester.pump();
        expect(find.text(labels[value - 1]), findsOneWidget);
      }

      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();
      expect(find.text('உங்கள் மதிப்புரைக்கு நன்றி!'), findsOneWidget);
      expect(
        find.text('வெளியிடப்பட்டதும் இது வழங்குநரின் சுயவிவரத்தில் தோன்றும்.'),
        findsOneWidget,
      );
      expect(find.text('Thank you for your review!'), findsNothing);
    });

    testWidgets('shows the card in Sinhala when the customer locale is si', (
      tester,
    ) async {
      await pumpLocalized(tester, 'si');

      String si(String english) => bookingRatingSinhala[english]!;
      expect(find.text('Rate Your Experience'), findsNothing);
      expect(find.text(si(BookingRatingStrings.title)), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(si(BookingRatingStrings.title))).locale,
        const Locale('si'),
      );
      expect(
        find.text('Kamal Electricals ලබා දුන් සේවාව කෙසේ විය?'),
        findsOneWidget,
      );
      expect(find.text(si(BookingRatingStrings.tapToRate)), findsOneWidget);
      expect(find.text(si(BookingRatingStrings.reviewHint)), findsOneWidget);
      expect(find.text('සමාලෝචනය ඉදිරිපත් කරන්න'), findsOneWidget);
      expect(find.text('දැනට මඟ හරින්න'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_key('rate_experience_star_5')).tooltip,
        '5න් 5',
      );

      await _tap(tester, _key('rate_experience_star_1'));
      await tester.pump();
      expect(find.text('ඉතා දුර්වලයි'), findsOneWidget);
      await _tap(tester, _key('rate_experience_star_3'));
      await tester.pump();
      expect(find.text(si('Average')), findsOneWidget);

      await _tap(tester, _key('rate_experience_skip'));
      await tester.pumpAndSettle();
      expect(find.text(si(BookingRatingStrings.skipped)), findsOneWidget);
      expect(find.text(si(BookingRatingStrings.rateNow)), findsOneWidget);
      await _tap(tester, _key('rate_experience_resume'));
      await tester.pumpAndSettle();

      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();
      expect(find.text('ඔබේ සමාලෝචනයට ස්තූතියි!'), findsOneWidget);
      expect(
        find.text(si(BookingRatingStrings.pendingPublish)),
        findsOneWidget,
      );
    });

    testWidgets('translates the already-reviewed and unavailable states', (
      tester,
    ) async {
      service.own = _rating(stars: 2);
      await pumpLocalized(tester, 'si');
      expect(
        find.text('ඔබ දැනටමත් මෙම වෙන්කිරීම සමාලෝචනය කර ඇත.'),
        findsOneWidget,
      );
      expect(find.text('දුර්වලයි'), findsOneWidget);

      service
        ..own = null
        ..jobId = null;
      await pumpLocalized(
        tester,
        'ta',
        booking: _booking().copyWith(id: 'another-booking'),
      );
      expect(
        find.text('இந்த முன்பதிவுக்கான மதிப்பீடு இன்னும் கிடைக்கவில்லை.'),
        findsOneWidget,
      );
    });

    testWidgets('server messages that have no translation stay readable', (
      tester,
    ) async {
      service.submitError = const ConflictException(
        message: 'Only completed jobs can be rated.',
      );
      await pumpLocalized(tester, 'ta');

      await _tap(tester, _key('rate_experience_star_4'));
      await tester.pump();
      await _tap(tester, _key('rate_experience_submit'));
      await tester.pumpAndSettle();

      expect(find.text('Only completed jobs can be rated.'), findsOneWidget);
    });
  });

  group('Service Completed screen integration', () {
    setUp(() {
      BookingRepository.clear();
      BookingRepository.updateBooking(_booking());
    });

    tearDown(BookingRepository.clear);

    Future<void> pumpScreen(
      WidgetTester tester, {
      String language = 'en',
    }) async {
      final locale = NearFixCustomerLocale()..value = Locale(language);
      addTearDown(locale.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [bookingRatingServiceProvider.overrideWithValue(service)],
          child: NearFixCustomerLocaleScope(
            locale: locale,
            child: const MaterialApp(
              home: ServiceCompletedScreen(bookingId: _bookingId),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'adds the rating card below the unchanged Service Completed card',
      (tester) async {
        await pumpScreen(tester);

        expect(find.text('Service Completed!'), findsOneWidget);
        expect(
          find.text('Your service has been marked as completed successfully.'),
          findsOneWidget,
        );
        expect(find.text('Thank you for using NearFix!'), findsOneWidget);
        expect(find.text('Rate Your Experience'), findsOneWidget);
        expect(
          tester.getTopLeft(_key('rate_experience_card')).dy,
          greaterThan(
            tester.getBottomLeft(find.text('Thank you for using NearFix!')).dy,
          ),
        );

        await _tap(tester, _key('rate_experience_star_5'));
        await tester.pump();
        await _tap(tester, _key('rate_experience_submit'));
        await tester.pumpAndSettle();

        expect(find.text('Thank you for your review!'), findsOneWidget);
        expect(find.text('Service Completed!'), findsOneWidget);
        // The rating never changes the booking itself.
        final booking = BookingRepository.getBookingById(_bookingId)!;
        expect(booking.status, BookingStatus.completed);
        expect(booking.paymentStatus, 'Paid');
        expect(booking.customerReview, isNull);
      },
    );

    for (final language in ['en', 'ta', 'si']) {
      for (final (label, size) in [
        ('narrow phone', const Size(320, 640)),
        ('Flutter web desktop', const Size(1280, 800)),
      ]) {
        testWidgets('lays out without overflow on a $label ($language)', (
          tester,
        ) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pumpScreen(tester, language: language);
          await _tap(tester, _key('rate_experience_star_4'));
          await tester.pump();

          expect(tester.takeException(), isNull);
          final card = tester.getRect(_key('rate_experience_card'));
          expect(card.width, lessThanOrEqualTo(430));
          expect(card.left, greaterThanOrEqualTo(0));
          expect(card.right, lessThanOrEqualTo(size.width));
          for (var value = 1; value <= 5; value++) {
            final star = tester.getRect(_key('rate_experience_star_$value'));
            expect(card.contains(star.center), isTrue);
          }

          await _tap(tester, _key('rate_experience_skip'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _tap(tester, _key('rate_experience_resume'));
          await tester.pumpAndSettle();
          await _tap(tester, _key('rate_experience_submit'));
          await tester.pumpAndSettle();
          expect(_key('rate_experience_thank_you'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('Booking Summary integration', () {
    setUp(BookingRepository.clear);
    tearDown(BookingRepository.clear);

    Future<void> pumpSummary(WidgetTester tester, BookingModel booking) async {
      BookingRepository.updateBooking(booking);
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [bookingRatingServiceProvider.overrideWithValue(service)],
          child: MaterialApp(home: BookingSummaryScreen(booking: booking)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('shows the rating card once the work is completed', (
      tester,
    ) async {
      await pumpSummary(tester, _booking());

      expect(find.text('Rate Your Experience'), findsOneWidget);
      expect(find.text('Booking Bill'), findsOneWidget);
      expect(
        tester.getTopLeft(_key('rate_experience_card')).dy,
        greaterThan(tester.getBottomLeft(find.text('Booking Bill')).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('hides the rating card before the work is completed', (
      tester,
    ) async {
      final booking = _booking();
      await pumpSummary(
        tester,
        booking.copyWith(status: BookingStatus.inProgress),
      );

      expect(find.text('Rate Your Experience'), findsNothing);
      expect(service.lookups, 0);
    });
  });
}
