import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';

Widget _buildTestApp({
  required Widget child,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      NearFixLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: NearFixLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    LocalBookingStorage.clear();
    BookingRepository.resetDemoState();
    DemoQuoteStore.clear();
    NearFixLocaleNotifier.reset();
    NewRequestsScreen.resetDemoState();
  });

  group('Job Details Screen - Before Booking Confirmation Tests', () {
    testWidgets(
        'Exact customer location is locked before booking confirmation (Quote Not Sent)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Initial request just accepted (quote not sent)
      final request = NewRequestsScreen.mockRequests.first.copyWith(
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(request: request),
        ),
      );
      await tester.pumpAndSettle();

      // Heading and Banner
      expect(find.text('Job Details'), findsOneWidget);
      expect(find.text('Request Accepted'), findsOneWidget);

      // Approximate Service Area is displayed
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.textContaining('Colombo, Sri Lanka'), findsOneWidget);

      // Customer Note is displayed
      expect(find.text('Customer Note'), findsOneWidget);

      // Lock icon and locked message are displayed below Customer Note
      expect(find.byKey(const Key('customer_location_locked_card')), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsWidgets);
      expect(
        find.text('Customer location will be available after booking confirmation.'),
        findsOneWidget,
      );

      // Exact details are NOT exposed before confirmation
      expect(find.byKey(const Key('customer_location_map_preview')), findsNothing);
      expect(find.byKey(const Key('customer_full_address')), findsNothing);
      expect(find.byKey(const Key('get_directions_button')), findsNothing);
      expect(find.byKey(const Key('contact_customer_button')), findsNothing);
    });

    testWidgets(
        'Exact customer location remains locked when Quote is Sent but Awaiting Customer Approval',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first.copyWith(
        isAccepted: true,
      );

      // Save a quote draft that has been sent but awaiting approval
      DemoQuoteStore.saveDraft(
        DemoQuoteDraft(
          requestId: request.effectiveId,
          serviceTitle: request.title,
          items: const [
            DemoQuoteItem(
              id: '1',
              category: 'Labour',
              description: 'Fix leak',
              amount: 2500,
            ),
          ],
          total: 2500,
          savedAt: DateTime.now(),
          isSent: true,
          status: 'Awaiting Customer Approval',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(request: request),
        ),
      );
      await tester.pumpAndSettle();

      // Quote status is Awaiting Customer Approval
      expect(find.text('Awaiting Customer Approval'), findsOneWidget);

      // Exact location remains locked
      expect(find.byKey(const Key('customer_location_locked_card')), findsOneWidget);
      expect(
        find.text('Customer location will be available after booking confirmation.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('customer_full_address')), findsNothing);
    });
  });

  group('Job Details Screen - After Booking Confirmation Tests', () {
    testWidgets(
        'Customer Location card is displayed with full address, landmark, map, and actions after confirmation',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Use a confirmed demo booking from repository (NF-88242 AC Service)
      final booking = BookingRepository.getBookingById('NF-88242')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description: 'AC Service confirmed demo appointment.',
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Locked card is NOT displayed
      expect(find.byKey(const Key('customer_location_locked_card')), findsNothing);

      // Customer Location card is displayed
      expect(find.byKey(const Key('customer_location_card')), findsOneWidget);
      expect(find.text('Customer Location'), findsOneWidget);

      // Map preview with marker
      expect(find.byKey(const Key('customer_location_map_preview')), findsOneWidget);

      // Full Service Address
      expect(find.byKey(const Key('customer_full_address')), findsOneWidget);
      expect(
        find.text('No. 45/2, Galle Road, Colombo 03, Sri Lanka'),
        findsOneWidget,
      );

      // Landmark
      expect(find.byKey(const Key('customer_landmark')), findsOneWidget);
      expect(find.textContaining('Opposite Liberty Plaza'), findsOneWidget);

      // Action buttons: Get Directions and Contact Customer
      expect(find.byKey(const Key('get_directions_button')), findsOneWidget);
      expect(find.byKey(const Key('contact_customer_button')), findsOneWidget);
      expect(find.text('Get Directions'), findsOneWidget);
      expect(find.text('Contact Customer'), findsOneWidget);
    });

    testWidgets('Tapping Get Directions triggers directions handler gracefully',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final booking = BookingRepository.getBookingById('NF-88242')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description: 'AC Service confirmed demo appointment.',
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final directionsBtn = find.byKey(const Key('get_directions_button'));
      expect(directionsBtn, findsOneWidget);

      // Tap Get Directions - handles without crash
      await tester.tap(directionsBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('Tapping Contact Customer opens contact modal with phone and call button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final booking = BookingRepository.getBookingById('NF-88242')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description: 'AC Service confirmed demo appointment.',
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final contactBtn = find.byKey(const Key('contact_customer_button'));
      expect(contactBtn, findsOneWidget);

      // Tap Contact Customer
      await tester.tap(contactBtn);
      await tester.pumpAndSettle();

      // Bottom sheet displays customer name and phone
      expect(find.byKey(const Key('customer_phone_display')), findsOneWidget);
      expect(find.text('+94 77 123 4567'), findsOneWidget);
      expect(find.byKey(const Key('call_customer_phone_button')), findsOneWidget);
      expect(find.text('Call +94 77 123 4567'), findsOneWidget);
    });
  });

  group('Job Details Screen - Privacy & Authorization Tests', () {
    testWidgets('Unauthorized provider cannot access private location or contact information',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final booking = BookingRepository.getBookingById('NF-88242')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description: 'AC Service confirmed demo appointment.',
        isAccepted: true,
      );

      // Open with isAuthorizedProvider: false
      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
            isAuthorizedProvider: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unauthorized card is displayed
      expect(find.byKey(const Key('customer_location_unauthorized_card')), findsOneWidget);
      expect(
        find.text('Unauthorized: You are not the assigned provider for this booking.'),
        findsOneWidget,
      );

      // Private location and actions are NOT exposed
      expect(find.byKey(const Key('customer_full_address')), findsNothing);
      expect(find.byKey(const Key('customer_location_map_preview')), findsNothing);
      expect(find.byKey(const Key('get_directions_button')), findsNothing);
      expect(find.byKey(const Key('contact_customer_button')), findsNothing);
    });

    testWidgets('Cancelled booking restricts access to customer location',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // NF-50192 is a cancelled demo booking
      final booking = BookingRepository.getBookingById('NF-50192')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Cancelled',
        badgeBg: const Color(0xFFFEF2F2),
        badgeColor: const Color(0xFFDC2626),
        location: booking.location,
        time: booking.timeSlot,
        description: 'Cancelled demo appointment.',
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cancelled restriction card is displayed
      expect(find.byKey(const Key('customer_location_cancelled_card')), findsOneWidget);
      expect(
        find.text('Access restricted: This service booking has been cancelled.'),
        findsOneWidget,
      );

      // Exact location details are NOT accessible
      expect(find.byKey(const Key('customer_full_address')), findsNothing);
      expect(find.byKey(const Key('get_directions_button')), findsNothing);
      expect(find.byKey(const Key('contact_customer_button')), findsNothing);
    });

    testWidgets('Handles missing coordinates and missing full address gracefully',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Create a confirmed booking with null coordinates and null fullAddress
      final booking = BookingModel(
        id: 'NF-TEST-NO-LOC',
        providerId: 'ravi_ac_01',
        providerName: 'NearFix Provider',
        providerAvatar: '',
        serviceNames: const ['AC Service'],
        category: 'AC Repair',
        location: '',
        locationLabel: 'Home',
        scheduledDate: DateTime.now(),
        timeSlot: 'Today; 10:00 AM',
        status: BookingStatus.confirmed,
        createdAt: DateTime.now(),
        estimatedTotal: 3000,
        isQuoteApproved: true,
        isWorkFinished: false,
        fullAddress: '',
        latitude: null,
        longitude: null,
      );

      final request = DemoRequest(
        id: booking.id,
        title: 'AC Service',
        service: 'AC Repair',
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: '',
        time: 'Today; 10:00 AM',
        description: 'No loc description',
        isAccepted: true,
        fullAddress: '',
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final directionsBtn = find.byKey(const Key('get_directions_button'));
      expect(directionsBtn, findsOneWidget);

      await tester.tap(directionsBtn);
      await tester.pump();

      // Graceful error feedback snackbar is displayed
      expect(
        find.text('Customer service location details unavailable.'),
        findsOneWidget,
      );
    });
  });

  group('Job Details Screen - Localization Tests', () {
    testWidgets('Tamil localization displays all location and action strings without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      NearFixLocaleNotifier.setLocale(const Locale('ta'));

      final booking = BookingRepository.getBookingById('NF-88242')!;
      final request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.first,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFFFF3E6),
        badgeColor: const Color(0xFFEA580C),
        location: booking.location,
        time: booking.timeSlot,
        description: 'AC Service appointment.',
        isAccepted: true,
      );

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('ta'),
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Customer Location in Tamil
      expect(find.text('வாடிக்கையாளர் இடம்'), findsOneWidget);

      // Full address label in Tamil
      expect(find.text('முழு சேவை முகவரி'), findsOneWidget);

      // Landmark label in Tamil
      expect(find.textContaining('அடையாளக் குறி'), findsOneWidget);

      // Get Directions in Tamil
      expect(find.text('திசைகளைப் பெறுங்கள்'), findsOneWidget);

      // Contact Customer in Tamil
      expect(find.text('வாடிக்கையாளரைத் தொடர்புகொள்ளவும்'), findsOneWidget);
    });

    testWidgets(
        'Get Directions destination prioritizes verified authorized service address to match displayed address',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      String? launchedUrl;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'launch') {
            launchedUrl = (methodCall.arguments as Map<dynamic, dynamic>)['url'] as String?;
            return true;
          }
          if (methodCall.method == 'canLaunch') {
            return true;
          }
          return null;
        },
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          null,
        );
      });

      // Tap Repair request with specific address and conflicting demo coordinates
      final tapRequest = NewRequestsScreen.mockRequests.firstWhere(
        (r) => r.title == 'Tap Repair',
      );

      final booking = BookingRepository.confirmRequestBooking(tapRequest);

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: tapRequest,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Displayed address matches Tap Repair address
      const expectedAddress = 'No. 12, Duplication Road, Kollupitiya, Colombo 03, Sri Lanka';
      expect(
        find.text(expectedAddress),
        findsOneWidget,
      );

      final directionsBtn = find.byKey(const Key('get_directions_button'));
      expect(directionsBtn, findsOneWidget);

      // Tap Get Directions and capture the launched URL
      await tester.tap(directionsBtn);
      await tester.pumpAndSettle();

      expect(launchedUrl, isNotNull);
      final launchedUri = Uri.parse(launchedUrl!);

      // Assert destination query parameter matches the displayed full address
      final destinationParam = launchedUri.queryParameters['destination'];
      expect(destinationParam, equals(expectedAddress));

      // Assert destination does NOT use the conflicting demo coordinates (6.9034, 79.8541)
      expect(destinationParam, isNot(contains('6.9034')));
      expect(destinationParam, isNot(contains('79.8541')));
    });
  });
}
