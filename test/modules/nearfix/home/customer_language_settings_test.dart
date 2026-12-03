import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/home/screens/customer_account_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_language_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const english = Locale('en');
  const tamil = Locale('ta');
  final language = find.byKey(const ValueKey('customer_account_language'));
  final save = find.byKey(const ValueKey('customer_save_language'));
  final englishCard = find.byKey(const ValueKey('customer_language_en'));
  final tamilCard = find.byKey(const ValueKey('customer_language_ta'));
  final sinhalaCard = find.byKey(const ValueKey('customer_language_si'));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget buildApp(NearFixCustomerLocale preference) => ProviderScope(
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
      customerLocale: preference,
    ),
  );

  Future<void> openLanguage(WidgetTester tester) async {
    await tester.ensureVisible(language);
    await tester.tap(language);
    await tester.pumpAndSettle();
    expect(find.byType(CustomerLanguageSettingsScreen), findsOneWidget);
  }

  testWidgets('saves Tamil and English and translates the customer interface', (
    tester,
  ) async {
    final preference = NearFixCustomerLocale();
    addTearDown(preference.dispose);
    await preference.load();
    await tester.pumpWidget(buildApp(preference));
    await tester.pumpAndSettle();
    expect(find.text('Browse Services'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My Account'), findsOneWidget);
    expect(find.text('English (EN)'), findsOneWidget);

    await openLanguage(tester);
    expect(tester.widget<ListTile>(englishCard).enabled, isTrue);
    expect(tester.widget<ListTile>(tamilCard).enabled, isTrue);
    expect(tester.widget<ListTile>(sinhalaCard).enabled, isFalse);
    expect(tester.widget<ListTile>(sinhalaCard).onTap, isNull);
    expect(find.text('Coming Soon'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    await tester.tap(tamilCard);
    await tester.pumpAndSettle();
    expect(preference.value, english);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(preference.value, tamil);
    expect(find.byType(CustomerAccountScreen), findsOneWidget);
    expect(find.text('எனது கணக்கு'), findsOneWidget);
    expect(find.text('தமிழ் (Tamil)'), findsOneWidget);
    expect(find.text('Stefani'), findsOneWidget);
    expect(find.text('stefanimariya@gmail.com'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer_account_back')));
    await tester.pumpAndSettle();
    expect(find.text('சேவைகளைப் பார்வையிடு'), findsOneWidget);
    final search = find.byKey(const ValueKey('home_service_search_field'));
    await tester.enterText(search, 'மின்சார வேலை');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('home_search_service_electrical')),
      findsOneWidget,
    );
    await tester.tap(find.text(NearFixLocalizations(tamil).profile));
    await tester.pumpAndSettle();
    await openLanguage(tester);
    await tester.tap(englishCard);
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(preference.value, english);
    expect(find.text('My Account'), findsOneWidget);
    expect(find.text('English (EN)'), findsOneWidget);
  });

  testWidgets('Cancel and Back discard a language draft in a compact layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final preference = NearFixCustomerLocale();
    addTearDown(preference.dispose);
    await preference.save(tamil);
    await tester.pumpWidget(buildApp(preference));
    await tester.pumpAndSettle();
    await tester.tap(find.text(NearFixLocalizations(tamil).profile));
    await tester.pumpAndSettle();
    await openLanguage(tester);
    final heading = find.text('உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்');
    expect(heading, findsOneWidget);
    expect(
      tester.widget<Text>(heading).style?.fontFamilyFallback,
      contains('NearFixNotoTamil'),
    );
    await tester.tap(englishCard);
    await tester.pumpAndSettle();
    final cancel = find.text(NearFixLocalizations(tamil).cancel);
    await tester.scrollUntilVisible(cancel, 100);
    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('எனது கணக்கு'), findsOneWidget);
    expect(preference.value, tamil);

    await openLanguage(tester);
    await tester.tap(englishCard);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(NearFixLocalizations(tamil).back));
    await tester.pumpAndSettle();
    expect(preference.value, tamil);
    expect(find.byType(CustomerAccountScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tamil applies to notification and chat labels only', (
    tester,
  ) async {
    final preference = NearFixCustomerLocale();
    addTearDown(preference.dispose);
    await preference.save(tamil);
    await tester.pumpWidget(buildApp(preference));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(NearFixLocalizations(tamil).notifications));
    await tester.pumpAndSettle();
    final messages = find.byKey(const ValueKey('filter_messages'));
    await tester.ensureVisible(messages);
    await tester.tap(messages);
    await tester.pumpAndSettle();
    expect(find.text('செய்திகள்'), findsOneWidget);
    expect(find.text('மாதிரிச் செய்தி'), findsNWidgets(3));
    await tester.tap(find.text('Ravi AC Service'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi AC Service'), findsOneWidget);
    expect(find.text('உங்கள் செய்தியை உள்ளிடுங்கள்...'), findsOneWidget);
    expect(
      find.text('Hi! I will arrive at your location by 10:30 AM.'),
      findsOneWidget,
    );
  });

  test(
    'preferences survive reload and unsupported values fall back to English',
    () async {
      final initial = NearFixCustomerLocale();
      final restarted = NearFixCustomerLocale();
      addTearDown(initial.dispose);
      addTearDown(restarted.dispose);
      await initial.load();
      expect(initial.value, english);
      await initial.save(tamil);
      await restarted.load();
      expect(restarted.value, tamil);
      await expectLater(
        restarted.save(const Locale('si')),
        throwsArgumentError,
      );
      expect(restarted.value, tamil);

      SharedPreferences.setMockInitialValues({
        NearFixCustomerLocale.preferenceKey: 'si',
      });
      await restarted.load();
      expect(restarted.value, english);
      expect(
        NearFixLocalizations(tamil)
            .customerText('Untranslated interface label'),
        'Untranslated interface label',
      );
    },
  );
}
