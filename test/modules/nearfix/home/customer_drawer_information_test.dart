import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/home/repositories/customer_notification_preferences.dart';
import 'package:aran/modules/nearfix/home/screens/customer_about_privacy_screens.dart';
import 'package:aran/modules/nearfix/home/screens/customer_change_password_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_help_support_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_language_settings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_personal_information_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_settings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget app() => ProviderScope(
    child: AranApp(
      routerConfig: createRouter(
        initialLocation: AppRoutes.nearfixHomePreview,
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 150);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openDrawerItem(WidgetTester tester, String item) async {
    await tap(tester, find.byKey(const ValueKey('home_menu_button')));
    final drawer = find.byKey(const ValueKey('customer_navigation_drawer'));
    final target = find.byKey(ValueKey('customer_drawer_item_$item'));
    final list = find.descendant(of: drawer, matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(target, 120, scrollable: list);
    await tap(tester, target);
    expect(drawer, findsNothing);
  }

  testWidgets('Settings opens the existing account screens and manual map', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openDrawerItem(tester, 'settings');
    expect(find.byType(CustomerSettingsScreen), findsOneWidget);
    expect(find.text('English (EN)'), findsOneWidget);
    final content = tester.getRect(find.byType(ListView));
    expect(content.width, lessThanOrEqualTo(540));
    expect(content.center.dx, closeTo(640, 1));

    final back = find.byTooltip('Back');
    await tap(tester, find.text('Language'));
    expect(find.byType(CustomerLanguageSettingsScreen), findsOneWidget);
    await tap(tester, back);
    await tap(tester, find.text('Personal Information'));
    expect(find.byType(CustomerPersonalInformationScreen), findsOneWidget);
    expect(find.text('Stefani'), findsOneWidget);
    await tap(tester, back);
    await tap(tester, find.text('Change Password'));
    expect(find.byType(CustomerChangePasswordScreen), findsOneWidget);
    await tap(tester, back);
    await tap(tester, find.text('Location Settings'));
    expect(find.byType(CustomerLocationSettingsScreen), findsOneWidget);
    await tap(tester, find.text('Choose Location Manually'));
    expect(find.byType(SetLocationScreen), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('location_back_button')));
    expect(find.byType(CustomerLocationSettingsScreen), findsOneWidget);
    await tap(tester, find.text('Choose Location Manually'));
    final input = find.byKey(const ValueKey('set_location_search_field'));
    await tester.ensureVisible(input);
    await tester.enterText(input, 'Colombo 05');
    await tap(tester, find.byKey(const ValueKey('set_location_next_button')));
    expect(find.text('Service location updated.'), findsOneWidget);
    await tap(tester, back);
    await tap(tester, back);
    expect(find.byType(NearfixHomeScreen), findsOneWidget);
    expect(find.text('Colombo 05, Colombo'), findsOneWidget);
  });

  testWidgets(
    'notification switches persist independently and reset on preview exit',
    (tester) async {
      const store = CustomerNotificationPreferences();
      final history = CustomerNotificationRepository.instance.notifications;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openDrawerItem(tester, 'settings');
      await tap(tester, find.text('Notification Preferences'));
      final booking = find.byKey(const ValueKey('customer_alert_booking'));
      final messages = find.byKey(const ValueKey('customer_alert_messages'));
      expect(tester.widget<SwitchListTile>(booking).value, isTrue);
      await tap(tester, booking);
      expect(tester.widget<SwitchListTile>(booking).value, isFalse);
      expect(tester.widget<SwitchListTile>(messages).value, isTrue);
      expect(await store.loadDisabled(), {CustomerAlertPreference.booking});
      expect(CustomerNotificationRepository.instance.notifications, history);

      final back = find.byTooltip('Back');
      await tap(tester, back);
      await tap(tester, find.text('Notification Preferences'));
      expect(tester.widget<SwitchListTile>(booking).value, isFalse);
      await tap(tester, back);
      await tap(tester, back);
      await openDrawerItem(tester, 'logout');
      await tap(
        tester,
        find.byKey(const ValueKey('customer_drawer_logout_confirm')),
      );
      expect(await store.loadDisabled(), isEmpty);
    },
  );

  for (final (permission, service, label) in [
    (LocationPermission.whileInUse, true, 'Granted'),
    (LocationPermission.denied, true, 'Denied'),
    (LocationPermission.deniedForever, true, 'Permanently denied'),
    (LocationPermission.unableToDetermine, false, 'Unavailable'),
  ]) {
    testWidgets(
      'location shows $label without requesting permission on entry',
      (tester) async {
        var requests = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: CustomerLocationSettingsScreen(
              onSelectLocation: () async => false,
              checkPermission: () async => permission,
              isServiceEnabled: () async => service,
              requestPermission: () async {
                requests++;
                return LocationPermission.whileInUse;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(requests, 0);
        if (permission == LocationPermission.denied) {
          await tap(tester, find.text('Manage Location Permission'));
          expect(find.text('Granted'), findsOneWidget);
          expect(requests, 1);
        }
      },
    );
  }

  testWidgets(
    'Help filters and expands FAQs, then validates an unsent report',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await openDrawerItem(tester, 'helpSupport');
      expect(find.byType(CustomerHelpSupportScreen), findsOneWidget);
      await tap(tester, find.text('Payment Help'));
      final payment = find.text('How do payments work?');
      final answer = find.text(
        'Review the itemized quotation and approve the agreed charges. Payments in this preview are simulated.',
      );
      await tap(tester, payment);
      expect(answer, findsOneWidget);
      await tap(tester, payment);
      expect(answer, findsNothing);
      final search = find.byKey(const ValueKey('customer_help_search'));
      await tester.scrollUntilVisible(search, -160);
      await tester.ensureVisible(search);
      await tester.enterText(search, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching help articles.'), findsOneWidget);
      await tap(tester, find.byTooltip('Clear search'));
      expect(payment, findsOneWidget);

      await tap(tester, find.text('Report an Issue'));
      expect(find.byType(CustomerReportIssueScreen), findsOneWidget);
      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('stefanimariya@gmail.com'), findsOneWidget);
      final submit = find.text('Submit Request');
      await tap(tester, submit);
      expect(find.text('This field is required.'), findsWidgets);
      expect(find.text('Choose an issue category.'), findsOneWidget);
      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.ensureVisible(field('Email Address'));
      await tester.enterText(field('Email Address'), 'invalid');
      await tap(tester, submit);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await tester.ensureVisible(field('Email Address'));
      await tester.enterText(field('Email Address'), 'customer@example.com');
      await tap(tester, find.byType(DropdownButtonFormField<String>));
      await tap(tester, find.text('Booking Issue').last);
      await tester.ensureVisible(field('Subject'));
      await tester.enterText(field('Subject'), 'Booking question');
      await tester.ensureVisible(field('Describe Your Issue'));
      await tester.enterText(
        field('Describe Your Issue'),
        'Please clarify the booking status.',
      );
      await tap(tester, submit);
      expect(
        find.text(
          'Support submission is not available yet. Your request has not been sent.',
        ),
        findsOneWidget,
      );
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tap(tester, find.text('Discard changes'));
      expect(find.byType(CustomerHelpSupportScreen), findsOneWidget);
      await tap(tester, find.text('Contact Support'));
      expect(find.byType(CustomerReportIssueScreen), findsOneWidget);
      await tap(tester, find.text('Cancel'));
      expect(find.byType(CustomerHelpSupportScreen), findsOneWidget);
    },
  );

  testWidgets('About reads the configured version and Privacy links to Help', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openDrawerItem(tester, 'about');
    expect(find.byType(CustomerAboutNearFixScreen), findsOneWidget);
    final logo = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/icons/nearfix/nearfix_tools_logo.png',
    );
    expect(logo, findsOneWidget);
    expect(tester.widget<Image>(logo).fit, BoxFit.contain);
    final branding = find.ancestor(of: logo, matching: find.byType(Row)).first;
    final name = find.descendant(of: branding, matching: find.text('NearFix'));
    expect(tester.getRect(logo).right, lessThan(tester.getRect(name).left));
    expect(tester.getCenter(logo).dy, closeTo(tester.getCenter(name).dy, 1));
    expect(find.text('Academic Project'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('App Information'), 250);
    await tester.pumpAndSettle();
    final config = await rootBundle.loadString('pubspec.yaml');
    final version = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(config)!.group(1)!;
    await tester.scrollUntilVisible(find.text(version), 150);
    expect(find.text('Team Olympus'), findsWidgets);
    expect(find.text(version), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await openDrawerItem(tester, 'privacyPolicy');
    expect(find.byType(CustomerPrivacyPolicyScreen), findsOneWidget);
    expect(find.text('Draft Policy'), findsOneWidget);
    await tap(tester, find.text('Help & Support'));
    expect(find.byType(CustomerHelpSupportScreen), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(CustomerPrivacyPolicyScreen), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(NearfixHomeScreen), findsOneWidget);
  });

  testWidgets('Tamil help and privacy wrap on a compact phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final locale = NearFixCustomerLocale();
    addTearDown(locale.dispose);
    await locale.save(const Locale('ta'));
    await tester.pumpWidget(
      NearFixCustomerLocaleScope(
        locale: locale,
        child: const MaterialApp(home: CustomerPrivacyPolicyScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('வரைவுக் கொள்கை'), findsOneWidget);
    await tap(tester, find.text('உதவி மற்றும் ஆதரவு'));
    expect(find.text('நாங்கள் உங்களுக்கு எவ்வாறு உதவலாம்?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
