// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/modules/rescuelink/disaster_info/models/safety_guide_model.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';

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

    test('Non-flood types return empty list (no fake guidance)', () {
      for (final type in DisasterType.values) {
        if (type == DisasterType.flood) continue;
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

    test('DisasterType.flood.hasGuidance is true', () {
      expect(DisasterType.flood.hasGuidance, isTrue);
    });

    test('All non-flood DisasterTypes have hasGuidance == false', () {
      for (final type in DisasterType.values) {
        if (type == DisasterType.flood) continue;
        expect(
          type.hasGuidance,
          isFalse,
          reason: '${type.displayName}.hasGuidance must be false',
        );
      }
    });

    test('Each flood instruction has non-empty id, title, detail', () {
      for (final item in SafetyInstruction.floodInstructions) {
        expect(item.id, isNotEmpty, reason: 'Instruction id must not be empty');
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
    });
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
  // 5. NON-FLOOD DISASTER TYPES — "Guidance coming soon"
  // -------------------------------------------------------------------------

  group('Non-flood disaster types', () {
    for (final type in DisasterType.values) {
      if (type == DisasterType.flood) continue;

      testWidgets('${type.displayName} shows "Guidance coming soon"', (
        tester,
      ) async {
        await pumpSafetyGuide(tester);

        // Tap the disaster type button (ensure scrolled into view first)
        final button = find.text(type.displayName);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(
          find.text('Guidance coming soon'),
          findsOneWidget,
          reason:
              '${type.displayName} must show "Guidance coming soon", not flood instructions',
        );

        // Flood banner must NOT be visible
        expect(
          find.text('Flood Safety Guide'),
          findsNothing,
          reason:
              'Flood Safety Guide banner must not appear for ${type.displayName}',
        );
      });
    }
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
      await tester.scrollUntilVisible(
        find.text('Emergency Contacts'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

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
}
