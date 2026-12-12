import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/modules/nearfix/bookings/models/customer_chat.dart';
import 'package:aran/modules/nearfix/home/models/customer_demo_profile.dart';
import 'package:aran/modules/nearfix/home/screens/customer_account_screen.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/notifications/screens/customer_notifications_screen.dart';
import 'package:aran/modules/nearfix/provider_application/provider_application_repository.dart';
import 'package:aran/modules/nearfix/provider_application/provider_application_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProviderApplicationDraft _validDraft() => ProviderApplicationDraft({
  'name': 'Local Applicant',
  'email': 'applicant@example.test',
  'phone': '+94 77 123 4567',
  'address': 'Private address',
  'categories': ['Electrical', 'Carpentry'],
  'experience': '3–5 years',
  'title': 'Electrician',
  'about': 'Residential service experience.',
  'languages': ['English', 'Tamil', 'Sinhala'],
  'district': 'Colombo',
  'city': 'Maharagama',
  'radius': '12',
  'location': 'Maharagama town',
  'days': ['Monday', 'Friday'],
  'start': 540,
  'end': 1020,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CustomerChatSession.renew();
  });

  test('validates, prevents duplicate submissions, and keeps decision history scoped',
      () async {
    var owner = 'account-a';
    final repo = ProviderApplicationRepository(accountId: () => owner);
    final draft = _validDraft();
    await expectLater(repo.submit(draft, acknowledged: false), throwsStateError);
    draft.data['end'] = 300;
    await expectLater(repo.submit(draft, acknowledged: true), throwsStateError);
    final first = repo.submit(_validDraft(), acknowledged: true);
    await expectLater(repo.submit(_validDraft(), acknowledged: true), throwsStateError);
    final pending = await first;
    expect(pending.status, ProviderApplicationStatus.underReview);
    expect(pending.owner, owner);
    await expectLater(repo.submit(_validDraft(), acknowledged: true), throwsStateError);

    await repo.recordDemoDecision(pending.id, approved: false, reason: 'Add experience details.');
    final corrected = repo.current!.draft;
    corrected.data['about'] = 'Five years of electrical repairs.';
    final revision = await repo.submit(corrected, acknowledged: true, replaces: pending.id);
    expect(revision.status, ProviderApplicationStatus.underReview);
    expect(revision.id, isNot(pending.id));
    expect(repo.find(pending.id)!.rejection, 'Add experience details.');
    await repo.recordDemoDecision(revision.id, approved: true);
    await repo.markDecisionRead(revision.id);

    final reloaded = ProviderApplicationRepository(accountId: () => owner);
    await reloaded.load();
    expect(reloaded.current!.status, ProviderApplicationStatus.approved);
    expect(reloaded.current!.decisionRead, isTrue);
    expect(reloaded.current!.draft.text('address'), 'Private address');
    expect(reloaded.history, hasLength(2));

    owner = 'account-b';
    await reloaded.load();
    expect(reloaded.find(revision.id), isNull);
    expect(reloaded.current, isNull);
    await expectLater(reloaded.submit(_validDraft(), acknowledged: true,
        expectedOwner: 'account-a'), throwsStateError);

    final disabled = ProviderApplicationRepository(enabled: false);
    await expectLater(disabled.submit(_validDraft(), acknowledged: true), throwsStateError);
  });

  testWidgets('three steps prefill identity, preserve edits, and submit to pending', (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: CustomerAccountScreen(
      initialProfile: CustomerDemoProfile.localPreview,
      onProfileChanged: (_) => fail('Application must not change the customer profile'),
      onLogoutRequested: () {},
      isDebugPreview: true,
    )));
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          220,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    Finder field(String key) => find.byKey(ValueKey('provider_application_$key'));
    Future<void> enter(String key, String value) async {
      await tester.ensureVisible(field(key));
      await tester.enterText(field(key), value);
      await tester.pumpAndSettle();
    }

    // The "Become a Service Provider" entry is no longer shown in My Account.
    expect(find.text('Become a Service Provider'), findsNothing);
    expect(find.text('Get Started'), findsNothing);
    final accountContext = tester.element(find.byType(CustomerAccountScreen));
    openProviderApplication(accountContext, profile: CustomerDemoProfile.localPreview);
    await tester.pumpAndSettle();
    expect(find.text('Grow with NearFix'), findsOneWidget);
    await tap(find.text('Apply Now'));
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(tester.widget<TextField>(field('name')).controller!.text, 'Stefani');
    expect(tester.widget<TextField>(field('email')).readOnly, isTrue);
    expect(find.text('Date of Birth'), findsNothing);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Continue')).onPressed, isNull);
    await enter('address', 'Private address');
    await tap(find.text('Continue'));
    expect(find.text('Step 2 of 3'), findsOneWidget);
    await tap(field('categories_Electrical'));
    await tap(field('categories_Carpentry'));
    await tap(field('experience'));
    await tap(find.text('Less than 1 year').last);
    await enter('title', 'Electrician');
    await enter('about', 'Local service experience.');
    await tap(field('languages_English'));
    await tap(field('languages_Tamil'));
    await tap(find.byIcon(Icons.arrow_back));
    expect(tester.widget<TextField>(field('address')).controller!.text, 'Private address');
    await tap(find.text('Continue'));
    expect(tester.widget<FilterChip>(field('languages_Tamil')).selected, isTrue);
    await tap(find.text('Continue'));

    expect(find.text('Step 3 of 3'), findsOneWidget);
    expect(find.text('Service Charges'), findsNothing);
    await enter('district', 'Colombo');
    await enter('city', 'Maharagama');
    await enter('radius', '12');
    await enter('location', 'Maharagama town');
    await tap(field('days_Monday'));
    await tap(find.textContaining('Start Time').last);
    await tap(find.text('OK'));
    await tap(find.textContaining('End Time').last);
    await tap(find.text('OK'));
    await tap(find.widgetWithText(ElevatedButton, 'Review Application'));

    expect(find.text('Identity Verification'), findsNothing);
    expect(find.textContaining('Private address'), findsOneWidget);
    await tap(field('edit_professional'));
    await enter('title', 'Residential electrician');
    await tap(find.text('Continue'));
    expect(find.textContaining('Residential electrician'), findsOneWidget);

    final submit = find.widgetWithText(ElevatedButton, 'Submit Application');
    await tester.scrollUntilVisible(
      submit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
    await tap(field('acknowledge'));
    await tap(submit);
    expect(find.text('Application Submitted Successfully!'), findsOneWidget);
    final repo = ProviderApplicationRepository.instance;
    expect(repo.current!.draft.choices('languages'), {'English', 'Tamil'});
    expect(find.textContaining(repo.current!.id), findsOneWidget);
    await tap(find.text('Track Application'));
    await tap(find.text('View Submitted Application'));
    expect(find.text('Submit Application'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    await tap(find.byIcon(Icons.arrow_back));
    await tap(find.text('Back to My Account'));
    expect(find.text('Track Application'), findsOneWidget);
    expect(find.text('Switch to Provider'), findsNothing);
  });

  testWidgets('decision notifications open the matching response and demo approval stays locked', (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = ProviderApplicationRepository.instance;
    final notifications = CustomerNotificationRepository.instance;
    final rejected = await repo.submit(_validDraft(), acknowledged: true);
    await repo.recordDemoDecision(rejected.id, approved: false, reason: 'Add trade details.');
    final accepted = await repo.submit(_validDraft(), acknowledged: true, replaces: rejected.id);
    await repo.recordDemoDecision(accepted.id, approved: true);
    expect(notifications.notifications.where((n) => n.id.startsWith('provider-application:')), hasLength(2));

    await tester.pumpWidget(const MaterialApp(home: CustomerNotificationsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Provider Application Not Approved'));
    await tester.pumpAndSettle();
    expect(find.text('Add trade details.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Provider Application Approved'));
    await tester.pumpAndSettle();
    expect(find.textContaining(accepted.id), findsOneWidget);
    await tester.ensureVisible(find.text('Switch to Provider Mode'));
    await tester.tap(find.text('Switch to Provider Mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Provider Mode'));
    await tester.pumpAndSettle();
    final provider = find.widgetWithText(ElevatedButton, 'Continue as Provider');
    expect(tester.widget<ElevatedButton>(provider).onPressed, isNull);
    expect(find.textContaining('requires authorized access'), findsOneWidget);
    expect(repo.current!.decisionRead, isTrue);
  });
  testWidgets('approved account returns through the existing customer home route', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = ProviderApplicationRepository.instance;
    final application = await repo.submit(_validDraft(), acknowledged: true);
    await repo.recordDemoDecision(application.id, approved: true);
    final router = GoRouter(initialLocation: '/account-test', routes: [
      GoRoute(path: '/account-test', builder: (_, _) => CustomerAccountScreen(
        initialProfile: CustomerDemoProfile.localPreview,
        onProfileChanged: (_) => fail('Mode switching must not change the profile'),
        onLogoutRequested: () {},
        isDebugPreview: true,
      )),
      GoRoute(path: '/nearfix/home', builder: (_, _) => const NearfixHomeScreen()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Approved Provider'), findsOneWidget);
    final switchButton = find.text('Switch to Provider');
    await tester.scrollUntilVisible(switchButton, 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(switchButton);
    await tester.pumpAndSettle();
    expect(find.text('Switch Account Mode'), findsWidgets);
    await tester.tap(find.text('Continue as Customer'));
    await tester.pumpAndSettle();
    expect(find.byType(NearfixHomeScreen), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/nearfix/home');
  });
}
