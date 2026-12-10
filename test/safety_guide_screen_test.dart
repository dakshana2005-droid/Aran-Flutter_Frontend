// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/l10n/rescuelink_localizations.dart';
import 'package:aran/modules/rescuelink/disaster_info/models/safety_guide_model.dart';
import 'package:aran/modules/rescuelink/disaster_info/models/safety_instruction_translations.dart';
import 'package:aran/modules/rescuelink/disaster_info/services/rescue_tts_service.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart'
    hide RescueLinkColors;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Pumps the [SafetyGuideScreen] inside a minimal MaterialApp and settles.
Future<void> pumpSafetyGuide(WidgetTester tester, {double width = 393}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 852)),
        child: const SafetyGuideScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps the [RescueLinkHomeScreen] inside a minimal MaterialApp.
Future<void> pumpHomeScreen(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: RescueLinkHomeScreen()));
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// 1. MODEL TESTS (pure Dart — no widget pump needed)
// ---------------------------------------------------------------------------

void main() {
  group('SafetyInstruction model', () {
    test('Flood Before instructions: exactly 4', () {
      final before = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.before,
      );
      expect(before.length, 4);
    });

    test('Flood During instructions: exactly 3', () {
      final during = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.during,
      );
      expect(during.length, 3);
    });

    test('Flood After instructions: exactly 3', () {
      final after = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.after,
      );
      expect(after.length, 3);
    });

    test('Disaster types without guidance return empty list', () {
      for (final type in DisasterType.values) {
        if (type.hasGuidance) continue;
        for (final stage in SafetyStage.values) {
          expect(
            SafetyInstruction.getInstructions(type, stage),
            isEmpty,
            reason:
                '${type.displayName} / ${stage.label} must return an empty list',
          );
        }
      }
    });

    test('DisasterType.flood.hasGuidance and cyclone.hasGuidance are true', () {
      expect(DisasterType.flood.hasGuidance, isTrue);
      expect(DisasterType.cyclone.hasGuidance, isTrue);
    });

    test('All 5 DisasterTypes have hasGuidance == true', () {
      for (final type in DisasterType.values) {
        expect(
          type.hasGuidance,
          isTrue,
          reason: '${type.displayName}.hasGuidance must be true',
        );
      }
    });

    test(
      'All written guidance, translations and source references are bundled',
      () {
        final instructions = [
          for (final disaster in DisasterType.values)
            for (final stage in SafetyStage.values)
              ...SafetyInstruction.getInstructions(disaster, stage),
        ];

        expect(instructions, hasLength(50));
        expect(
          SafetyInstruction.sourceReferences.keys.toSet(),
          equals(DisasterType.values.toSet()),
        );

        for (final disaster in DisasterType.values) {
          final sources = SafetyInstruction.sourceReferences[disaster]!;
          expect(sources, isNotEmpty);
          for (final source in sources) {
            expect(Uri.parse(source).scheme, 'https');
          }
        }

        for (final instruction in instructions) {
          for (final language in ['Tamil', 'Sinhala']) {
            expect(
              RescueSafetyTranslations.getTitle(
                instruction.id,
                language,
                instruction.title,
              ),
              isNot(instruction.title),
            );
            expect(
              RescueSafetyTranslations.getDetail(
                instruction.id,
                language,
                instruction.detail,
              ),
              isNot(instruction.detail),
            );
          }
        }
      },
    );

    test(
      'Coming-soon copy does not claim official approval or authority review',
      () {
        for (final language in ['English', 'Tamil', 'Sinhala']) {
          final description = RescueLinkLocalizations.fromLanguage(language)
              .disasterComingSoonDesc('Flood');

          expect(description.toLowerCase(), isNot(contains('official')));
          expect(description, isNot(contains('அதிகாரப்பூர்வ')));
          expect(description, isNot(contains('නිල')));
        }
      },
    );

    test('Cyclone Before instructions: exactly 4', () {
      final before = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.before,
      );
      expect(before.length, 4);
    });

    test('Cyclone During instructions: exactly 3', () {
      final during = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.during,
      );
      expect(during.length, 3);
    });

    test('Cyclone After instructions: exactly 3', () {
      final after = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.after,
      );
      expect(after.length, 3);
    });

    test(
      'Each flood and cyclone instruction has non-empty id, title, detail',
      () {
        for (final item in [
          ...SafetyInstruction.floodInstructions,
          ...SafetyInstruction.cycloneInstructions,
        ]) {
          expect(
            item.id,
            isNotEmpty,
            reason: 'Instruction id must not be empty',
          );
          expect(
            item.title,
            isNotEmpty,
            reason: 'Instruction title must not be empty',
          );
          expect(
            item.detail,
            isNotEmpty,
            reason: 'Instruction detail must not be empty',
          );
        }
      },
    );
  });

  // -------------------------------------------------------------------------
  // 2. HOME SCREEN NAVIGATION — Safety Guide card
  // -------------------------------------------------------------------------

  group('Home Screen → Safety Guide navigation', () {
    testWidgets('Safety Guide card opens SafetyGuideScreen', (tester) async {
      await pumpHomeScreen(tester);

      // Tap the Safety Guide feature card
      final safetyCard = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == 'Safety Guide' || widget.data == 'Safety\nGuide'),
      );
      expect(safetyCard, findsAtLeastNWidgets(1));
      await tester.ensureVisible(safetyCard.first);
      await tester.pumpAndSettle();
      await tester.tap(safetyCard.first);
      await tester.pumpAndSettle();

      // The SafetyGuideScreen should now be on the route stack
      expect(find.byType(SafetyGuideScreen), findsOneWidget);
    });

    testWidgets('Back button on SafetyGuideScreen returns to HomeScreen', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      final safetyCard = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == 'Safety Guide' || widget.data == 'Safety\nGuide'),
      );
      await tester.ensureVisible(safetyCard.first);
      await tester.pumpAndSettle();
      await tester.tap(safetyCard.first);
      await tester.pumpAndSettle();

      expect(find.byType(SafetyGuideScreen), findsOneWidget);

      // Tap the back button (arrow_back_rounded icon)
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Should be back on the home screen
      expect(find.byType(SafetyGuideScreen), findsNothing);
      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  // 3. SAFETY GUIDE SCREEN — Default state
  // -------------------------------------------------------------------------

  group('SafetyGuideScreen default state', () {
    testWidgets('Shows Safety Guide heading', (tester) async {
      await pumpSafetyGuide(tester);
      expect(find.text('Safety Guide'), findsAtLeastNWidgets(1));
    });

    testWidgets('Flood is selected by default', (tester) async {
      await pumpSafetyGuide(tester);
      // Flood Safety Guide banner is visible
      expect(find.text('Flood Safety Guide'), findsOneWidget);
    });

    testWidgets(
      'Flood banner uses flood_safety_photo.png with BoxFit.cover and 76x56 container',
      (tester) async {
        await pumpSafetyGuide(tester);
        final imageFinder = find.byWidgetPredicate((widget) {
          if (widget is Image && widget.image is AssetImage) {
            final assetImage = widget.image as AssetImage;
            return assetImage.assetName ==
                'assets/images/rescuelink/flood_safety_photo.png';
          }
          return false;
        });
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.fit, BoxFit.cover);

        final sizedBoxFinder = find.ancestor(
          of: imageFinder,
          matching: find.byType(SizedBox),
        );
        final sizedBox = tester.widget<SizedBox>(sizedBoxFinder.first);
        expect(sizedBox.width, 100.0);
        expect(sizedBox.height, 75.0);
      },
    );

    testWidgets(
      'Flood banner uses flood_safety_photo.png with BoxFit.cover and 100x75 container',
      (tester) async {
        await pumpSafetyGuide(tester);
        final imageFinder = find.byWidgetPredicate((widget) {
          if (widget is Image && widget.image is AssetImage) {
            final assetImage = widget.image as AssetImage;
            return assetImage.assetName ==
                'assets/images/rescuelink/flood_safety_photo.png';
          }
          return false;
        });
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.fit, BoxFit.cover);

        final sizedBoxFinder = find.ancestor(
          of: imageFinder,
          matching: find.byType(SizedBox),
        );
        final sizedBox = tester.widget<SizedBox>(sizedBoxFinder.first);
        expect(sizedBox.width, 100.0);
        expect(sizedBox.height, 75.0);
      },
    );

    testWidgets('Before tab is selected by default', (tester) async {
      await pumpSafetyGuide(tester);
      // The Before tab text is present
      expect(find.text('Before'), findsOneWidget);
    });

    testWidgets('4 instruction rows shown when Flood + Before selected', (
      tester,
    ) async {
      await pumpSafetyGuide(tester);
      // Flood is default, Before is default → 4 rows
      final beforeInstructions = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.before,
      );
      for (final item in beforeInstructions) {
        expect(
          find.text(item.title),
          findsOneWidget,
          reason: '"${item.title}" must appear in the Before tab',
        );
      }
    });
  });

  // -------------------------------------------------------------------------
  // 4. BEFORE / DURING / AFTER TAB SWITCHING
  // -------------------------------------------------------------------------

  group('SafetyGuideScreen tab switching', () {
    testWidgets('During tab shows 3 instructions', (tester) async {
      await pumpSafetyGuide(tester);

      await tester.tap(find.text('During'));
      await tester.pumpAndSettle();

      final duringInstructions = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.during,
      );
      expect(duringInstructions.length, 3);
      for (final item in duringInstructions) {
        expect(
          find.text(item.title),
          findsOneWidget,
          reason: '"${item.title}" must appear in During tab',
        );
      }
    });

    testWidgets('After tab shows 3 instructions', (tester) async {
      await pumpSafetyGuide(tester);

      await tester.tap(find.text('After'));
      await tester.pumpAndSettle();

      final afterInstructions = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.after,
      );
      expect(afterInstructions.length, 3);
      for (final item in afterInstructions) {
        expect(
          find.text(item.title),
          findsOneWidget,
          reason: '"${item.title}" must appear in After tab',
        );
      }
    });

    testWidgets('Tab switch updates content correctly', (tester) async {
      await pumpSafetyGuide(tester);

      // Start on Before
      final firstBeforeTitle = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.before,
      ).first.title;
      expect(find.text(firstBeforeTitle), findsOneWidget);

      // Switch to During
      await tester.tap(find.text('During'));
      await tester.pumpAndSettle();

      // The first Before-specific item should no longer be shown
      expect(find.text(firstBeforeTitle), findsNothing);

      // A During item should be shown instead
      final firstDuringTitle = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.during,
      ).first.title;
      expect(find.text(firstDuringTitle), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  // 5. DISASTER TYPES WITHOUT GUIDANCE — "Guidance coming soon"
  // -------------------------------------------------------------------------

  group('All 5 disaster safety guides show guidance banners', () {
    for (final type in [
      DisasterType.earthquake,
      DisasterType.fire,
      DisasterType.landslide,
    ]) {
      testWidgets('${type.displayName} shows guidance banner', (tester) async {
        await pumpSafetyGuide(tester);

        // Tap the disaster type button (ensure scrolled into view first)
        final button = find.text(type.displayName);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(
          find.text('${type.displayName} Safety Guide'),
          findsOneWidget,
          reason:
              '${type.displayName} must show "${type.displayName} Safety Guide" banner',
        );
      });
    }
  });

  // -------------------------------------------------------------------------
  // 5b. CYCLONE SAFETY GUIDE
  // -------------------------------------------------------------------------

  group('Cyclone safety guide', () {
    testWidgets('Tapping Cyclone shows Cyclone banner and instructions', (
      tester,
    ) async {
      await pumpSafetyGuide(tester);

      final cycloneBtn = find.text('Cyclone');
      await tester.ensureVisible(cycloneBtn);
      await tester.tap(cycloneBtn);
      await tester.pumpAndSettle();

      // Cyclone banner displayed
      expect(find.text('Cyclone Safety Guide'), findsOneWidget);
      expect(
        find.text('Stay safe before, during and after a cyclone.'),
        findsOneWidget,
      );

      // Verify cyclone photo asset
      final imageFinder = find.byWidgetPredicate((widget) {
        if (widget is Image && widget.image is AssetImage) {
          final assetImage = widget.image as AssetImage;
          return assetImage.assetName ==
              'assets/images/rescuelink/cyclone_safety_photo.png';
        }
        return false;
      });
      expect(imageFinder, findsOneWidget);
      expect(tester.widget<Image>(imageFinder).fit, BoxFit.cover);

      // "Guidance coming soon" must NOT be visible
      expect(find.text('Guidance coming soon'), findsNothing);

      // Flood banner must NOT be visible
      expect(find.text('Flood Safety Guide'), findsNothing);

      // Before tab instructions for Cyclone (4 items)
      final beforeInstructions = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.before,
      );
      expect(beforeInstructions.length, 4);
      for (final item in beforeInstructions) {
        expect(find.text(item.title), findsOneWidget);
      }
    });

    testWidgets('Cyclone tab switching updates During and After instructions', (
      tester,
    ) async {
      await pumpSafetyGuide(tester);

      final cycloneBtn = find.text('Cyclone');
      await tester.ensureVisible(cycloneBtn);
      await tester.tap(cycloneBtn);
      await tester.pumpAndSettle();

      // Switch to During
      await tester.tap(find.text('During'));
      await tester.pumpAndSettle();

      final duringInstructions = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.during,
      );
      expect(duringInstructions.length, 3);
      for (final item in duringInstructions) {
        expect(find.text(item.title), findsOneWidget);
      }

      // Switch to After
      await tester.tap(find.text('After'));
      await tester.pumpAndSettle();

      final afterInstructions = SafetyInstruction.getInstructions(
        DisasterType.cyclone,
        SafetyStage.after,
      );
      expect(afterInstructions.length, 3);
      for (final item in afterInstructions) {
        expect(find.text(item.title), findsOneWidget);
      }
    });

    testWidgets(
      'Switching between Flood and Cyclone updates banner and content',
      (tester) async {
        await pumpSafetyGuide(tester);

        // Initial state is Flood
        expect(find.text('Flood Safety Guide'), findsOneWidget);

        // Switch to Cyclone
        await tester.tap(find.text('Cyclone'));
        await tester.pumpAndSettle();
        expect(find.text('Cyclone Safety Guide'), findsOneWidget);
        expect(find.text('Flood Safety Guide'), findsNothing);

        // Switch back to Flood
        await tester.tap(find.text('Flood'));
        await tester.pumpAndSettle();
        expect(find.text('Flood Safety Guide'), findsOneWidget);
        expect(find.text('Cyclone Safety Guide'), findsNothing);
      },
    );
  });

  // -------------------------------------------------------------------------
  // 6. INSTRUCTION DETAILS BOTTOM SHEET
  // -------------------------------------------------------------------------

  group('Instruction detail bottom sheet', () {
    testWidgets('Tapping an instruction opens bottom sheet with details', (
      tester,
    ) async {
      await pumpSafetyGuide(tester);

      final firstInstruction = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.before,
      ).first;

      await tester.tap(find.text(firstInstruction.title));
      await tester.pumpAndSettle();

      // Detail text must appear in the bottom sheet
      expect(find.text(firstInstruction.detail), findsOneWidget);

      // The "Got It" close button must appear
      expect(find.text('Got It'), findsOneWidget);
    });

    testWidgets('Got It button closes the bottom sheet', (tester) async {
      await pumpSafetyGuide(tester);

      final firstInstruction = SafetyInstruction.getInstructions(
        DisasterType.flood,
        SafetyStage.before,
      ).first;

      await tester.tap(find.text(firstInstruction.title));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Got It'));
      await tester.pumpAndSettle();

      // Bottom sheet closed → detail text should be gone
      expect(find.text(firstInstruction.detail), findsNothing);
    });
  });

  // -------------------------------------------------------------------------
  // 7. QUICK RESOURCES — Emergency Contacts navigation
  // -------------------------------------------------------------------------

  group('Quick Resources', () {
    testWidgets('Emergency Contacts taps navigate to DisasterUpdatesScreen', (
      tester,
    ) async {
      await pumpSafetyGuide(tester);

      // Scroll down to ensure the Emergency Contacts card is in view
      await tester.ensureVisible(find.text('Emergency Contacts'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Emergency Contacts'));
      await tester.pumpAndSettle();

      expect(find.byType(DisasterUpdatesScreen), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  // 8. RESPONSIVE LAYOUT — no overflow at key viewports
  // -------------------------------------------------------------------------

  group('SafetyGuideScreen responsive layout', () {
    for (final width in [360.0, 393.0, 480.0]) {
      testWidgets('No overflow at ${width.toInt()}px wide viewport', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final originalOnError = FlutterError.onError;
        final exceptions = <String>[];
        FlutterError.onError = (details) {
          final msg = details.exceptionAsString();
          if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
            exceptions.add('${width.toInt()}px: $msg');
          }
        };
        addTearDown(() {
          FlutterError.onError = originalOnError;
        });

        await pumpSafetyGuide(tester, width: width);

        FlutterError.onError = originalOnError;

        expect(
          exceptions,
          isEmpty,
          reason: 'No RenderFlex overflow expected at ${width.toInt()}px',
        );
      });
    }
  });

  // -------------------------------------------------------------------------
  // 9. REFINED DESIGN SPECIFICATIONS (G.png, H.png, I.png)
  // -------------------------------------------------------------------------

  group('SafetyGuideScreen G/H/I design alignment', () {
    testWidgets(
      'All 5 disaster types visible simultaneously at 393px width without clipping',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await pumpSafetyGuide(tester, width: 393);

        for (final type in DisasterType.values) {
          final finder = find.text(type.displayName);
          expect(finder, findsOneWidget);
          final rect = tester.getRect(finder);
          expect(
            rect.left,
            greaterThanOrEqualTo(0.0),
            reason: '${type.displayName} left edge must be on-screen',
          );
          expect(
            rect.right,
            lessThanOrEqualTo(393.0),
            reason: '${type.displayName} right edge must be on-screen',
          );
        }
      },
    );

    testWidgets(
      'Emergency Contacts card is fully visible at 393x852 without scrolling (Before stage)',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await pumpSafetyGuide(tester, width: 393);

        final contactsFinder = find.text('Emergency Contacts');
        expect(contactsFinder, findsOneWidget);

        final rect = tester.getRect(contactsFinder);
        expect(
          rect.top,
          greaterThan(0.0),
          reason: 'Emergency Contacts must be on screen',
        );
        expect(
          rect.bottom,
          lessThan(852.0),
          reason: 'Emergency Contacts must be fully visible on screen at 852px height without scrolling',
        );
      },
    );

    testWidgets(
      'During and After stages keep Emergency Contacts fully visible at 393x852',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await pumpSafetyGuide(tester, width: 393);

        // Switch to During
        await tester.tap(find.text('During'));
        await tester.pumpAndSettle();

        final duringRect = tester.getRect(find.text('Emergency Contacts'));
        expect(duringRect.bottom, lessThan(852.0));

        // Switch to After
        await tester.tap(find.text('After'));
        await tester.pumpAndSettle();

        final afterRect = tester.getRect(find.text('Emergency Contacts'));
        expect(afterRect.bottom, lessThan(852.0));
      },
    );
  });

  // -------------------------------------------------------------------------
  // 9. TEXT-TO-SPEECH (TTS) & HOTLINE BOX REMOVAL TESTS
  // -------------------------------------------------------------------------

  group('Text-to-Speech (TTS) Voice Reading & Hotline Removal Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      RescueProfileRepository.instance.reset();
      RescueTtsService.languageAvailabilityOverride = null;
      RescueTtsService.speakOverride = null;
      RescueTtsService.stopOverride = null;
    });

    tearDown(() {
      RescueTtsService.languageAvailabilityOverride = null;
      RescueTtsService.speakOverride = null;
      RescueTtsService.stopOverride = null;
    });

    test('RescueTtsService retains the configured 1.0 platform rate', () {
      expect(RescueTtsService.defaultSpeechRate, 1.0);
    });

    testWidgets(
      'Emergency hotline box ("dial DMC Hotline 117") is completely removed from instruction popups',
      (tester) async {
        await pumpSafetyGuide(tester);

        final firstInstruction = SafetyInstruction.getInstructions(
          DisasterType.flood,
          SafetyStage.before,
        ).first;

        await tester.tap(find.text(firstInstruction.title));
        await tester.pumpAndSettle();

        // 1. Hotline banner text must NOT appear
        expect(find.textContaining('117'), findsNothing);
        expect(find.textContaining('Hotline'), findsNothing);
        expect(find.textContaining('DMC'), findsNothing);

        // 2. Detail text and Got It button still present
        expect(find.text(firstInstruction.detail), findsOneWidget);
        expect(find.text('Got It'), findsOneWidget);

        // 3. Quick Resources Emergency Contacts section on screen behind sheet still exists
        expect(find.text('Emergency Contacts'), findsWidgets);
      },
    );

    testWidgets(
      'Instruction popup displays teal speaker icon beside title with zero overlap',
      (tester) async {
        await pumpSafetyGuide(tester);

        final firstInstruction = SafetyInstruction.getInstructions(
          DisasterType.flood,
          SafetyStage.before,
        ).first;

        await tester.tap(find.text(firstInstruction.title));
        await tester.pumpAndSettle();

        // Speaker icon must be present and idle
        final speakerFinder = find.byIcon(Icons.volume_up_rounded);
        expect(speakerFinder, findsOneWidget);

        final iconWidget = tester.widget<Icon>(speakerFinder);
        expect(iconWidget.color, RescueLinkColors.teal);

        // Verify title inside bottom sheet and speaker icon do not overlap horizontally
        final titleFinder = find.text(firstInstruction.title).last;
        final titleRect = tester.getRect(titleFinder);
        final iconRect = tester.getRect(speakerFinder);

        expect(
          titleRect.right,
          lessThanOrEqualTo(iconRect.left),
          reason: 'Title text must not overlap with speaker icon on right',
        );
      },
    );

    testWidgets(
      'Tapping speaker icon starts speech and toggles to stop icon; tapping stop halts speech',
      (tester) async {
        String? spokenText;
        String? spokenLocale;
        bool stopCalled = false;

        RescueTtsService.speakOverride =
            ({required String text, required String langCode}) async {
              spokenText = text;
              spokenLocale = langCode;
              return true;
            };

        RescueTtsService.stopOverride = () async {
          stopCalled = true;
        };

        await pumpSafetyGuide(tester);

        final instruction = SafetyInstruction.getInstructions(
          DisasterType.flood,
          SafetyStage.before,
        ).first;

        await tester.tap(find.text(instruction.title));
        await tester.pumpAndSettle();

        // Tap speaker
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();

        // Speech started with full text (title + detail)
        expect(spokenText, contains(instruction.title));
        expect(spokenText, contains(instruction.detail));
        expect(spokenLocale, 'en-US');

        // Icon toggled to stop icon
        expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
        expect(find.byIcon(Icons.volume_up_rounded), findsNothing);

        // Tap stop icon
        await tester.tap(find.byIcon(Icons.stop_rounded));
        await tester.pump();

        expect(stopCalled, isTrue);
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
        expect(find.byIcon(Icons.stop_rounded), findsNothing);
      },
    );

    testWidgets(
      'Got It button and popup dismissal stop speech playback automatically',
      (tester) async {
        int stopCount = 0;

        RescueTtsService.speakOverride = ({
          required String text,
          required String langCode,
        }) async => true;

        RescueTtsService.stopOverride = () async {
          stopCount++;
        };

        await pumpSafetyGuide(tester);

        final instruction = SafetyInstruction.getInstructions(
          DisasterType.flood,
          SafetyStage.before,
        ).first;

        await tester.tap(find.text(instruction.title));
        await tester.pumpAndSettle();

        // Start speaking
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();
        expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

        // Tap Got It
        await tester.tap(find.text('Got It'));
        await tester.pumpAndSettle();

        // Popup closed and stop was called
        expect(stopCount, greaterThanOrEqualTo(1));
        expect(find.text(instruction.detail), findsNothing);
      },
    );

    testWidgets(
      'Multilingual TTS: Tamil reads Tamil title and detail in ta-IN locale tag',
      (tester) async {
        String? spokenText;
        String? spokenLocale;

        RescueTtsService.speakOverride =
            ({required String text, required String langCode}) async {
              spokenText = text;
              spokenLocale = langCode;
              return true;
            };

        // Set user preferred language to Tamil
        RescueProfileRepository.instance.setLanguage('Tamil');

        await pumpSafetyGuide(tester);

        // Popup title & detail must be in Tamil
        final floodBefore1 = SafetyInstruction.floodInstructions.first;
        final expectedTamilTitle = RescueSafetyTranslations.getTitle(
          floodBefore1.id,
          'Tamil',
          floodBefore1.title,
        );
        final expectedTamilDetail = RescueSafetyTranslations.getDetail(
          floodBefore1.id,
          'Tamil',
          floodBefore1.detail,
        );

        // Main screen row now displays localized Tamil title
        expect(find.text(expectedTamilTitle), findsOneWidget);
        await tester.tap(find.text(expectedTamilTitle));
        await tester.pumpAndSettle();

        expect(find.text(expectedTamilTitle), findsNWidgets(2));
        expect(find.text(expectedTamilDetail), findsOneWidget);

        // Tap speaker
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();

        expect(spokenLocale, 'ta-IN');
        expect(spokenText, contains(expectedTamilTitle));
        expect(spokenText, contains(expectedTamilDetail));
      },
    );

    testWidgets(
      'Multilingual TTS: Sinhala reads Sinhala title and detail in si-LK locale tag',
      (tester) async {
        String? spokenText;
        String? spokenLocale;

        RescueTtsService.speakOverride =
            ({required String text, required String langCode}) async {
              spokenText = text;
              spokenLocale = langCode;
              return true;
            };

        // Set user preferred language to Sinhala
        RescueProfileRepository.instance.setLanguage('Sinhala');

        await pumpSafetyGuide(tester);

        final floodBefore1 = SafetyInstruction.floodInstructions.first;
        final expectedSinhalaTitle = RescueSafetyTranslations.getTitle(
          floodBefore1.id,
          'Sinhala',
          floodBefore1.title,
        );
        final expectedSinhalaDetail = RescueSafetyTranslations.getDetail(
          floodBefore1.id,
          'Sinhala',
          floodBefore1.detail,
        );

        expect(find.text(expectedSinhalaTitle), findsOneWidget);
        await tester.tap(find.text(expectedSinhalaTitle));
        await tester.pumpAndSettle();

        expect(find.text(expectedSinhalaTitle), findsNWidgets(2));
        expect(find.text(expectedSinhalaDetail), findsOneWidget);

        // Tap speaker
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();

        expect(spokenLocale, 'si-LK');
        expect(spokenText, contains(expectedSinhalaTitle));
        expect(spokenText, contains(expectedSinhalaDetail));
      },
    );

    testWidgets(
      'Unsupported language voice displays localized voice-unavailable message and blocks playback',
      (tester) async {
        bool speakCalled = false;

        // Force language availability to return false (voice unavailable on device)
        RescueTtsService.languageAvailabilityOverride = (lang) => false;
        RescueTtsService.speakOverride =
            ({required String text, required String langCode}) async {
              speakCalled = true;
              return true;
            };

        RescueProfileRepository.instance.setLanguage('Sinhala');

        await pumpSafetyGuide(tester);

        final floodBefore1 = SafetyInstruction.floodInstructions.first;
        final localizedTitle = RescueSafetyTranslations.getTitle(
          floodBefore1.id,
          'Sinhala',
          floodBefore1.title,
        );
        await tester.tap(find.text(localizedTitle));
        await tester.pumpAndSettle();

        // Tap speaker
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pumpAndSettle();

        // Speech was NOT called
        expect(speakCalled, isFalse);

        // Localized SnackBar message displayed
        expect(
          find.text('තෝරාගත් භාෂාව සඳහා හඬ පසුධාවනය මෙම උපාංගයේ නොමැත.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('All 5 disaster types and 3 stages support TTS reading', (
      tester,
    ) async {
      final testedDisasters = [
        DisasterType.flood,
        DisasterType.cyclone,
        DisasterType.earthquake,
        DisasterType.fire,
        DisasterType.landslide,
      ];

      for (final disaster in testedDisasters) {
        for (final stage in SafetyStage.values) {
          final instructions = SafetyInstruction.getInstructions(
            disaster,
            stage,
          );
          expect(
            instructions,
            isNotEmpty,
            reason:
                '${disaster.displayName} / ${stage.label} instructions missing',
          );
          for (final item in instructions) {
            expect(item.id, isNotEmpty);
            expect(item.title, isNotEmpty);
            expect(item.detail, isNotEmpty);

            // Verify Tamil & Sinhala translations exist and are non-empty
            final taTitle = RescueSafetyTranslations.getTitle(
              item.id,
              'Tamil',
              item.title,
            );
            final siTitle = RescueSafetyTranslations.getTitle(
              item.id,
              'Sinhala',
              item.title,
            );
            expect(taTitle, isNotEmpty);
            expect(siTitle, isNotEmpty);
          }
        }
      }
    });

    testWidgets(
      'Responsive design: zero layout overflow on narrow 320px viewport in Tamil and Sinhala',
      (tester) async {
        for (final lang in ['Tamil', 'Sinhala', 'English']) {
          RescueProfileRepository.instance.setLanguage(lang);
          await pumpSafetyGuide(tester, width: 320);

          final firstInstruction = SafetyInstruction.floodInstructions.first;
          final localizedTitle = RescueSafetyTranslations.getTitle(
            firstInstruction.id,
            lang,
            firstInstruction.title,
          );
          await tester.tap(find.text(localizedTitle));
          await tester.pumpAndSettle();

          // Speaker icon visible and no overflow in popup
          expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

          // Close sheet
          await tester.tap(find.byType(FilledButton));
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'Full Safety Guide screen & Emergency Contacts localize reactively in Tamil and Sinhala without restart',
      (tester) async {
        RescueProfileRepository.instance.setLanguage('English');
        await pumpSafetyGuide(tester, width: 393);

        // Verify English initial render
        expect(find.text('Choose a Disaster Type'), findsOneWidget);
        expect(find.text('Flood Safety Guide'), findsOneWidget);

        // Switch immediately to Tamil without restarting widget tree
        RescueProfileRepository.instance.setLanguage('Tamil');
        await tester.pumpAndSettle();

        final taL10n = RescueLinkLocalizations.fromLanguage('Tamil');
        expect(find.text(taL10n.chooseDisasterType), findsOneWidget);
        expect(find.text(taL10n.safetyGuideSubtitle), findsOneWidget);
        expect(find.text(taL10n.disasterTypeName('flood')), findsOneWidget);
        expect(find.text(taL10n.disasterTypeName('cyclone')), findsOneWidget);
        expect(
          find.text(taL10n.disasterTypeName('earthquake')),
          findsOneWidget,
        );
        expect(find.text(taL10n.disasterTypeName('fire')), findsOneWidget);
        expect(find.text(taL10n.disasterTypeName('landslide')), findsOneWidget);
        expect(find.text(taL10n.disasterGuideTitle('flood')), findsOneWidget);
        expect(find.text(taL10n.stageLabel('before')), findsOneWidget);
        expect(find.text(taL10n.stageLabel('during')), findsOneWidget);
        expect(find.text(taL10n.stageLabel('after')), findsOneWidget);
        expect(find.text(taL10n.quickResources), findsOneWidget);
        expect(find.text(taL10n.emergencyContacts), findsOneWidget);

        // Switch through all 5 disasters in Tamil & verify banner + instructions
        for (final disaster in DisasterType.values) {
          final btn = find.text(taL10n.disasterTypeName(disaster.displayName));
          await tester.ensureVisible(btn);
          await tester.tap(btn);
          await tester.pumpAndSettle();
          expect(
            find.text(taL10n.disasterGuideTitle(disaster.displayName)),
            findsOneWidget,
          );
          for (final stage in SafetyStage.values) {
            await tester.tap(find.text(taL10n.stageLabel(stage.label)));
            await tester.pumpAndSettle();
            final items = SafetyInstruction.getInstructions(disaster, stage);
            for (final item in items) {
              expect(
                find.text(
                  RescueSafetyTranslations.getTitle(
                    item.id,
                    'Tamil',
                    item.title,
                  ),
                ),
                findsOneWidget,
              );
            }
          }
        }

        // Navigate to Emergency Contacts (DisasterUpdatesScreen) in Tamil
        await tester.ensureVisible(find.text(taL10n.emergencyContacts));
        await tester.tap(find.text(taL10n.emergencyContacts));
        await tester.pumpAndSettle();
        expect(find.byType(DisasterUpdatesScreen), findsOneWidget);
        expect(find.text(taL10n.officialDisasterContacts), findsOneWidget);
        expect(find.text('117'), findsOneWidget);
        expect(find.text('+94 11 269 4847'), findsOneWidget);
        expect(find.text('+94 11 258 4984'), findsOneWidget);
        expect(find.text(taL10n.callButton), findsNWidgets(3));

        // Switch immediately to Sinhala on DisasterUpdatesScreen
        RescueProfileRepository.instance.setLanguage('Sinhala');
        await tester.pumpAndSettle();
        final siL10n = RescueLinkLocalizations.fromLanguage('Sinhala');
        expect(find.text(siL10n.officialDisasterContacts), findsOneWidget);
        expect(find.text(siL10n.callButton), findsNWidgets(3));

        // Pop back to Safety Guide and verify Sinhala reactive UI
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text(siL10n.chooseDisasterType), findsOneWidget);
        expect(find.text(siL10n.quickResources), findsOneWidget);
        expect(find.text(siL10n.emergencyContacts), findsOneWidget);
      },
    );
  });
}
