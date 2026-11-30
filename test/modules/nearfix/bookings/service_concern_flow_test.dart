import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/feedback/models/service_concern.dart';
import 'package:aran/modules/nearfix/feedback/repositories/service_concern_repository.dart';
import 'package:aran/modules/nearfix/feedback/screens/report_service_concern_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  const id = 'NF-concern';
  const provider = 'ravi_ac_01';
  late BookingModel booking;

  setUp(() {
    BookingRepository.clear();
    ServiceConcernRepository.clear();
    booking = BookingModel(
      id: id,
      providerId: provider,
      providerName: 'Ravi AC Service',
      providerAvatar: '',
      serviceNames: const ['AC Repair'],
      category: 'AC Repair',
      location: 'Colombo',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 30),
      timeSlot: '10:00 AM',
      status: BookingStatus.inProgress,
      createdAt: DateTime(2026, 11, 29),
      estimatedTotal: 4800,
      customerId: CustomerChatSession.id,
      isWorkFinished: true,
    );
    BookingRepository.updateBooking(booking);
  });

  GoRouter routerFor({
    bool fromCompletion = false,
    PickConcernPhotos? picker,
  }) => GoRouter(
    initialLocation: fromCompletion
        ? '/nearfix/bookings/completion'
        : '/nearfix/bookings/concern',
    routes: [
      GoRoute(
        path: '/nearfix/bookings/completion',
        builder: (_, _) => ServiceCompletionScreen(bookingId: id),
      ),
      GoRoute(
        path: '/nearfix/bookings/concern',
        builder: (_, state) {
          final extra = state.extra;
          final association = extra is ({String customerId, String providerId})
              ? extra
              : (customerId: CustomerChatSession.id, providerId: provider);
          return ReportServiceConcernScreen(
            bookingId: state.uri.queryParameters['id'] ?? id,
            customerId: association.customerId,
            providerId: association.providerId,
            pickPhotos: picker ?? (_, _) async => [],
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/summary',
        builder: (_, state) =>
            Scaffold(body: Text('Booking ${state.uri.queryParameters['id']}')),
      ),
      GoRoute(
        path: '/nearfix/home',
        builder: (_, _) => const Scaffold(body: Text('NearFix Customer Home')),
      ),
    ],
  );

  Future<void> reveal(
    WidgetTester tester,
    Finder finder, {
    double step = 180,
  }) async {
    if (finder.evaluate().isEmpty) {
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
        final position = scroll.position;
        position.jumpTo(
          (position.pixels + step).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          ),
        );
        await tester.pump();
      }
    }
    await tester.ensureVisible(finder);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
  }

  final description = find.byKey(const ValueKey('concern_description'));
  final submit = find.byKey(const ValueKey('submit_service_concern'));
  final upload = find.byKey(const ValueKey('concern_add_photos'));

  testWidgets(
    'Concern opens below Confirm Completion and saves without changing the booking',
    (tester) async {
      final router = routerFor(fromCompletion: true);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      final report = find.byKey(const ValueKey('report_service_concern'));
      final confirm = find.byKey(const ValueKey('confirm_completion_button'));
      expect(
        tester.getTopLeft(report).dy,
        greaterThan(tester.getTopLeft(confirm).dy),
      );
      await tapVisible(tester, report);
      expect(find.text('Report a Service Concern'), findsOneWidget);

      await tapVisible(tester, submit);
      // Validation changes the scroll height, so reveal both messages.
      final typeError = find.text('Select a concern type.');
      await reveal(tester, typeError, step: -120);
      expect(typeError, findsOneWidget);
      expect(
        find.text('Describe your concern before submitting.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Safety concern'));
      expect(
        find.textContaining('contact local emergency services now'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Dispute over payment'));
      final radios = tester.widgetList<RadioListTile<ServiceConcernType>>(
        find.byType(RadioListTile<ServiceConcernType>),
      );
      expect(
        radios.where((radio) => radio.selected).map((radio) => radio.value),
        [ServiceConcernType.payment],
      );

      await reveal(tester, description, step: -150);
      await tester.enterText(description, '   ');
      await tapVisible(tester, submit);
      expect(ServiceConcernRepository.forBooking(id), isEmpty);
      await reveal(tester, description, step: -150);
      await tester.enterText(description, List.filled(501, 'a').join());
      await tester.pump();
      expect(
        tester.widget<TextField>(description).controller!.text.length,
        500,
      );
      expect(find.text('500/500'), findsOneWidget);

      final commission = DemoEarningsStore.totalAssessedCommission;
      await tapVisible(tester, submit);
      expect(find.text('Concern Saved (Demo)'), findsOneWidget);
      final saved = ServiceConcernRepository.forBooking(id).single;
      expect(saved.bookingId, id);
      expect(saved.providerId, provider);
      expect(saved.customerId, CustomerChatSession.id);
      expect(saved.photos, isEmpty);
      expect(saved.type, ServiceConcernType.payment);
      expect(saved.status, ServiceConcernStatus.savedLocally);
      expect(BookingRepository.getBookingById(id)!.toJson(), booking.toJson());
      expect(DemoEarningsStore.totalAssessedCommission, commission);
      await tester.tap(find.text('View My Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Booking $id'), findsOneWidget);
    },
  );

  for (final size in [const Size(320, 620), const Size(1440, 900)]) {
    testWidgets(
      'Discard returns to completion at ${size.width} logical pixels',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final router = routerFor(fromCompletion: true);
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('report_service_concern')),
        );
        await tapVisible(tester, find.text('Incomplete work'));
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Discard Concern?'), findsOneWidget);
        await tester.tap(find.text('Continue Editing'));
        await tester.pumpAndSettle();
        expect(find.text('Report a Service Concern'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('confirm_completion_button')),
          findsOneWidget,
        );
        expect(ServiceConcernRepository.forBooking(id), isEmpty);
        expect(
          BookingRepository.getBookingById(id)!.toJson(),
          booking.toJson(),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  XFile photo() => XFile.fromData(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNQdmoAAAFxAOYSaiVgAAAAAElFTkSuQmCC',
    ),
    name: 'photo.png',
    path: 'photo.png',
  );

  testWidgets(
    'Gallery selection caps photos at five, supports removal, then goes Home',
    (tester) async {
      final router = routerFor(
        picker: (_, remaining) async {
          expect(remaining, 5);
          return List.generate(6, (_) => photo());
        },
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tapVisible(tester, upload);
      await tester.runAsync(() async {
        await tester.tap(find.text('Choose from Gallery'));
        for (int attempt = 0; attempt < 50; attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (find.text('Selected photos: 5/5').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Selected photos: 5/5'), findsOneWidget);
      expect(find.text('You can attach up to 5 photos.'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Remove photo').first);
      expect(find.text('Selected photos: 4/5'), findsOneWidget);

      await reveal(tester, find.text('Other issue'), step: -200);
      await tapVisible(tester, find.text('Other issue'));
      await reveal(tester, description, step: -150);
      await tester.enterText(description, 'Service follow-up');
      await tapVisible(tester, submit);
      expect(ServiceConcernRepository.forBooking(id).single.photos.length, 4);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('NearFix Customer Home'), findsOneWidget);
    },
  );

  test(
    'Rejects oversized and invalid photos and saves a metadata-free image',
    () async {
      final tooLarge = XFile.fromData(
        Uint8List(ConcernPhoto.maximumBytes + 1),
        name: 'large.png',
      );
      await expectLater(
        ConcernPhoto.fromFile(tooLarge),
        throwsA(ConcernPhotoError.tooLarge),
      );
      final invalid = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'bad.jpg',
      );
      await expectLater(
        ConcernPhoto.fromFile(invalid),
        throwsA(ConcernPhotoError.invalid),
      );
      expect((await ConcernPhoto.fromFile(photo())).bytes, isNotEmpty);
    },
  );

  test('Submission is idempotent and ignores records from another session', () {
    final owner = CustomerChatSession.id;
    ServiceConcern? save() => ServiceConcernRepository.save(
      draftId: 'same-draft',
      bookingId: id,
      customerId: owner,
      providerId: provider,
      type: ServiceConcernType.quality,
      description: 'Follow-up',
      photos: [],
    );
    final saved = save();
    expect(saved, isNotNull);
    expect(save(), same(saved));
    expect(ServiceConcernRepository.forBooking(id), hasLength(1));
    CustomerChatSession.renew();
    addTearDown(() => CustomerChatSession.restore(owner));
    expect(save(), isNull);
    expect(ServiceConcernRepository.forBooking(id), isEmpty);
  });

  test('English and Tamil concern form labels are available', () {
    for (final label in [
      'Report a Service Concern',
      'Concern Saved (Demo)',
      'Discard Concern?',
      'Describe your concern before submitting.',
    ]) {
      expect(
        NearFixLocalizations(const Locale('en')).customerText(label),
        label,
      );
      expect(
        NearFixLocalizations(const Locale('ta')).customerText(label),
        isNot(label),
      );
    }
  });
}
