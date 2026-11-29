import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  Widget buildTestableWelcomeScreen({
    VoidCallback? onGetStartedPressed,
  }) {
    return MaterialApp(
      home: WelcomeScreen(
        onGetStartedPressed: onGetStartedPressed,
      ),
    );
  }

  Widget buildRoutedApp({String initialLocation = AppRoutes.welcome}) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('WelcomeScreen Refined Composition Tests', () {
    testWidgets(
      'renders Welcome Screen layout, logo, Tamil name, full-width hero, and Get Started action',
      (tester) async {
        await tester.pumpWidget(buildTestableWelcomeScreen());

        // 1. Logo emblem & size verification
        final logoFinder = find.byType(AranLogo);
        expect(logoFinder, findsOneWidget);
        final aranLogoWidget = tester.widget<AranLogo>(logoFinder);
        expect(aranLogoWidget.height, equals(110.0));

        // 2. Images verification (Logo, Hero, and Decorative Accents)
        final imageFinders = find.byType(Image);
        expect(imageFinders, findsWidgets);

        final assetImages = tester
            .widgetList<Image>(imageFinders)
            .map((img) => img.image)
            .whereType<AssetImage>()
            .map((asset) => asset.assetName)
            .toList();

        expect(assetImages, contains(AppAssets.logo));
        expect(assetImages, contains(AppAssets.aranTamilWordmark));
        expect(assetImages, contains(AppAssets.welcomeHero));
        expect(assetImages, contains(AppAssets.welcomeTopLeft));
        expect(assetImages, contains(AppAssets.welcomeRightAccent));
        expect(assetImages, contains(AppAssets.welcomeBottomLeft));

        // 3. Tamil wordmark image verification & absence of extra brand text
        final wordmarkFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  AppAssets.aranTamilWordmark,
        );
        expect(wordmarkFinder, findsOneWidget);
        final wordmarkWidget = tester.widget<Image>(wordmarkFinder);
        expect(wordmarkWidget.width, equals(160.0));
        expect(wordmarkWidget.fit, equals(BoxFit.contain));
        expect(wordmarkWidget.semanticLabel, equals('அரண்'));

        expect(find.text('ARAN'), findsNothing);

        // 4. Headline verification
        final headlineFinder =
            find.text('Nearby Services.\nDisaster Assistance.');
        expect(headlineFinder, findsOneWidget);
        final headlineWidget = tester.widget<Text>(headlineFinder);
        expect(headlineWidget.style?.fontSize, equals(31.0));
        expect(headlineWidget.style?.fontWeight, equals(FontWeight.w800));
        expect(headlineWidget.style?.color, equals(AppColors.darkNavy));
        expect(headlineWidget.style?.height, equals(1.15));
        expect(headlineWidget.style?.fontFamily, equals('Poppins'));

        // 5. Description completely removed
        expect(
          find.text(
            'Find nearby professionals and access disaster assistance information.',
          ),
          findsNothing,
        );

        // 6. Single primary action button: Get Started ->
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        // 7. Verification of REMOVED buttons and old content
        expect(find.text('Login'), findsNothing);
        expect(find.text('Create Account'), findsNothing);
        expect(find.text('Emergency Help.\nEmergency Support.'), findsNothing);
        expect(
          find.text('A safety support app for\nimmediate help, at any time.'),
          findsNothing,
        );
        expect(find.text('24/7 Rapid Response Network'), findsNothing);
        expect(find.byIcon(Icons.shield_rounded), findsNothing);
        expect(find.byIcon(Icons.medical_services_rounded), findsNothing);
        expect(find.byIcon(Icons.flash_on_rounded), findsNothing);
      },
    );

    testWidgets(
      'triggers onGetStartedPressed callback when Get Started button is tapped',
      (tester) async {
        bool getStartedTapped = false;

        await tester.pumpWidget(
          buildTestableWelcomeScreen(
            onGetStartedPressed: () => getStartedTapped = true,
          ),
        );

        await tester.ensureVisible(find.text('Get Started'));
        await tester.tap(find.text('Get Started'));
        await tester.pump();

        expect(getStartedTapped, isTrue);
      },
    );

    testWidgets(
      'navigates to Login screen via GoRouter when Get Started is tapped',
      (tester) async {
        await tester.pumpWidget(buildRoutedApp());
        await tester.pumpAndSettle();

        expect(find.byType(WelcomeScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Get Started'));
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Welcome Back!'), findsOneWidget);
      },
    );

    group('Responsive and Overflow Tests', () {
      testWidgets(
        'renders cleanly on target 412 x 915 logical pixels without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestableWelcomeScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
          expect(
            find.text('Nearby Services.\nDisaster Assistance.'),
            findsOneWidget,
          );
          expect(find.text('Get Started'), findsOneWidget);
          expect(find.text('Login'), findsNothing);
          expect(find.text('Create Account'), findsNothing);
        },
      );

      testWidgets(
        'renders cleanly on compact screen 320 x 568 without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestableWelcomeScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
          expect(
            find.text('Nearby Services.\nDisaster Assistance.'),
            findsOneWidget,
          );
          expect(find.text('Get Started'), findsOneWidget);
        },
      );

      testWidgets(
        'renders centered mobile layout on desktop Chrome 1280 x 800',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestableWelcomeScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(ConstrainedBox), findsWidgets);
          expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
          expect(find.text('Get Started'), findsOneWidget);
        },
      );
    });
  });
}
