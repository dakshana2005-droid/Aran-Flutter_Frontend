import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/job_details_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';
import 'package:aran/modules/nearfix/quotations/screens/prepare_quote_screen.dart';
import 'package:aran/modules/nearfix/quotations/screens/quote_details_screen.dart';
import 'package:aran/modules/nearfix/providers/repositories/transport_fee_repository.dart';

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
    TransportFeeRepository.reset();
    NearFixLocaleNotifier.reset();
    NewRequestsScreen.resetDemoState();
  });

  group('Quotation Approval - PrepareQuoteScreen Widget Tests', () {
    testWidgets('1. Submitting quote transitions quote to awaitingApproval and leaves booking unapproved',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first;
      // Pre-confirm booking to ensure linked booking exists
      final booking = BookingRepository.confirmRequestBooking(request);
      expect(booking.isQuoteApproved, isFalse);

      await tester.pumpWidget(
        _buildTestApp(
          child: PrepareQuoteScreen(
            requestId: request.effectiveId,
            request: request,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send Quote');
      expect(sendBtn, findsOneWidget);
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Check draft status in store
      final draft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(draft, isNotNull);
      expect(draft!.quoteStatus, equals(DemoQuoteStatus.awaitingApproval));
      expect(draft.isSent, isTrue);

      // Check booking is still unapproved
      final updatedBooking = BookingRepository.getBookingById(booking.id);
      expect(updatedBooking, isNotNull);
      expect(updatedBooking!.isQuoteApproved, isFalse);
    });

    testWidgets('2. Attempting to resubmit already approved quote displays error snackbar and blocks overwrite',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first;
      BookingRepository.confirmRequestBooking(request);

      // Simulate prior approved quote
      final approvedDraft = DemoQuoteDraft(
        requestId: request.effectiveId,
        serviceTitle: request.title,
        items: const [
          DemoQuoteItem(
            id: 'original_item',
            category: 'Labour',
            description: 'Original Labour',
            amount: 5000,
          ),
        ],
        total: 5000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.approved,
      );
      DemoQuoteStore.saveDraft(approvedDraft);

      await tester.pumpWidget(
        _buildTestApp(
          child: PrepareQuoteScreen(
            requestId: request.effectiveId,
            request: request,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send Quote');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Error SnackBar must be displayed
      expect(
        find.text('Cannot modify quote: This quotation has already been approved by the customer.'),
        findsOneWidget,
      );

      // Draft must not be overwritten
      final draft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(draft!.total, 5000);
      expect(draft.quoteStatus, equals(DemoQuoteStatus.approved));
    });

    testWidgets('2b. Attempting to resubmit pending quote displays error snackbar and blocks overwrite',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first;
      BookingRepository.confirmRequestBooking(request);

      // Existing pending sent draft
      final pendingDraft = DemoQuoteDraft(
        requestId: request.effectiveId,
        serviceTitle: request.title,
        items: const [
          DemoQuoteItem(
            id: 'orig',
            category: 'Labour',
            description: 'Original',
            amount: 3000,
          ),
        ],
        total: 3000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(pendingDraft);

      await tester.pumpWidget(
        _buildTestApp(
          child: PrepareQuoteScreen(
            requestId: request.effectiveId,
            request: request,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send Quote');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Cannot modify quote: Quotation has already been submitted and is awaiting approval.'),
        findsOneWidget,
      );

      final draft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(draft!.total, 3000);
      expect(draft.quoteStatus, equals(DemoQuoteStatus.awaitingApproval));
    });

    testWidgets('2c. Attempting to resubmit rejected quote displays error snackbar and blocks overwrite',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first;
      BookingRepository.confirmRequestBooking(request);

      final rejectedDraft = DemoQuoteDraft(
        requestId: request.effectiveId,
        serviceTitle: request.title,
        items: const [
          DemoQuoteItem(
            id: 'orig',
            category: 'Labour',
            description: 'Original',
            amount: 4000,
          ),
        ],
        total: 4000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.rejected,
      );
      DemoQuoteStore.saveDraft(rejectedDraft);

      await tester.pumpWidget(
        _buildTestApp(
          child: PrepareQuoteScreen(
            requestId: request.effectiveId,
            request: request,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send Quote');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Cannot modify quote: This quotation was declined by the customer.'),
        findsOneWidget,
      );

      final draft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(draft!.total, 4000);
      expect(draft.quoteStatus, equals(DemoQuoteStatus.rejected));
    });
  });

  group('Quotation Approval - JobDetailsScreen Widget Tests', () {
    testWidgets('3. New request before confirmation keeps customer location locked',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // New request before acceptance
      final request = NewRequestsScreen.mockRequests.first;

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Location is locked before booking acceptance and confirmation
      expect(find.byKey(const Key('customer_location_locked_card')), findsOneWidget);
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.text('Get Directions'), findsNothing);
    });

    testWidgets('3b. Confirmed active booking displays customer location while quotation approval remains separate',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first.copyWith(
        isAccepted: true,
      );
      final booking = BookingRepository.confirmRequestBooking(request);

      // Save draft awaiting approval
      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 3500,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Status banner shows Awaiting Customer Approval
      expect(find.text('Awaiting Customer Approval'), findsOneWidget);

      // Location is accessible to the assigned provider for confirmed active booking, without Get Directions
      expect(find.text('Customer Location'), findsOneWidget);
      expect(find.text('Get Directions'), findsNothing);

      // Quotation approval status remains separate and unapproved
      expect(BookingRepository.getBookingById(booking.id)!.isQuoteApproved, isFalse);
    });

    testWidgets('4. Approved quotation unlocks customer location and shows Quote Approved banner',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first.copyWith(
        isAccepted: true,
      );
      final booking = BookingRepository.confirmRequestBooking(request);

      // Save draft and approve
      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 4200,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);
      BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: 4200);

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Status banner shows Quote Approved
      expect(find.text('Quote Approved'), findsOneWidget);
      expect(find.textContaining('Simulated customer approval'), findsOneWidget);

      // Location is unlocked: Customer Location shown without Get Directions
      expect(find.text('Customer Location'), findsOneWidget);
      expect(find.text('Get Directions'), findsNothing);
    });

    testWidgets('5. Declined quotation keeps location locked and shows Quotation Declined banner',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final request = NewRequestsScreen.mockRequests.first.copyWith(
        isAccepted: true,
      );
      final booking = BookingRepository.confirmRequestBooking(request);

      // Save draft and reject
      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 4200,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);
      BookingRepository.simulateQuoteRejection(booking.id, rejectionReason: 'Declined by customer');

      await tester.pumpWidget(
        _buildTestApp(
          child: JobDetailsScreen(
            request: request,
            booking: booking,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Status banner shows Quotation Declined
      expect(find.text('Quotation Declined'), findsOneWidget);
      expect(find.text('The customer declined this quotation. Work cannot proceed.'), findsOneWidget);

      // Location remains locked
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.text('Get Directions'), findsNothing);
    });
  });

  group('Quotation Approval - QuoteDetailsScreen Widget Tests', () {
    testWidgets('6. Displays Awaiting Customer Approval banner when quoteStatus is awaitingApproval',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = DemoQuoteDraft(
        requestId: 'req_details_awaiting',
        serviceTitle: 'Pipe Repair',
        items: const [
          DemoQuoteItem(
            id: 'item_1',
            category: 'Labour',
            description: 'Plumbing Labour',
            amount: 2500,
          ),
        ],
        total: 2500,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: QuoteDetailsScreen(
            requestId: draft.requestId,
            quote: draft,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Awaiting Customer Approval'), findsOneWidget);
      expect(find.text('The customer must approve this quote before work starts.'), findsOneWidget);
    });

    testWidgets('7. Displays Quote Approved banner when quoteStatus is approved',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = DemoQuoteDraft(
        requestId: 'req_details_approved',
        serviceTitle: 'Electrical Wiring',
        items: const [
          DemoQuoteItem(
            id: 'item_1',
            category: 'Labour',
            description: 'Wiring Labour',
            amount: 4000,
          ),
        ],
        total: 4000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.approved,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: QuoteDetailsScreen(
            requestId: draft.requestId,
            quote: draft,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quote Approved'), findsOneWidget);
      expect(find.text('Simulated customer approval. You may now proceed with the service.'), findsOneWidget);
    });

    testWidgets('8. Displays Quotation Declined banner when quoteStatus is rejected',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = DemoQuoteDraft(
        requestId: 'req_details_declined',
        serviceTitle: 'Roof Repair',
        items: const [
          DemoQuoteItem(
            id: 'item_1',
            category: 'Labour',
            description: 'Roofing Labour',
            amount: 15000,
          ),
        ],
        total: 15000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.rejected,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: QuoteDetailsScreen(
            requestId: draft.requestId,
            quote: draft,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quotation Declined'), findsOneWidget);
      expect(find.text('The customer declined this quote.'), findsOneWidget);
    });
  });
}
