import 'package:aran/modules/nearfix/feedback/screens/booking_review_screens.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_brand.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/service_completion_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookingModel testBooking;

  setUp(() {
    BookingRepository.clear();
    testBooking = BookingModel(
      id: 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair', 'AC Gas Refill'],
      category: 'AC Repair',
      location: 'No. 42, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime(2026, 11, 24),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      approvedQuoteAmount: 4800,
      isQuoteApproved: true,
      isWorkFinished: true,
      selectedPaymentMethod: 'Cash on Delivery',
      paymentStatus: 'Pending',
      isSimulated: true,
    );
    BookingRepository.updateBooking(testBooking);
  });

  Widget buildTestServiceCompletionApp({
    BookingModel? initialBooking,
  }) {
    final effective = initialBooking ?? testBooking;

    final router = GoRouter(
      initialLocation: '/nearfix/bookings/completion',
      routes: [
        GoRoute(
          path: '/nearfix/bookings/completed',
          builder: (_, state) => ServiceCompletedScreen(
            bookingId: state.uri.queryParameters['id']!,
          ),
        ),
        GoRoute(
          path: '/nearfix/bookings/completion',
          builder: (context, state) {
            return ServiceCompletionScreen(
              booking: effective,
              bookingId: effective.id,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings',
          builder: (context, state) => Scaffold(
            body: Text('My Bookings: ${state.uri.queryParameters['tab']}'),
          ),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  test('New completion labels resolve in English and Tamil', () {
    final english = NearFixLocalizations(const Locale('en'));
    final tamil = NearFixLocalizations(const Locale('ta'));
    for (final label in [
      'Service Completion',
      'Service Completed',
      'Payment Successful (Demo)',
      'Verify the service and confirm completion.',
      'Notes (Optional)',
      'Your simulated payment is complete. No real money was charged.',
    ]) {
      expect(english.customerText(label), label);
      expect(tamil.customerText(label), isNot(label));
    }
  });

  testWidgets('Cash completion saves optional notes and remains unpaid', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(buildTestServiceCompletionApp());
    await tester.pumpAndSettle();
    final title = find.text('Service Completion');
    final back = find.byIcon(Icons.arrow_back_rounded);
    final subtitle = find.text('Verify the service and confirm completion.');
    expect(find.byType(NearFixBrand), findsNothing);
    expect(tester.getCenter(title).dx, tester.getCenter(find.byType(Scaffold)).dx);
    expect(tester.getCenter(title).dy, tester.getCenter(back).dy);
    expect(tester.getTopLeft(subtitle).dy, greaterThan(tester.getBottomLeft(title).dy));
    expect(find.byKey(const ValueKey('completion_payment_success')), findsNothing);
    final field = find.byKey(const ValueKey('completion_notes_field'));
    await tester.ensureVisible(field);
    await tester.enterText(field, List.filled(501, 'a').join());
    expect(tester.widget<TextField>(field).controller!.text.length, 500);
    await tester.pump();
    expect(find.text('500/500'), findsOneWidget);
    final confirm = find.byKey(const ValueKey('confirm_completion_button'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    final completedTitle = find.text('Service Completed');
    expect(find.byType(NearFixBrand), findsNothing);
    expect(tester.getCenter(completedTitle).dx, tester.getCenter(find.byType(Scaffold)).dx);
    expect(tester.getCenter(completedTitle).dy, tester.getCenter(back).dy);
    expect(find.text('Service Completed!'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('My Bookings: completed'), findsOneWidget);
    final completed = BookingRepository.getBookingById(testBooking.id)!;
    expect(completed.customerCompletionNotes!.length, 500);
    expect(completed.displayPaymentStatus, 'Unpaid');
    expect(completed.status, BookingStatus.completed);
  });

  testWidgets('Unpaid online selections cannot confirm completion', (tester) async {
    final booking = testBooking.copyWith(selectedPaymentMethod: 'Online Payment');
    BookingRepository.updateBooking(booking);
    await tester.pumpWidget(buildTestServiceCompletionApp(initialBooking: booking));
    await tester.pumpAndSettle();
    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('confirm_completion_disabled_button')),
    );
    expect(button.onPressed, isNull);
    expect(find.byKey(const ValueKey('completion_payment_success')), findsNothing);
  });

  testWidgets('Completed booking cannot be confirmed again', (tester) async {
    final booking = testBooking.copyWith(status: BookingStatus.completed,
        customerCompletionNotes: 'Verified');
    BookingRepository.updateBooking(booking);
    await tester.pumpWidget(buildTestServiceCompletionApp(initialBooking: booking));
    await tester.pumpAndSettle();
    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('confirm_completion_disabled_button')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Verified'), findsOneWidget);
  });
}
