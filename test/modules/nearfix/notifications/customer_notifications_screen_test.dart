import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/notifications/models/customer_notification.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/notifications/screens/customer_notifications_screen.dart';

void main() {
  setUp(() {
    BookingRepository.resetDemoState();
    CustomerNotificationRepository.instance.resetDemoState();
  });

  tearDown(() {
    CustomerNotificationRepository.instance.resetDemoState();
  });

  Widget buildTestableApp({
    Widget? home,
    String initialLocation = AppRoutes.nearfixHome,
  }) {
    return ProviderScope(
      child: home != null
          ? MaterialApp(home: home)
          : AranApp(
              routerConfig: createRouter(
                initialLocation: initialLocation,
                authSessionService: AuthSessionService(
                  secureStorage: SecureStorageService(isWebOverride: true),
                  initialState: const AuthSessionState(
                    status: AuthStatus.authenticated,
                    userId: 'test-user',
                    roles: [AranRoles.normalUser],
                  ),
                ),
              ),
            ),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('NearFix Customer Notifications Screen Widget Tests', () {
    testWidgets(
        'Header: Renders Back button, "Notifications" title, and "Mark All Read" action',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Mark All Read'), findsOneWidget);
    });

    testWidgets(
        'Filters: Renders all five category tabs (All, Bookings, Updates, Reminders, Messages)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Updates'), findsOneWidget);
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
    });

    testWidgets(
        'Cards: Renders sample notifications grouped under TODAY and YESTERDAY',
        (WidgetTester tester) async {
      configureViewport(tester);

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      // Date headers
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('YESTERDAY'), findsOneWidget);

      // 5 sample notifications
      expect(find.text('Booking Confirmed'), findsOneWidget);
      expect(
        find.text(
            'Plumbing service booking #NF-8821 confirmed with Jagath Perera.'),
        findsOneWidget,
      );
      expect(find.text('10:20 AM'), findsOneWidget);

      expect(find.text('Provider En Route'), findsOneWidget);
      expect(
        find.text(
            'Rajesh (AC Specialist) is on the way to your location. 15 min ETA.'),
        findsOneWidget,
      );
      expect(find.text('09:45 AM'), findsOneWidget);

      expect(find.text('Service Reminder'), findsOneWidget);
      expect(
        find.text(
            'Electrical maintenance inspection tomorrow at 10:00 AM.'),
        findsOneWidget,
      );
      expect(find.text('08:30 AM'), findsOneWidget);

      expect(find.text('Provider Update'), findsOneWidget);
      expect(
        find.text(
            'Plumbing inspection report uploaded. Tap to view summary.'),
        findsOneWidget,
      );
      expect(find.text('6:15 PM'), findsOneWidget);

      expect(find.text('Special Offer'), findsOneWidget);
      expect(
        find.text(
            'Get 20% off on home appliance repair services this weekend!'),
        findsOneWidget,
      );
      expect(find.text('2:40 PM'), findsOneWidget);
    });

    testWidgets('Filtering: Bookings, Updates, and Reminders filter correctly',
        (WidgetTester tester) async {
      configureViewport(tester);
      configureViewport(tester);

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      // 1. Filter: Bookings
      await tester.tap(find.byKey(const ValueKey('filter_bookings')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed'), findsOneWidget);
      expect(find.text('Provider En Route'), findsOneWidget);
      expect(find.text('Service Reminder'), findsNothing);
      expect(find.text('Provider Update'), findsNothing);
      expect(find.text('Special Offer'), findsNothing);

      // 2. Filter: Updates
      await tester.tap(find.byKey(const ValueKey('filter_updates')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed'), findsNothing);
      expect(find.text('Provider En Route'), findsOneWidget);
      expect(find.text('Provider Update'), findsOneWidget);
      expect(find.text('Special Offer'), findsOneWidget);
      expect(find.text('Service Reminder'), findsNothing);

      // 3. Filter: Reminders
      await tester.tap(find.byKey(const ValueKey('filter_reminders')));
      await tester.pumpAndSettle();

      expect(find.text('Service Reminder'), findsOneWidget);
      expect(find.text('Booking Confirmed'), findsNothing);
      expect(find.text('Provider En Route'), findsNothing);
      expect(find.text('Provider Update'), findsNothing);
      expect(find.text('Special Offer'), findsNothing);

      // 4. Return to All
      await tester.tap(find.byKey(const ValueKey('filter_all')));
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed'), findsOneWidget);
      expect(find.text('Special Offer'), findsOneWidget);
    });

    testWidgets(
        'Read Status: Tapping an individual notification marks it as read',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      // Initially, unread dot is present for Booking Confirmed
      expect(
        find.byKey(const ValueKey('unread_dot_notif_booking_confirmed')),
        findsOneWidget,
      );
      expect(CustomerNotificationRepository.instance.unreadCount, equals(8));

      // Tap card
      await tester.tap(find.text('Booking Confirmed'));
      await tester.pumpAndSettle();

      // Unread dot is now gone for this notification
      expect(
        find.byKey(const ValueKey('unread_dot_notif_booking_confirmed')),
        findsNothing,
      );
      expect(CustomerNotificationRepository.instance.unreadCount, equals(7));
    });

    testWidgets(
        'Mark All Read: Marks all notifications as read and shows "All caught up!" banner',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      expect(CustomerNotificationRepository.instance.unreadCount, equals(8));
      expect(find.text('All caught up!'), findsNothing);

      // Tap Mark All Read
      await tester.tap(find.text('Mark All Read'));
      await tester.pumpAndSettle();

      // All unread dots gone
      expect(
        find.byKey(const ValueKey('unread_dot_notif_booking_confirmed')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('unread_dot_notif_provider_en_route')),
        findsNothing,
      );
      expect(CustomerNotificationRepository.instance.unreadCount, equals(0));

      // "All caught up!" banner is now displayed
      expect(find.text('All caught up!'), findsOneWidget);
      expect(
        find.text('No unread notifications at this time.'),
        findsOneWidget,
      );
    });

    testWidgets('Empty State: Displays when no notifications match filter',
        (WidgetTester tester) async {
      // Set empty list in repository
      CustomerNotificationRepository.instance.setNotifications([]);

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Notifications'), findsOneWidget);
      expect(
        find.text('You have no notifications matching this filter right now.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Navigation: Notification Bell on Home Screen navigates to Notifications Screen',
        (WidgetTester tester) async {
      configureViewport(tester);
      await tester.pumpWidget(buildTestableApp());
      await tester.pumpAndSettle();

      // Verify we are on NearfixHomeScreen
      expect(find.byType(NearfixHomeScreen), findsOneWidget);

      // Tap Notification Bell in HomeHeader
      final bellButton = find.byTooltip('Notifications');
      expect(bellButton, findsOneWidget);
      await tester.tap(bellButton);
      await tester.pumpAndSettle();

      // CustomerNotificationsScreen should now be open
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);

      // Tap Back button to return to Home Screen
      final backButton = find.byTooltip('Back');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Back on Home Screen, home state preserved
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
      expect(find.byType(CustomerNotificationsScreen), findsNothing);
    });

    testWidgets(
        'Unread Count Badge: Home Screen bell updates badge reactively',
        (WidgetTester tester) async {
      configureViewport(tester);
      await tester.pumpWidget(buildTestableApp());
      await tester.pumpAndSettle();

      // Five existing alerts plus three demo message notifications.
      expect(
        find.byKey(const ValueKey('home_notification_badge')),
        findsOneWidget,
      );
      expect(find.text('8'), findsOneWidget);

      // Open Notifications Screen
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();

      // Tap Mark All Read
      await tester.tap(find.text('Mark All Read'));
      await tester.pumpAndSettle();

      // Back to Home
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Badge is now gone on Home Screen bell
      expect(
        find.byKey(const ValueKey('home_notification_badge')),
        findsNothing,
      );
    });

    testWidgets('Demo messages appear in All and open their matching chats', (
      tester,
    ) async {
      configureViewport(tester);
      final repository = CustomerNotificationRepository.instance;
      final messages = repository.getNotificationsForFilter(
        NotificationFilter.messages,
      );
      expect(
        messages.map((message) => (message.title, message.description, message.time)),
        [
          ('Ravi AC Service', 'Hi! I will arrive at your location by 10:30 AM.', '9:45 AM'),
          ('Priyantha Painters', 'I have sent the updated quotation. Please check it.', '9:20 AM'),
          ('Kandy Cool Tech', 'Can you confirm your service address?', '8:30 AM'),
        ],
      );

      await tester.pumpWidget(buildTestableApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Demo message'), findsNWidgets(3));

      await tester.tap(find.byKey(const ValueKey('filter_messages')));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsNWidgets(3));
      expect(find.text('Booking Confirmed'), findsNothing);

      for (final message in messages) {
        final unreadDot = find.byKey(ValueKey('unread_dot_${message.id}'));
        expect(unreadDot, findsOneWidget);
        expect(find.text(message.time), findsOneWidget);
        await tester.tap(find.text(message.title));
        await tester.pumpAndSettle();
        final chat = tester.widget<CustomerBookingChatScreen>(
          find.byType(CustomerBookingChatScreen),
        );
        expect(chat.booking?.id ?? chat.bookingId, message.bookingId);
        expect(find.text(message.description), findsOneWidget);
        expect(find.text('Demo message · ${message.time}'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('chat_back_button')));
        await tester.pumpAndSettle();
        expect(unreadDot, findsNothing);
      }

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home_notification_badge')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Demo message'), findsNWidgets(3));
      expect(repository.unreadCount, 5);
    });

    testWidgets('Messages fits a compact viewport and has a true empty state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = CustomerNotificationRepository.instance;
      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();
      final messagesFilter = find.byKey(const ValueKey('filter_messages'));
      await tester.ensureVisible(messagesFilter);
      await tester.tap(messagesFilter);
      await tester.pumpAndSettle();
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Booking Confirmed'), findsNothing);
      expect(tester.takeException(), isNull);

      repository.setNotifications(
        repository.notifications.where((notification) =>
            !notification.matchesFilter(NotificationFilter.messages)).toList(),
      );
      await tester.pumpAndSettle();
      expect(find.text('No Notifications'), findsOneWidget);
      expect(repository.notifications, isNotEmpty);
    });

    testWidgets(
        'Messages Filter: Shows generated chat message notifications and hides non-chat items',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Generate a provider chat message notification
      final notif = CustomerNotificationRepository.instance
          .notifyProviderMessage(
        bookingId: 'NF-88242',
        messageId: 'msg_test_001',
        messageText: 'I have arrived at your building entrance.',
        time: '10:45 AM',
        providerName: 'Jagath Perera',
      );
      expect(notif, isNotNull);

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      // Under "All", the message notification is visible
      expect(find.text('Jagath Perera'), findsOneWidget);
      expect(
        find.text('I have arrived at your building entrance.'),
        findsOneWidget,
      );

      // Tap "Messages" filter
      await tester.tap(find.byKey(const ValueKey('filter_messages')));
      await tester.pumpAndSettle();

      // Message notification is shown
      expect(find.text('Jagath Perera'), findsOneWidget);
      expect(
        find.text('I have arrived at your building entrance.'),
        findsOneWidget,
      );
      expect(find.text('10:45 AM'), findsOneWidget);

      // Non-chat notifications are filtered out
      expect(find.text('Booking Confirmed'), findsNothing);
      expect(find.text('Service Reminder'), findsNothing);
      expect(find.text('Special Offer'), findsNothing);
    });

    testWidgets(
        'Duplicate Prevention: Does not create duplicate notifications for same messageId',
        (WidgetTester tester) async {
      final initialCount =
          CustomerNotificationRepository.instance.unreadCount;

      final first = CustomerNotificationRepository.instance
          .notifyProviderMessage(
        bookingId: 'NF-88242',
        messageId: 'msg_dup_test',
        messageText: 'First dispatch of this message.',
        time: '11:00 AM',
        providerName: 'Jagath Perera',
      );
      expect(first, isNotNull);
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(initialCount + 1),
      );

      // Attempt second dispatch with same messageId
      final second = CustomerNotificationRepository.instance
          .notifyProviderMessage(
        bookingId: 'NF-88242',
        messageId: 'msg_dup_test',
        messageText: 'Duplicate dispatch of this message.',
        time: '11:00 AM',
        providerName: 'Jagath Perera',
      );
      expect(second, isNull);
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(initialCount + 1),
      );
    });

    testWidgets(
        'Authorization Guard: Rejects notification and prevents access when provider is unauthorized',
        (WidgetTester tester) async {
      // Create a booking with isContactAuthorized: false
      final unauthorizedBooking = BookingModel(
        id: 'NF-UNAUTH-01',
        providerId: 'unauth_provider',
        providerName: 'Unauthorized Provider',
        providerAvatar: 'assets/images/nearfix/provider_avatar.png',
        serviceNames: const ['AC Repair'],
        category: 'AC Repair',
        location: 'Colombo 03',
        locationLabel: 'Office',
        scheduledDate: DateTime.now(),
        timeSlot: '2:00 PM – 4:00 PM',
        status: BookingStatus.cancelled,
        createdAt: DateTime.now(),
        estimatedTotal: 3500,
        isContactAuthorized: false,
      );
      BookingRepository.addBooking(unauthorizedBooking);

      // Attempt to notify message from unauthorized booking
      final result = CustomerNotificationRepository.instance
          .notifyProviderMessage(
        bookingId: 'NF-UNAUTH-01',
        messageId: 'msg_unauth_01',
        messageText: 'Unauthorized message attempt.',
        time: '11:15 AM',
        providerName: 'Unauthorized Provider',
      );
      expect(result, isNull);
      expect(
        CustomerNotificationRepository.instance.notifyProviderMessage(
          bookingId: 'missing-booking',
          messageId: 'msg_missing_booking',
          messageText: 'This message has no valid conversation.',
          time: '11:15 AM',
        ),
        isNull,
      );

      // If a message notification directly exists for an unauthorized booking,
      // tapping it shows an authorization warning SnackBar and does not open chat.
      final directNotif = CustomerNotification(
        id: 'notif_direct_unauth',
        title: 'Unauthorized Provider',
        description: 'Attempted unauthorized chat text.',
        time: '11:20 AM',
        dateGroup: NotificationDateGroup.today,
        primaryCategory: NotificationFilter.messages,
        applicableCategories: const {NotificationFilter.messages},
        isRead: false,
        icon: Icons.chat_bubble_outline_rounded,
        iconColor: const Color(0xFFFE5800),
        iconBackgroundColor: const Color(0xFFFFEDD5),
        bookingId: 'NF-UNAUTH-01',
        conversationId: 'NF-UNAUTH-01',
        messageId: 'msg_unauth_02',
        targetRoute: '/nearfix/bookings/chat',
      );
      CustomerNotificationRepository.instance
          .setNotifications([directNotif]);

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unauthorized Provider'));
      await tester.pumpAndSettle();

      // Verify authorization warning SnackBar is displayed
      expect(
        find.text('You are not authorized to access this conversation.'),
        findsOneWidget,
      );
      // Chat screen must not be opened
      expect(find.byType(CustomerBookingChatScreen), findsNothing);
    });

    testWidgets(
        'Navigation & Sync: Tapping message notification navigates to CustomerBookingChatScreen and synchronizes read status',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Authorized booking NF-88242 exists in BookingRepository seed
      final notif = CustomerNotificationRepository.instance
          .notifyProviderMessage(
        bookingId: 'NF-88242',
        messageId: 'msg_nav_sync_01',
        messageText: 'Hello! Please let me know your apartment number.',
        time: '11:30 AM',
        providerName: 'Jagath Perera',
      );
      expect(notif, isNotNull);
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(9), // 8 initial + 1 new message
      );

      await tester.pumpWidget(
        buildTestableApp(home: const CustomerNotificationsScreen()),
      );
      await tester.pumpAndSettle();

      // Tap on the chat message notification
      await tester.tap(find.text('Jagath Perera'));
      await tester.pumpAndSettle();

      // Navigated to CustomerBookingChatScreen
      expect(find.byType(CustomerBookingChatScreen), findsOneWidget);

      // Unread count decremented and notification marked as read
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(7),
      );
    });

    testWidgets(
        'Chat Screen Sync: Opening CustomerBookingChatScreen automatically marks conversation notifications as read',
        (WidgetTester tester) async {
      configureViewport(tester);

      // Generate unread message notification for NF-88242
      CustomerNotificationRepository.instance.notifyProviderMessage(
        bookingId: 'NF-88242',
        messageId: 'msg_chat_auto_read',
        messageText: 'On my way!',
        time: '11:45 AM',
      );
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(9),
      );

      // Open CustomerBookingChatScreen directly
      await tester.pumpWidget(
        buildTestableApp(
          home: const CustomerBookingChatScreen(bookingId: 'NF-88242'),
        ),
      );
      await tester.pumpAndSettle();

      // Message notifications for NF-88242 are automatically synchronized to read
      expect(
        CustomerNotificationRepository.instance.unreadCount,
        equals(7),
      );
    });
  });
}
