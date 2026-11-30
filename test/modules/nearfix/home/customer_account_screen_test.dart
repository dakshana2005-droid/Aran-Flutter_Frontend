import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/home/models/customer_demo_profile.dart';
import 'package:aran/modules/nearfix/home/screens/customer_account_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/customer_navigation_drawer.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  Widget buildHomePreview() {
    return ProviderScope(
      child: AranApp(
        routerConfig: createRouter(
          initialLocation: AppRoutes.nearfixHomePreview,
        ),
      ),
    );
  }

  Widget buildAccountScreen({
    CustomerDemoProfile? profile,
    ValueChanged<CustomerDemoProfile>? onProfileChanged,
    Future<String?> Function(String initialAddress)? onSelectAddress,
    VoidCallback? onLogoutRequested,
    bool isDebugPreview = true,
  }) {
    return MaterialApp(
      home: CustomerAccountScreen(
        initialProfile: profile ?? CustomerDemoProfile.localPreview,
        initialAddress: 'Colombo 07, Sri Lanka',
        isDebugPreview: isDebugPreview,
        onProfileChanged: onProfileChanged ?? (_) {},
        onSelectAddress: onSelectAddress ?? (_) async => null,
        onLogoutRequested: onLogoutRequested ?? () {},
      ),
    );
  }

  group('NearFix Customer My Account', () {
    testWidgets('Profile bottom tab opens My Account in debug preview', (
      tester,
    ) async {
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerAccountScreen), findsOneWidget);
      expect(find.text('My Account'), findsOneWidget);
    });

    testWidgets('drawer View Profile opens the same My Account screen', (
      tester,
    ) async {
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      final drawerImage = tester.widget<Image>(
        find.byKey(const ValueKey('customer_drawer_profile_image')),
      );
      expect(drawerImage.image, isA<AssetImage>());
      expect(
        (drawerImage.image as AssetImage).assetName,
        CustomerDemoProfile.photoAssetPath,
      );
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_view_profile')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomerAccountScreen), findsOneWidget);
      expect(find.text('Stefani'), findsOneWidget);
    });

    testWidgets('renders local customer details and profile image fallback', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen());
      await tester.pumpAndSettle();

      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('stefanimariya@gmail.com'), findsOneWidget);
      expect(find.text('+94 77 123 4567 (demo number)'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_account_profile_image')),
        findsOneWidget,
      );
      final accountImage = tester.widget<Image>(
        find.byKey(const ValueKey('customer_account_profile_image')),
      );
      expect(accountImage.image, isA<AssetImage>());
      expect(
        (accountImage.image as AssetImage).assetName,
        CustomerDemoProfile.photoAssetPath,
      );
      final profileCard = tester.widget<Container>(
        find.byKey(const ValueKey('customer_account_profile_card')),
      );
      expect(profileCard.child, isA<Row>());
      expect(
        find.byKey(const ValueKey('customer_account_personal_info')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_account_change_password')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_account_language')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_account_saved_addresses')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_account_notifications')),
        findsOneWidget,
      );
      expect(find.textContaining('not verified'), findsNothing);
    });

    testWidgets('demo personal details are hidden outside preview mode', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen(isDebugPreview: false));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Customer account details are unavailable outside the local debug preview.',
        ),
        findsOneWidget,
      );
      expect(find.text('Stefani'), findsNothing);
      expect(find.text('stefanimariya@gmail.com'), findsNothing);
      expect(find.text('+94 77 123 4567 (demo number)'), findsNothing);
    });

    testWidgets('Edit Profile updates local details and notifies Home', (
      tester,
    ) async {
      CustomerDemoProfile? updatedProfile;
      await tester.pumpWidget(
        buildAccountScreen(
          onProfileChanged: (profile) => updatedProfile = profile,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('customer_account_edit_profile')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_name')),
        'Stefani Demo',
      );
      await tester.tap(find.byKey(const ValueKey('customer_edit_save')));
      await tester.pumpAndSettle();

      expect(find.text('Stefani Demo'), findsOneWidget);
      expect(updatedProfile?.name, 'Stefani Demo');
      expect(updatedProfile?.email, 'stefanimariya@gmail.com');
    });

    testWidgets('Saved Addresses reuses the supplied address selector', (
      tester,
    ) async {
      String? requestedInitialAddress;
      await tester.pumpWidget(
        buildAccountScreen(
          onSelectAddress: (initialAddress) async {
            requestedInitialAddress = initialAddress;
            return 'Colombo 03, Sri Lanka';
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('customer_account_saved_addresses')),
      );
      await tester.pumpAndSettle();

      expect(requestedInitialAddress, 'Colombo 07, Sri Lanka');
      expect(find.text('Colombo 03, Sri Lanka'), findsOneWidget);
    });

    testWidgets('preview logout confirms and exits without an auth session', (
      tester,
    ) async {
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      final logout = find.byKey(const ValueKey('customer_account_logout'));
      await tester.ensureVisible(logout);
      await tester.tap(logout);
      await tester.pumpAndSettle();
      expect(find.text('Exit Customer Preview?'), findsOneWidget);
      expect(
        find.textContaining('No account session will be changed'),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_logout_cancel')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);

      await tester.ensureVisible(logout);
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_logout_confirm')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(CustomerAccountScreen), findsNothing);
    });

    testWidgets('back button returns to the previous Home screen', (
      tester,
    ) async {
      final router = createRouter(
        initialLocation: AppRoutes.nearfixHomePreview,
      );
      await tester.pumpWidget(
        ProviderScope(child: AranApp(routerConfig: router)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('customer_account_back')));
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
      expect(find.byType(CustomerAccountScreen), findsNothing);
    });

    testWidgets('profile changes synchronize to the navigation drawer', (
      tester,
    ) async {
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_account_edit_profile')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_name')),
        'Stefani Updated',
      );
      await tester.tap(find.byKey(const ValueKey('customer_edit_save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('customer_account_back')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Stefani Updated'), findsOneWidget);
      expect(find.byType(CustomerNavigationDrawer), findsOneWidget);
    });

    testWidgets('My Account remains scrollable on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildAccountScreen());
      await tester.pumpAndSettle();
      expect(find.text('My Account'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_account_logout')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'unavailable password and notification preferences are explicit',
      (tester) async {
        await tester.pumpWidget(buildAccountScreen());
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('customer_account_change_password')),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Password changes are unavailable'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final notifications = find.byKey(
          const ValueKey('customer_account_notifications'),
        );
        await tester.ensureVisible(notifications);
        await tester.tap(notifications);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Customer notification preferences are not available in this preview.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
