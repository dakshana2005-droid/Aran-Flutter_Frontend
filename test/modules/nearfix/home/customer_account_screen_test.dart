import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/home/models/customer_demo_profile.dart';
import 'package:aran/modules/nearfix/home/screens/customer_account_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_saved_addresses_screen.dart';
import 'package:aran/modules/nearfix/home/models/customer_saved_address.dart';
import 'package:aran/modules/nearfix/home/repositories/customer_saved_address_repository.dart';
import 'package:aran/modules/nearfix/home/screens/customer_change_password_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_personal_information_screen.dart';
import 'package:aran/shared/widgets/app_button.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/customer_navigation_drawer.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/notifications/screens/customer_notifications_screen.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  AuthSessionService authenticatedCustomerSession() => AuthSessionService(
    secureStorage: SecureStorageService(isWebOverride: true),
    initialState: const AuthSessionState(
      status: AuthStatus.authenticated,
      userId: 'test-user',
      roles: [AranRoles.normalUser],
    ),
  );

  Widget buildHomePreview() {
    return ProviderScope(
      child: AranApp(
        routerConfig: createRouter(
          initialLocation: AppRoutes.nearfixHomePreview,
          authSessionService: authenticatedCustomerSession(),
        ),
      ),
    );
  }

  Widget buildAccountScreen({
    CustomerDemoProfile? profile,
    ValueChanged<CustomerDemoProfile>? onProfileChanged,
    VoidCallback? onLogoutRequested,
    bool isDebugPreview = true,
  }) {
    return MaterialApp(
      home: CustomerAccountScreen(
        initialProfile: profile ?? CustomerDemoProfile.localPreview,
        isDebugPreview: isDebugPreview,
        onProfileChanged: onProfileChanged ?? (_) {},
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
      expect(find.byType(CustomerPersonalInformationScreen), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_name')),
        'Stefani Demo',
      );
      final save = find.byKey(const ValueKey('customer_edit_save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Stefani Demo'), findsOneWidget);
      expect(updatedProfile?.name, 'Stefani Demo');
      expect(updatedProfile?.email, 'stefanimariya@gmail.com');

      final personalInfo = find.byKey(
        const ValueKey('customer_account_personal_info'),
      );
      await tester.ensureVisible(personalInfo);
      await tester.tap(personalInfo);
      await tester.pumpAndSettle();
      final editor = tester.widget<CustomerPersonalInformationScreen>(
        find.byType(CustomerPersonalInformationScreen),
      );
      expect(editor.profile, same(updatedProfile));
    });

    testWidgets('Personal Information shows the existing details and photo', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen());
      final personalInfo = find.byKey(
        const ValueKey('customer_account_personal_info'),
      );
      await tester.ensureVisible(personalInfo);
      await tester.tap(personalInfo);
      await tester.pumpAndSettle();

      expect(find.byType(CustomerPersonalInformationScreen), findsOneWidget);
      expect(find.text('Personal Information'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('customer_edit_name')))
            .controller
            ?.text,
        'Stefani',
      );
      expect(find.text('+94 77 123 4567'), findsOneWidget);
      expect(find.text('stefanimariya@gmail.com'), findsOneWidget);
      final photo = tester.widget<Image>(
        find.byKey(const ValueKey('customer_edit_photo')),
      );
      expect(photo.image, const AssetImage(CustomerDemoProfile.photoAssetPath));
      // Read-only: editing opens only from "Edit Profile".
      expect(find.text('Change Photo'), findsNothing);
      expect(find.byKey(const ValueKey('customer_edit_save')), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('customer_edit_name')))
            .readOnly,
        isTrue,
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);
    });

    testWidgets(
      'validates edits and Cancel discards the draft on a small phone',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var saves = 0;
        await tester.pumpWidget(
          buildAccountScreen(onProfileChanged: (_) => saves++),
        );
        await tester.tap(
          find.byKey(const ValueKey('customer_account_edit_profile')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CustomerPersonalInformationScreen), findsOneWidget);
        expect(
          tester.getCenter(find.text('Personal Information')).dx,
          closeTo(160, 1),
        );

        final name = find.byKey(const ValueKey('customer_edit_name'));
        final phone = find.byKey(const ValueKey('customer_edit_phone'));
        final email = find.byKey(const ValueKey('customer_edit_email'));
        final save = find.byKey(const ValueKey('customer_edit_save'));
        await tester.enterText(name, ' ');
        await tester.ensureVisible(phone);
        await tester.enterText(phone, '+1 555 0100');
        await tester.ensureVisible(email);
        await tester.enterText(email, 'stefani@');
        await tester.pumpAndSettle();

        expect(find.text('Enter your full name.'), findsOneWidget);
        expect(
          find.text('Enter a valid Sri Lankan mobile number.'),
          findsOneWidget,
        );
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(tester.widget<AppButton>(save).onPressed, isNull);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(name);
        await tester.enterText(name, 'Stefani Draft');
        await tester.ensureVisible(phone);
        await tester.enterText(phone, '077 765 4321');
        await tester.ensureVisible(email);
        await tester.enterText(email, 'stefani.demo@example.lk');
        await tester.pumpAndSettle();
        expect(tester.widget<AppButton>(save).onPressed, isNotNull);

        final cancel = find.text('Cancel');
        await tester.ensureVisible(cancel);
        await tester.tap(cancel);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerAccountScreen), findsOneWidget);
        expect(find.text('Stefani'), findsOneWidget);
        expect(saves, 0);
      },
    );

    testWidgets('system Back confirms before discarding unsaved changes', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen());
      await tester.tap(
        find.byKey(const ValueKey('customer_account_edit_profile')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_name')),
        'Draft',
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Draft'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard changes'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);
      expect(find.text('Stefani'), findsOneWidget);
    });

    testWidgets(
      'Saved Addresses opens its own screen and Back returns to My Account',
      (tester) async {
        await tester.pumpWidget(buildAccountScreen());
        final savedAddresses = find.byKey(
          const ValueKey('customer_account_saved_addresses'),
        );
        await tester.ensureVisible(savedAddresses);
        await tester.tap(savedAddresses);
        await tester.pumpAndSettle();

        expect(find.byType(CustomerSavedAddressesScreen), findsOneWidget);
        expect(find.text('No. 42, Galle Road, Colombo 03.'), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(CustomerAccountScreen), findsOneWidget);
      },
    );

    testWidgets('preview logout confirms and exits without an auth session', (
      tester,
    ) async {
      const addressRepository = CustomerSavedAddressRepository();
      await addressRepository.save([
        const CustomerSavedAddress(
          id: 'private',
          label: 'Private address',
          street: 'Private street',
          city: 'Colombo',
          postalCode: '00300',
          isDefault: true,
        ),
      ]);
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
      expect((await addressRepository.load()).map((address) => address.id), [
        'sample-home',
        'sample-work',
      ]);
      expect(find.byType(CustomerAccountScreen), findsNothing);
    });

    testWidgets('back button returns to the previous Home screen', (
      tester,
    ) async {
      final router = createRouter(
        initialLocation: AppRoutes.nearfixHomePreview,
        authSessionService: authenticatedCustomerSession(),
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
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final messenger = tester.binding.defaultBinaryMessenger;
      final imageFile = File(CustomerDemoProfile.photoAssetPath).absolute;
      final sources = <int>[];
      messenger.setMockMethodCallHandler(picker, (call) async {
        expect(call.method, 'pickImage');
        sources.add(call.arguments['source'] as int);
        return sources.length == 1 ? null : imageFile.path;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_account_edit_profile')),
      );
      await tester.pumpAndSettle();
      final editorPhoto = find.byKey(const ValueKey('customer_edit_photo'));
      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();
      expect(find.text('Change Profile Photo'), findsOneWidget);
      await tester.tap(find.text('Choose from Gallery'));
      await tester.pumpAndSettle();
      expect(sources, [ImageSource.gallery.index]);
      expect(
        tester.widget<Image>(editorPhoto).image,
        const AssetImage(CustomerDemoProfile.photoAssetPath),
      );
      await tester.tap(find.byTooltip('Choose profile photo'));
      await tester.pumpAndSettle();
      expect(find.text('Change Profile Photo'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Take Photo'));
        for (var attempt = 0; attempt < 100; attempt++) {
          await tester.pump();
          if (tester.widget<Image>(editorPhoto).image is MemoryImage) return;
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      expect(sources, [ImageSource.gallery.index, ImageSource.camera.index]);
      final selectedPhoto = tester.widget<Image>(editorPhoto).image;
      expect(selectedPhoto, isA<MemoryImage>());
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_name')),
        'Stefani Updated',
      );
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_phone')),
        '076 123 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('customer_edit_email')),
        'stefani.updated@example.lk',
      );
      final save = find.byKey(const ValueKey('customer_edit_save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        find.text('Changes saved locally for this preview.'),
        findsOneWidget,
      );
      expect(find.text('076 123 4567 (demo number)'), findsOneWidget);
      expect(find.text('stefani.updated@example.lk'), findsOneWidget);
      final accountPhoto = tester.widget<Image>(
        find.byKey(const ValueKey('customer_account_profile_image')),
      );
      expect(accountPhoto.image, selectedPhoto);
      await tester.tap(find.byKey(const ValueKey('customer_account_back')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Stefani Updated'), findsOneWidget);
      expect(find.text('076 123 4567'), findsOneWidget);
      expect(find.text('stefani.updated@example.lk'), findsOneWidget);
      expect(find.byType(CustomerNavigationDrawer), findsOneWidget);
      final drawerPhoto = tester.widget<Image>(
        find.byKey(const ValueKey('customer_drawer_profile_image')),
      );
      expect(drawerPhoto.image, selectedPhoto);
    });

    testWidgets(
      'photo removal stays in the draft until saved on a small phone',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final edit = find.byKey(
          const ValueKey('customer_account_edit_profile'),
        );
        final editorPhoto = find.byKey(const ValueKey('customer_edit_photo'));
        final editorAvatar = find.byKey(
          const ValueKey('customer_edit_photo_fallback'),
        );
        final accountPhoto = find.byKey(
          const ValueKey('customer_account_profile_image'),
        );
        final accountAvatar = find.byKey(
          const ValueKey('customer_account_profile_fallback'),
        );

        await tester.pumpWidget(buildHomePreview());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(edit);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Choose profile photo'));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        expect(find.text('Change Profile Photo'), findsOneWidget);
        expect(find.text('Take Photo'), findsOneWidget);
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.text('Remove Photo'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.descendant(of: sheet, matching: find.text('Cancel')),
        );
        await tester.pumpAndSettle();
        expect(editorPhoto, findsOneWidget);

        Future<void> openRemoveDialog() async {
          await tester.tap(find.text('Change Photo'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove Photo'));
          await tester.pumpAndSettle();
          expect(find.text('Remove Profile Photo?'), findsOneWidget);
          expect(
            find.text('Are you sure you want to remove your profile photo?'),
            findsOneWidget,
          );
        }

        await openRemoveDialog();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Cancel'),
          ),
        );
        await tester.pumpAndSettle();
        expect(editorPhoto, findsOneWidget);

        await openRemoveDialog();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(editorAvatar, findsOneWidget);
        final cancel = find.text('Cancel');
        await tester.ensureVisible(cancel);
        await tester.tap(cancel);
        await tester.pumpAndSettle();
        expect(accountPhoto, findsOneWidget);

        await tester.ensureVisible(edit);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        await openRemoveDialog();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        final save = find.byKey(const ValueKey('customer_edit_save'));
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(accountAvatar, findsOneWidget);
        expect(find.text('Stefani'), findsOneWidget);

        await tester.ensureVisible(edit);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(editorAvatar, findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('customer_account_back')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home_menu_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('customer_drawer_profile_fallback')),
          findsOneWidget,
        );
      },
    );

    testWidgets('My Account remains scrollable on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildAccountScreen());
      await tester.pumpAndSettle();
      final title = find.text('My Account');
      final back = find.byIcon(Icons.arrow_back_rounded);
      expect(tester.getCenter(title).dx, closeTo(160, 0.1));
      expect(tester.getRect(back).right, lessThan(tester.getRect(title).left));
      expect(find.byTooltip('Help & Support'), findsNothing);
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      expect(
        find.byKey(const ValueKey('customer_account_logout')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Change Password opens from My Account and Cancel returns', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen());
      final change = find.byKey(
        const ValueKey('customer_account_change_password'),
      );
      await tester.ensureVisible(change);
      await tester.tap(change);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerChangePasswordScreen), findsOneWidget);
      expect(find.text('Local demo preview'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'example-input');
      final cancel = find.text('Cancel');
      await tester.ensureVisible(cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);

      await tester.ensureVisible(change);
      await tester.tap(change);
      await tester.pumpAndSettle();
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.controller?.text, isEmpty);
        expect(field.obscureText, isTrue);
      }
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);
    });

    testWidgets('validates passwords live and reports backend unavailability', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: CustomerChangePasswordScreen()),
      );
      final fields = find.byType(TextField);
      final current = fields.at(0);
      final newPassword = fields.at(1);
      final confirmation = fields.at(2);
      final update = find.byKey(const ValueKey('customer_update_password'));
      bool canUpdate() => tester.widget<AppButton>(update).onPressed != null;

      expect(fields, findsNWidgets(3));
      expect(find.text('All three fields are required'), findsOneWidget);
      expect(canUpdate(), isFalse);
      await tester.showKeyboard(current);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(tester.widget<TextField>(newPassword).focusNode?.hasFocus, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(
        tester.widget<TextField>(confirmation).focusNode?.hasFocus,
        isTrue,
      );
      await tester.enterText(current, 'x');
      await tester.enterText(current, '');
      await tester.pumpAndSettle();
      expect(find.text('Enter your current password.'), findsOneWidget);
      await tester.enterText(current, 'example1');
      await tester.enterText(newPassword, 'short1');
      await tester.pumpAndSettle();
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(canUpdate(), isFalse);

      await tester.enterText(newPassword, 'lettersOnly');
      await tester.pumpAndSettle();
      expect(find.text('Include a number or special symbol.'), findsOneWidget);
      expect(canUpdate(), isFalse);

      await tester.enterText(newPassword, 'example1');
      await tester.pumpAndSettle();
      expect(find.text('Use a different password.'), findsOneWidget);
      expect(canUpdate(), isFalse);

      for (final candidate in ['another1', 'another!']) {
        await tester.enterText(newPassword, candidate);
        await tester.enterText(confirmation, 'different!');
        await tester.pumpAndSettle();
        expect(find.text('Passwords do not match.'), findsOneWidget);
        expect(canUpdate(), isFalse);
        await tester.enterText(confirmation, candidate);
        await tester.pumpAndSettle();
        expect(canUpdate(), isTrue);
        expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(5));
      }

      await tester.ensureVisible(update);
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Password update requires backend authentication. No password has been changed.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('each eye toggles independently on a compact phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: CustomerChangePasswordScreen()),
      );
      final title = find.text('Change Password');
      expect(tester.getCenter(title).dx, closeTo(160, 1));
      final fields = find.byType(TextField);
      final labels = [
        'current password',
        'new password',
        'confirm new password',
      ];
      for (var index = 0; index < labels.length; index++) {
        final label = labels[index];
        await tester.tap(find.byTooltip('Show $label'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<TextField>(fields)
              .map((field) => field.obscureText),
          List.generate(3, (other) => other != index),
        );
        await tester.tap(find.byTooltip('Hide $label'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Back protects entered passwords until discard is confirmed', (
      tester,
    ) async {
      await tester.pumpWidget(buildAccountScreen());
      final change = find.byKey(
        const ValueKey('customer_account_change_password'),
      );
      await tester.ensureVisible(change);
      await tester.tap(change);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'example-input');
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard entered passwords?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        'example-input',
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);
    });

    testWidgets('Account and Home open the same notifications with shared read state', (
      tester,
    ) async {
      final repository = CustomerNotificationRepository.instance;
      repository.resetDemoState();
      addTearDown(repository.resetDemoState);
      final unreadDot = find.byKey(
        const ValueKey('unread_dot_notif_booking_confirmed'),
      );
      final badge = find.byKey(const ValueKey('home_notification_badge'));
      final bell = find.byTooltip('Notifications');
      final back = find.byTooltip('Back');
      await tester.pumpWidget(buildHomePreview());
      await tester.pumpAndSettle();
      expect(badge, findsOneWidget);

      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
      expect(unreadDot, findsOneWidget);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      final notifications = find.byKey(
        const ValueKey('customer_account_notifications'),
      );
      await tester.ensureVisible(notifications);
      await tester.tap(notifications);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
      expect(unreadDot, findsOneWidget);
      await tester.tap(find.text('Mark All Read'));
      await tester.pumpAndSettle();
      expect(unreadDot, findsNothing);
      expect(repository.unreadCount, 0);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountScreen), findsOneWidget);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
      expect(badge, findsNothing);
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
      expect(unreadDot, findsNothing);
      expect(find.text('All caught up!'), findsOneWidget);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });
  });
}
