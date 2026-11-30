import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/modules/aran/home/widgets/sos_swipe_control.dart';

void main() {
  Widget buildTestableSosControl({
    Future<void> Function()? onSosTriggered,
    VoidCallback? onReset,
    GlobalKey<SosSwipeControlState>? controlKey,
    bool isEnabled = true,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: SizedBox(
              width: 360,
              child: SosSwipeControl(
                key: controlKey,
                onSosTriggered: onSosTriggered,
                onReset: onReset,
                isEnabled: isEnabled,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('SosSwipeControl Widget Tests', () {
    testWidgets(
      'renders track, Swipe for SOS label, chevrons, and SOS text handle',
      (tester) async {
        await tester.pumpWidget(buildTestableSosControl());

        // Track text
        expect(find.text('Swipe for SOS'), findsOneWidget);

        // Chevrons
        expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(3));

        // Circular Handle with bold text "SOS" only
        final handleFinder = find.byKey(const Key('sos_swipe_handle'));
        expect(handleFinder, findsOneWidget);
        expect(find.text('SOS'), findsOneWidget);

        // Strictly NO icons inside handle (no siren, warning triangle, bell, or shield)
        expect(find.byIcon(Icons.notifications_active_rounded), findsNothing);
        expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
        expect(find.byIcon(Icons.shield_rounded), findsNothing);
        expect(find.byIcon(Icons.emergency_rounded), findsNothing);
      },
    );

    testWidgets('normal tap does not trigger SOS', (tester) async {
      int triggerCount = 0;

      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );

      final handle = find.byKey(const Key('sos_swipe_handle'));

      // Tap the handle
      await tester.tap(handle);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(SosSwipeControl)));
      await tester.pumpAndSettle();

      expect(triggerCount, equals(0));
    });

    testWidgets('partial swipe (< 90%) springs back and does not trigger SOS', (
      tester,
    ) async {
      int triggerCount = 0;

      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );

      final handle = find.byKey(const Key('sos_swipe_handle'));
      final initialOffset = tester.getTopLeft(handle);

      // Drag 100 pixels (less than 90% of ~300px max drag)
      await tester.drag(handle, const Offset(100, 0));
      await tester.pumpAndSettle();

      // Final offset springs back to initial starting position
      final finalOffset = tester.getTopLeft(handle);
      expect(finalOffset.dx, closeTo(initialOffset.dx, 1.0));
      expect(triggerCount, equals(0));
    });

    testWidgets(
      'completed swipe (>= 90%) triggers onSosTriggered callback exactly once',
      (tester) async {
        int triggerCount = 0;

        await tester.pumpWidget(
          buildTestableSosControl(
            onSosTriggered: () async {
              triggerCount++;
            },
          ),
        );

        final handle = find.byKey(const Key('sos_swipe_handle'));

        // Full horizontal drag across the track
        await tester.drag(handle, const Offset(320, 0));
        await tester.pumpAndSettle();

        expect(triggerCount, equals(1));
      },
    );

    testWidgets('duplicate swipe does not re-trigger while processing', (
      tester,
    ) async {
      int triggerCount = 0;

      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
            // Simulate processing time
            await Future.delayed(const Duration(milliseconds: 100));
          },
        ),
      );

      final handle = find.byKey(const Key('sos_swipe_handle'));

      // First full drag
      await tester.drag(handle, const Offset(320, 0));
      await tester.pump();

      // Second attempt while triggered
      await tester.drag(handle, const Offset(320, 0));
      await tester.pumpAndSettle();

      expect(triggerCount, equals(1));
    });

    testWidgets('reset method restores handle to initial idle state', (
      tester,
    ) async {
      final key = GlobalKey<SosSwipeControlState>();
      int triggerCount = 0;

      await tester.pumpWidget(
        buildTestableSosControl(
          controlKey: key,
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );

      final handle = find.byKey(const Key('sos_swipe_handle'));
      final initialOffset = tester.getTopLeft(handle);

      // Complete drag
      await tester.drag(handle, const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(triggerCount, equals(1));

      // Reset
      key.currentState?.reset();
      await tester.pumpAndSettle();

      final resetOffset = tester.getTopLeft(handle);
      expect(resetOffset.dx, closeTo(initialOffset.dx, 1.0));

      // Can be dragged again after reset
      await tester.drag(handle, const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(triggerCount, equals(2));
    });

    testWidgets('accessible alternative Semantics action triggers SOS', (
      tester,
    ) async {
      int triggerCount = 0;

      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );

      // A pointer tap is deliberately not an SOS action. Dispatch the actual
      // accessibility action on the exposed semantics node instead.
      final semantics = tester.ensureSemantics();

      try {
        await tester.pump();

        tester.semantics.tap(
          find.semantics.byLabel(
            'Emergency SOS. Swipe right to activate emergency assistance.',
          ),
        );

        await tester.pumpAndSettle();

        expect(triggerCount, equals(1));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('cancelled drag resets without opening SOS', (tester) async {
      var triggerCount = 0;
      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );
      final handle = find.byKey(const Key('sos_swipe_handle'));
      final start = tester.getCenter(handle);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(130, 0));
      await tester.pump();
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getCenter(handle).dx, closeTo(start.dx, 1));
      expect(triggerCount, 0);
    });

    testWidgets('keyboard activation opens the same SOS flow once', (
      tester,
    ) async {
      var triggerCount = 0;
      await tester.pumpWidget(
        buildTestableSosControl(
          onSosTriggered: () async {
            triggerCount++;
          },
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(triggerCount, 1);
    });
  });
}
