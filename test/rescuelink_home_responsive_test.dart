import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_notification_repository.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/rescuelink_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueProfileRepository.instance.reset();
    RescueNotificationRepository.instance.reset();
  });

  const List<double> mobileWidths = [320.0, 360.0, 393.0, 414.0, 480.0];

  for (final width in mobileWidths) {
    testWidgets(
      'RescueLinkHomeScreen responsive layout at width ${width}px in English with zero overflow',
      (WidgetTester tester) async {
        RescueProfileRepository.instance.setLanguage('English');
        RescueNotificationRepository.instance.setUnreadCount(3);
        tester.view.physicalSize = Size(width * 2, 850 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Header: verify logo, RescueLink LK branding, notification bell, badge 3, and profile icon
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.textContaining('RescueLink'), findsWidgets);
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        // 2. Home Title: Hello! How Can We Help?
        expect(find.text('Hello! How Can We Help?'), findsOneWidget);

        // 3. Hero Banner: Stay Alert,\nStay Prepared (2-line layout)
        expect(find.text('Stay Alert,\nStay Prepared'), findsOneWidget);

        // 4. Four Feature Cards - complete titles & descriptions visible without truncation
        expect(find.text('Request\nHelp'), findsOneWidget);
        expect(find.text('Disaster\nUpdates'), findsOneWidget);
        expect(find.text('Find\nShelters'), findsOneWidget);
        expect(find.text('Safety\nGuide'), findsOneWidget);

        expect(find.text('Report your need and get support.'), findsOneWidget);
        expect(find.text('Latest alerts and official information.'), findsOneWidget);
        expect(find.text('Locate shelter details near you.'), findsOneWidget);
        expect(
          find.text('Learn what to do before, during and after disasters.'),
          findsOneWidget,
        );

        // 5. Bottom Navigation
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RescueLinkHomeScreen responsive layout at width ${width}px in Tamil with zero overflow',
      (WidgetTester tester) async {
        RescueProfileRepository.instance.setLanguage('Tamil');
        RescueNotificationRepository.instance.setUnreadCount(3);
        tester.view.physicalSize = Size(width * 2, 850 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Header elements
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        // 2. Home Title in Tamil
        expect(find.text('வணக்கம்! என்ன உதவி வேண்டும்?'), findsOneWidget);

        // 3. Hero Banner in Tamil (2-line layout)
        expect(find.text('விழிப்புடன் இருங்கள்,\nதயாராக இருங்கள்'), findsOneWidget);

        // 4. Feature Cards in Tamil (concise titles & descriptions)
        expect(find.text('உதவி கோருக'), findsOneWidget);
        expect(find.text('பேரிடர் தகவல்கள்'), findsOneWidget);
        expect(find.text('தங்குமிடங்கள்'), findsOneWidget);
        expect(find.text('பாதுகாப்பு வழிகாட்டி'), findsOneWidget);
        expect(
          find.text('உங்கள் உதவித் தேவையைப் பதிவு செய்யுங்கள்.'),
          findsOneWidget,
        );
        expect(find.text('சமீபத்திய பேரிடர் எச்சரிக்கைகள்.'), findsOneWidget);
        expect(
          find.text('அருகிலுள்ள தங்குமிடங்களைக் கண்டறியுங்கள்.'),
          findsOneWidget,
        );
        expect(find.text('பேரிடர் பாதுகாப்பு வழிமுறைகள்.'), findsOneWidget);

        // Verify normal letterSpacing (0.0) and Tamil font fallback on Tamil greeting
        final headingText = tester.widget<Text>(
          find.text('வணக்கம்! என்ன உதவி வேண்டும்?'),
        );
        expect(headingText.style?.letterSpacing, 0.0);
        expect(
          headingText.style?.fontFamilyFallback,
          contains('NearFixNotoTamil'),
        );

        // 5. Bottom Navigation in Tamil
        expect(find.text('முகப்பு'), findsOneWidget);
        expect(find.text('எனது கோரிக்கைகள்'), findsOneWidget);
        expect(find.text('சுயவிவரம்'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RescueLinkHomeScreen responsive layout at width ${width}px in Sinhala with zero overflow',
      (WidgetTester tester) async {
        RescueProfileRepository.instance.setLanguage('Sinhala');
        RescueNotificationRepository.instance.setUnreadCount(3);
        tester.view.physicalSize = Size(width * 2, 850 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Header elements
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        // 2. Home Title in Sinhala
        expect(find.text('ආයුබෝවන්! අපි ඔබට කෙසේ උදව් කරමුද?'), findsOneWidget);

        // 3. Hero Banner in Sinhala (2-line layout)
        expect(find.text('අවධානයෙන් සිටින්න,\nසූදානම්ව සිටින්න'), findsOneWidget);

        // 4. Feature Cards in Sinhala (concise titles & descriptions)
        expect(find.text('උදව් ඉල්ලන්න'), findsOneWidget);
        expect(find.text('ආපදා යාවත්කාලීන'), findsOneWidget);
        expect(find.text('ආරක්ෂිත ස්ථාන'), findsOneWidget);
        expect(find.text('ආරක්ෂිත මාර්ගෝපදේශය'), findsOneWidget);
        expect(
          find.text('ඔබේ අවශ්‍යතාව දන්වා සහාය ලබාගන්න.'),
          findsOneWidget,
        );
        expect(
          find.text('නවතම අනතුරු ඇඟවීම් සහ නිල තොරතුරු.'),
          findsOneWidget,
        );
        expect(
          find.text('ඔබ අසල ආරක්ෂිත ස්ථාන සොයන්න.'),
          findsOneWidget,
        );
        expect(
          find.text('ආපදා පෙර, අතරතුර සහ පසු උපදෙස්.'),
          findsOneWidget,
        );

        // Verify normal letterSpacing (0.0) on Sinhala greeting
        final headingText = tester.widget<Text>(
          find.text('ආයුබෝවන්! අපි ඔබට කෙසේ උදව් කරමුද?'),
        );
        expect(headingText.style?.letterSpacing, 0.0);

        // 5. Bottom Navigation in Sinhala
        expect(find.text('මුල් පිටුව'), findsOneWidget);
        expect(find.text('මගේ ඉල්ලීම්'), findsOneWidget);
        expect(find.text('පැතිකඩ'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }

  // =========================================================================
  // NOTIFICATION BADGE COUNT UNIT & WIDGET TESTS (0, 1, 2, 3, 99+)
  // =========================================================================

  testWidgets(
    'Dynamic notification badge tests: 0 (no badge), 1, 2, 3, 99+, and markAllAsRead',
    (WidgetTester tester) async {
      RescueProfileRepository.instance.setLanguage('English');
      // 1. Zero unread notifications: bell displays WITHOUT red badge
      RescueNotificationRepository.instance.setUnreadCount(0);

      await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsNothing);
      expect(find.text('3'), findsNothing);
      expect(find.text('99+'), findsNothing);

      // 2. One unread notification: displays badge containing "1"
      RescueNotificationRepository.instance.setUnreadCount(1);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);

      // 3. Two unread notifications: displays badge containing "2"
      RescueNotificationRepository.instance.setUnreadCount(2);
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      // 4. Three unread notifications: displays badge containing "3"
      RescueNotificationRepository.instance.setUnreadCount(3);
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);

      // 5. Counts above 99: displays "99+"
      RescueNotificationRepository.instance.setUnreadCount(100);
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsOneWidget);

      RescueNotificationRepository.instance.setUnreadCount(250);
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsOneWidget);

      // 6. Mark all as read: badge hides reactively
      RescueNotificationRepository.instance.markAllAsRead();
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsNothing);
      expect(find.text('3'), findsNothing);
      expect(find.text('1'), findsNothing);
      expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    },
  );

  testWidgets('Feature card navigation and bottom nav interactions', (
    WidgetTester tester,
  ) async {
    RescueProfileRepository.instance.setLanguage('English');
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
    await tester.pumpAndSettle();

    // Tap Safety Guide -> Opens SafetyGuideScreen
    await tester.tap(find.text('Safety\nGuide'));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyGuideScreen), findsOneWidget);

    // Pop back to home screen
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

    // Tap Profile in bottom navigation -> My Profile screen
    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Your Profile'), findsOneWidget);
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    // Tap My Requests in bottom navigation -> My Requests screen
    await tester.tap(find.byIcon(Icons.article_outlined));
    await tester.pumpAndSettle();
    expect(find.text('My Requests'), findsNWidgets(2));
    expect(find.text('Track your submitted help request.'), findsOneWidget);

    // Tap Home in bottom navigation -> Home screen
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Stay Alert,\nStay Prepared'), findsOneWidget);

    // Tap Profile button in top header -> My Profile screen
    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Your Profile'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Equal card dimensions per row and relief banner visible at 393x852', (
    WidgetTester tester,
  ) async {
    RescueProfileRepository.instance.setLanguage('English');
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
    await tester.pumpAndSettle();

    // Find the 4 feature card Material widgets via InkWell ancestors of card titles
    Finder cardForTitle(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byType(Material),
    ).first;

    final card1Rect = tester.getRect(cardForTitle('Request\nHelp'));
    final card2Rect = tester.getRect(cardForTitle('Disaster\nUpdates'));
    final card3Rect = tester.getRect(cardForTitle('Find\nShelters'));
    final card4Rect = tester.getRect(cardForTitle('Safety\nGuide'));

    // Row 1 equal width & height
    expect(card1Rect.width, closeTo(card2Rect.width, 0.5));
    expect(card1Rect.height, closeTo(card2Rect.height, 0.5));

    // Row 2 equal width & height
    expect(card3Rect.width, closeTo(card4Rect.width, 0.5));
    expect(card3Rect.height, closeTo(card4Rect.height, 0.5));

    // Bottom relief banner exists and starts within the visible 852px viewport
    final reliefFinder = find.byWidgetPredicate((widget) {
      return widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == RescueLinkAssets.relief;
    });
    expect(reliefFinder, findsOneWidget);
    final reliefRect = tester.getRect(reliefFinder);
    expect(reliefRect.top, lessThan(852.0 - 64.0));
    expect(tester.takeException(), isNull);
  });

  group('Back Arrow Navigation to ARAN Home Page', () {
    testWidgets(
      '40x40 circular white back arrow renders at top-left without overlap at iPhone 16 (393x852) and desktop (1280x800)',
      (WidgetTester tester) async {
        for (final viewport in [
          const Size(393, 852),
          const Size(1280, 800),
        ]) {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            const MaterialApp(home: RescueLinkHomeScreen()),
          );
          await tester.pumpAndSettle();

          final backFinder = find.byKey(const Key('rescuelink_home_back_button'));
          expect(backFinder, findsOneWidget);
          final backRect = tester.getRect(backFinder);
          expect(backRect.width, 40.0);
          expect(backRect.height, 40.0);

          final bellRect = tester.getRect(find.byIcon(Icons.notifications_outlined));
          final profileRect = tester.getRect(find.byIcon(Icons.person_rounded));
          final brandingRect = tester.getRect(find.textContaining('RescueLink').first);

          expect(backRect.overlaps(brandingRect), isFalse);
          expect(backRect.overlaps(bellRect), isFalse);
          expect(backRect.overlaps(profileRect), isFalse);
          expect(backRect.right, lessThanOrEqualTo(brandingRect.left));
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Guest session (/home?guest=true): tapping back arrow returns directly to ARAN Home Page preserving guest mode and language',
      (WidgetTester tester) async {
        RescueProfileRepository.instance.setLanguage('Tamil');
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = createRouter(initialLocation: '${AppRoutes.aranHome}?guest=true');
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.text('Welcome to ARAN!'), findsOneWidget);

        // Open RescueLink LK module
        await tester.tap(find.byKey(const Key('rescuelink_card_button')));
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(RescueProfileRepository.instance.currentProfile.preferredLanguage, 'Tamil');

        // Tap top-left back arrow -> returns directly to ARAN Home Page
        await tester.tap(find.byKey(const Key('rescuelink_home_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(RescueLinkHomeScreen), findsNothing);
        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.text('Welcome to ARAN!'), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.toString(),
          '${AppRoutes.aranHome}?guest=true',
        );
        expect(RescueProfileRepository.instance.currentProfile.preferredLanguage, 'Tamil');

        // Guest restriction still active on NearFix (guest mode preserved)
        await tester.ensureVisible(find.byKey(const Key('nearfix_card_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('nearfix_card_button')));
        await tester.pumpAndSettle();
        expect(find.text('Account Required'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Authenticated session: tapping back arrow returns to existing ARAN Home Page preserving RegistrationDraft and avoiding duplicates',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const draft = RegistrationDraft(
          fullName: 'Asha Perera',
          phoneNumber: '+94 77 123 4567',
          password: 'Password1!',
          selectedRole: 'customer',
          agreedToTerms: true,
        );

        final authSession = AuthSessionService(
          secureStorage: SecureStorageService(isWebOverride: true),
          initialState: const AuthSessionState(
            status: AuthStatus.authenticated,
            userId: 'test-user',
            roles: [AranRoles.normalUser],
          ),
        );
        final router = createRouter(
          initialLocation: AppRoutes.aranHome,
          authSessionService: authSession,
        );
        router.go(AppRoutes.aranHome, extra: draft);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(AranHomeScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('rescuelink_card_button')));
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('rescuelink_home_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(RescueLinkHomeScreen), findsNothing);
        final aranScreen = tester.widget<AranHomeScreen>(find.byType(AranHomeScreen));
        expect(aranScreen.isGuest, isFalse);
        expect(aranScreen.draft?.fullName, 'Asha Perera');
        expect(router.canPop(), isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Standalone RescueLink preview works cleanly with back navigation without errors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const RescueLinkPreviewApp());
        await tester.pumpAndSettle();
        expect(find.byType(DonorHomeScreen), findsOneWidget);

        // Push /rescuelink-home inside standalone preview app
        Navigator.of(tester.element(find.byType(DonorHomeScreen)))
            .pushNamed('/rescuelink-home');
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

        // Tap back arrow -> returns cleanly to previous preview screen without errors
        await tester.tap(find.byKey(const Key('rescuelink_home_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsNothing);
        expect(find.byType(DonorHomeScreen), findsOneWidget);

        // Isolated root RescueLinkHomeScreen fallback also navigates to ARAN Home cleanly
        await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rescuelink_home_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
