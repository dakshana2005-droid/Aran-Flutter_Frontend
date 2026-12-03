import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/repositories/customer_chat_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_summary_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_chats_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/notifications/models/customer_notification.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final repository = CustomerChatRepository.instance;
  final notifications = CustomerNotificationRepository.instance;
  final composer = find.byKey(const ValueKey('chat_input_field'));
  final send = find.byKey(const ValueKey('chat_send_button'));
  final back = find.byKey(const ValueKey('chat_back_button'));
  final search = find.byKey(const ValueKey('chat_search_field'));
  Finder card(String id) => find.byKey(ValueKey('chat_conversation_$id'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BookingRepository.resetDemoState();
    repository.endSession();
    notifications.resetDemoState();
  });

  AuthSessionService authenticatedCustomerSession() => AuthSessionService(
    secureStorage: SecureStorageService(isWebOverride: true),
    initialState: const AuthSessionState(
      status: AuthStatus.authenticated,
      userId: 'test-user',
      roles: [AranRoles.normalUser],
    ),
  );

  Widget app({
    String initial = AppRoutes.nearfixHomePreview,
    NearFixCustomerLocale? locale,
  }) => ProviderScope(
    child: AranApp(
      routerConfig: createRouter(
        initialLocation: initial,
        authSessionService: authenticatedCustomerSession(),
      ),
      customerLocale: locale,
    ),
  );

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Home opens Chats, filters and sorts threads, and sends local messages only',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(tester, find.text('Chat'));
      expect(find.byType(CustomerChatsScreen), findsOneWidget);
      final sorted = repository.conversations;
      expect(sorted, hasLength(3));
      expect(
        tester.getTopLeft(card(sorted.first.booking.id)).dy,
        lessThan(tester.getTopLeft(card(sorted.last.booking.id)).dy),
      );
      expect(
        tester.getSize(find.byType(ListView)).width,
        lessThanOrEqualTo(540),
      );
      final raviBadge = find.byKey(const ValueKey('chat_unread_NF-88242'));
      expect(raviBadge, findsOneWidget);
      expect(
        find.descendant(of: raviBadge, matching: find.text('1')),
        findsOneWidget,
      );

      await tester.enterText(search, 'painting');
      await tester.pumpAndSettle();
      expect(find.text('Priyantha Painters'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsNothing);
      await tester.enterText(search, 'sample-no-match');
      await tester.pumpAndSettle();
      expect(find.text('No conversations found.'), findsOneWidget);
      await tap(tester, find.byTooltip('Clear search'));
      await tap(tester, find.text('Unread'));
      await tap(tester, card('NF-88242'));
      expect(find.byType(CustomerBookingChatScreen), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Booking ID: NF-88242'), findsOneWidget);
      final initial = repository.conversationForBooking('NF-88242')!.messages;
      expect(initial.single.isSample, isTrue);
      expect(
        notifications.notifications
            .singleWhere((item) => item.messageId == initial.single.id)
            .isRead,
        isTrue,
      );
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      await tester.enterText(composer, '   ');
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      await tester.enterText(composer, '  Local note\nSecond line  ');
      await tap(tester, send);
      final outgoing = find.text('Local note\nSecond line');
      expect(outgoing, findsOneWidget);
      expect(find.textContaining('Not Sent'), findsOneWidget);
      expect(
        tester.getCenter(outgoing).dx,
        greaterThan(tester.getCenter(find.text(initial.single.text)).dx),
      );
      expect(
        repository.conversationForBooking('NF-88242')!.messages,
        hasLength(2),
      );
      expect(tester.widget<IconButton>(send).onPressed, isNull);

      await tap(tester, back);
      expect(find.byType(CustomerChatsScreen), findsOneWidget);
      expect(card('NF-88242'), findsNothing);
      await tap(tester, find.text('All'));
      expect(
        tester.getTopLeft(card('NF-88242')).dy,
        lessThan(tester.getTopLeft(card('NF-88243')).dy),
      );
      expect(find.text('Local note\nSecond line'), findsOneWidget);
      await tap(tester, card('NF-88242'));
      expect(outgoing, findsOneWidget);
      await tap(tester, back);
      notifications.markAllAsRead();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Unread'));
      expect(find.text("You're all caught up."), findsOneWidget);
      await tap(tester, find.byTooltip('Back'));
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'profile, booking and message notifications return to their callers',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const ValueKey('home_menu_button')));
      await tap(
        tester,
        find.byKey(const ValueKey('customer_drawer_item_messages')),
      );
      expect(find.text('Booking Confirmed'), findsNothing);
      await tap(tester, find.text('Ravi AC Service'));
      await tap(tester, find.text('Ravi AC Service'));
      expect(find.byType(ProviderProfileScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(ProviderProfileScreen))).pop();
      await tester.pumpAndSettle();

      await tap(tester, find.byTooltip('Chat options'));
      expect(find.text('View Provider Profile'), findsOneWidget);
      await tap(tester, find.text('View Booking Details'));
      expect(find.byType(BookingSummaryScreen), findsOneWidget);
      expect(
        tester
            .widget<BookingSummaryScreen>(find.byType(BookingSummaryScreen))
            .bookingId,
        'NF-88242',
      );
      Navigator.of(tester.element(find.byType(BookingSummaryScreen))).pop();
      await tester.pumpAndSettle();
      await tap(tester, back);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Booking Confirmed'), findsNothing);
      final message = notifications
          .getNotificationsForFilter(NotificationFilter.messages)
          .singleWhere((item) => item.bookingId == 'NF-88242');
      expect(message.isRead, isTrue);
    },
  );

  testWidgets(
    'attachment selection and cancellation stay local with compact keyboard',
    (tester) async {
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final messenger = tester.binding.defaultBinaryMessenger;
      final fixture = Uri.base
          .resolve('assets/images/nearfix/customer_profile.jpg')
          .toFilePath();
      var calls = 0;
      messenger.setMockMethodCallHandler(picker, (call) async {
        expect(call.method, 'pickImage');
        calls++;
        return calls == 1 ? null : fixture;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        app(initial: '${AppRoutes.bookingChat}?bookingId=NF-88242'),
      );
      await tester.pumpAndSettle();
      final attach = find.byKey(const ValueKey('chat_attach_button'));
      final gallery = find.text('Choose from Gallery');
      final preview = find.text('Local attachment · Not uploaded or sent');
      await tap(tester, attach);
      expect(find.text('Take Photo'), findsOneWidget);
      await tap(tester, gallery);
      expect(preview, findsNothing);
      Future<void> selectGalleryPhoto() async {
        await tap(tester, attach);
        await tester.runAsync(() async {
          await tester.tap(gallery);
          for (var attempt = 0; attempt < 100; attempt++) {
            await tester.pump();
            if (preview.evaluate().isNotEmpty) return;
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
      }

      await selectGalleryPhoto();
      expect(preview, findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, find.byTooltip('Remove attachment'));
      expect(preview, findsNothing);
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      expect(
        repository.conversationForBooking('NF-88242')!.messages,
        hasLength(1),
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await selectGalleryPhoto();
      await tap(tester, send);
      expect(preview, findsNothing);
      final saved = repository.conversationForBooking('NF-88242')!.lastMessage!;
      expect(saved.attachment, isNotEmpty);
      expect(saved.status, CustomerMessageStatus.notSent);
      expect(find.textContaining('Not Sent'), findsOneWidget);
    },
  );

  test('authorization rejects other customers and preview exit clears local history', () {
    final sample = repository.conversationForBooking('NF-88242')!;
    expect(sample.customerId, CustomerChatSession.id);
    expect(
      repository.addLocalMessage(sample, 'Private local draft', null),
      isTrue,
    );
    repository.endSession();
    expect(
      repository.addLocalMessage(sample, 'Stale conversation', null),
      isFalse,
    );
    expect(
      repository.conversationForBooking('NF-88242')!.messages,
      hasLength(1),
    );
    final booking = BookingRepository.getBookingById('NF-88242')!;
    BookingRepository.addBooking(
      booking.copyWith(customerId: 'different-customer'),
    );
    expect(repository.conversationForBooking(booking.id), isNull);
    expect(
      notifications.notifyProviderMessage(
        bookingId: booking.id,
        messageId: 'other-customer-message',
        messageText: 'Private incoming message',
        time: '9:30 AM',
      ),
      isNull,
    );
  });

  testWidgets('empty chats and an invalid booking never show a fallback thread', (
    tester,
  ) async {
    BookingRepository.clear();
    notifications.resetDemoState();
    final router = createRouter(
      initialLocation: AppRoutes.chats,
      authSessionService: authenticatedCustomerSession(),
    );
    await tester.pumpWidget(ProviderScope(child: AranApp(routerConfig: router)));
    await tester.pumpAndSettle();
    expect(find.text('No conversations yet.'), findsOneWidget);
    router.push<void>('${AppRoutes.bookingChat}?bookingId=missing-booking');
    await tester.pumpAndSettle();
    expect(find.text('You are not authorized to access this conversation.'), findsOneWidget);
    expect(composer, findsNothing);
    expect(find.byKey(const ValueKey('chat_booking_card')), findsNothing);
  });

  testWidgets('Tamil search works and original messages remain unchanged', (
    tester,
  ) async {
    final locale = NearFixCustomerLocale();
    addTearDown(locale.dispose);
    await locale.save(const Locale('ta'));
    await tester.pumpWidget(app(initial: AppRoutes.chats, locale: locale));
    await tester.pumpAndSettle();
    expect(find.text('அரட்டைகள்'), findsOneWidget);
    await tester.enterText(search, 'வண்ணம் பூசுதல்');
    await tester.pumpAndSettle();
    expect(find.text('Priyantha Painters'), findsOneWidget);
    expect(find.text('Ravi AC Service'), findsNothing);
    expect(
      find.text('I have sent the updated quotation. Please check it.'),
      findsOneWidget,
    );
  });
}
