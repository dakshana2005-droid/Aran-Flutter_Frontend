import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/shelters/screens/find_shelters_screen.dart';
import 'package:aran/modules/rescuelink/shelters/models/shelter_model.dart';

void main() {
  const List<double> screenWidths = [360.0, 393.0, 480.0];

  for (final width in screenWidths) {
    testWidgets(
      'FindSheltersScreen renders cleanly at width $width without overflow and with zero demo text',
      (WidgetTester tester) async {
        tester.view.physicalSize = Size(width * 2, 800 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
        await tester.pumpAndSettle();

        // 1. Verify all 3 shelter records appear in ascending distance order (10km, 13km, 30km)
        expect(find.text('St. Antony’s Church'), findsOneWidget);
        expect(find.text('Vaddukoddai Hindu College'), findsOneWidget);
        expect(find.text('Vadamarachchi Hindu Girls’ College'), findsOneWidget);

        final topStAntony = tester
            .getTopLeft(find.text('St. Antony’s Church'))
            .dy;
        final topVaddukoddai = tester
            .getTopLeft(find.text('Vaddukoddai Hindu College'))
            .dy;
        final topVadamarachchi = tester
            .getTopLeft(find.text('Vadamarachchi Hindu Girls’ College'))
            .dy;

        expect(topStAntony, lessThan(topVaddukoddai));
        expect(topVaddukoddai, lessThan(topVadamarachchi));

        // 2. Verify text-only category labels without leading small category icons
        expect(find.text('Temporary Stay'), findsOneWidget);
        expect(find.text('Relief Center'), findsOneWidget);
        expect(find.text('Evacuation Center'), findsOneWidget);

        // Verify category icons do NOT appear in the shelter cards
        expect(find.byIcon(Icons.church_rounded), findsNothing);
        expect(find.byIcon(Icons.holiday_village_rounded), findsNothing);
        expect(find.byIcon(Icons.apartment_rounded), findsNothing);

        // 3. Verify clean distances without tilde (~)
        expect(find.text('10 km away'), findsOneWidget);
        expect(find.text('13 km away'), findsOneWidget);
        expect(find.text('30 km away'), findsOneWidget);
        expect(find.textContaining('~'), findsNothing);

        // 4. Verify ZERO "Demo" text appears anywhere on the screen
        expect(
          find.textContaining(RegExp(r'demo', caseSensitive: false)),
          findsNothing,
        );

        // 5. Verify prominent header and hero section elements
        expect(find.text('Find Shelters'), findsOneWidget);
        expect(find.text('Locate active safe zones near you.'), findsOneWidget);
        expect(find.text('Shelter Locations (3)'), findsOneWidget);
        expect(
          find.text(
            'Reference distances from Jaffna Town. Operational status unverified.',
          ),
          findsOneWidget,
        );

        // Verify introduction starts below header with at least 12px spacing
        final headerLogo = tester.getRect(find.textContaining('RescueLink'));
        final backBtn = tester.getRect(find.byIcon(Icons.arrow_back_rounded));
        final titleRect = tester.getRect(find.text('Find Shelters'));
        final headerBottom = backBtn.bottom > headerLogo.bottom
            ? backBtn.bottom
            : headerLogo.bottom;
        expect(titleRect.top, greaterThanOrEqualTo(headerBottom + 12.0));

        // 6. Test search filtering and nearest-first ordering preservation
        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);

        await tester.enterText(searchField, 'College');
        await tester.pumpAndSettle();
        expect(find.text('Vaddukoddai Hindu College'), findsOneWidget);
        expect(find.text('Vadamarachchi Hindu Girls’ College'), findsOneWidget);
        expect(find.text('St. Antony’s Church'), findsNothing);

        final filteredTopVaddukoddai = tester
            .getTopLeft(find.text('Vaddukoddai Hindu College'))
            .dy;
        final filteredTopVadamarachchi = tester
            .getTopLeft(find.text('Vadamarachchi Hindu Girls’ College'))
            .dy;
        expect(filteredTopVaddukoddai, lessThan(filteredTopVadamarachchi));

        // Test empty search state
        await tester.enterText(searchField, 'UnknownFacility');
        await tester.pumpAndSettle();
        expect(
          find.textContaining('No shelter locations found'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            '"St. Antony", "Vaddukoddai", or "Vadamarachchi"',
          ),
          findsOneWidget,
        );

        // Clear search
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();
        expect(find.text('St. Antony’s Church'), findsOneWidget);

        // 7. Test tapping shelter card opens bottom sheet with clean details
        await tester.tap(find.text('St. Antony’s Church'));
        await tester.pumpAndSettle();

        // Verify bottom sheet has zero demo text
        expect(
          find.textContaining(RegExp(r'demo', caseSensitive: false)),
          findsNothing,
        );

        // Tap Directions and verify clean snackbar
        await tester.tap(find.text('Directions'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Opening directions to'), findsOneWidget);
        expect(
          find.textContaining(RegExp(r'demo', caseSensitive: false)),
          findsNothing,
        );

        // Verify zero exception / overflow across the test
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('debug coordinates at 393x852', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
    await tester.pumpAndSettle();

    final headerLogo = tester.getRect(find.textContaining('RescueLink'));
    final title = tester.getRect(find.text('Find Shelters'));
    final subtitle = tester.getRect(
      find.text('Locate active safe zones near you.'),
    );
    final backBtn = tester.getRect(find.byIcon(Icons.arrow_back_rounded));

    // Assert that the Find Shelters introduction starts BELOW the RescueLink header
    // with at least 12px spacing
    final headerBottom = backBtn.bottom > headerLogo.bottom
        ? backBtn.bottom
        : headerLogo.bottom;
    expect(title.top, greaterThanOrEqualTo(headerBottom + 12.0));
    expect(subtitle.top, greaterThan(title.bottom));
  });

  testWidgets(
    'Location pin icon container is enlarged to 68x68 at 393 width and 58x58 at 360 compact width',
    (WidgetTester tester) async {
      // 1. Test at standard width 393
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();

      final mintContainerStandard = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == const Color(0xFFD2F1E9),
      );
      expect(mintContainerStandard, findsOneWidget);
      final RenderBox boxStandard = tester.renderObject(mintContainerStandard);
      expect(boxStandard.size.width, 68.0);
      expect(boxStandard.size.height, 68.0);

      // 2. Test at compact width 360
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();

      final RenderBox boxCompact = tester.renderObject(mintContainerStandard);
      expect(boxCompact.size.width, 58.0);
      expect(boxCompact.size.height, 58.0);
    },
  );

  testWidgets(
    'All three shelter cards have consistent clean white background, border, shadow, and 14px spacing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();

      // Verify all 3 shelter cards use AnimatedContainer with identical default styling
      final animatedContainers = find.byType(AnimatedContainer);
      expect(animatedContainers, findsNWidgets(3));

      for (final element in animatedContainers.evaluate()) {
        final container = element.widget as AnimatedContainer;
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, Colors.white);
        expect(decoration.border?.top.color, const Color(0xFFDCE4EC));
        expect(decoration.border?.top.width, 1.0);
        expect(decoration.borderRadius, BorderRadius.circular(18));
        expect(decoration.boxShadow, isNotEmpty);
        expect(container.transform, Matrix4.translationValues(0.0, 0.0, 0.0));
      }
    },
  );

  testWidgets(
    'Shelter card hover animation elevates card by 3px, increases shadow, and accents border with teal',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();

      final firstCard = find.text('St. Antony’s Church');
      expect(firstCard, findsOneWidget);

      final animatedContainers = find.byType(AnimatedContainer);
      expect(animatedContainers, findsNWidgets(3));

      // Simulate mouse hover enter on the first shelter card
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);

      await gesture.moveTo(tester.getCenter(firstCard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final firstAnimatedContainerHovered = tester.widget<AnimatedContainer>(
        animatedContainers.first,
      );
      final hoveredDecoration =
          firstAnimatedContainerHovered.decoration as BoxDecoration;

      // Color remains pure white
      expect(hoveredDecoration.color, Colors.white);
      // Border color accents toward teal
      expect(
        hoveredDecoration.border?.top.color,
        const Color(0xFF007D83).withValues(alpha: 0.45),
      );
      expect(hoveredDecoration.border?.top.width, 1.0);
      // 3px upward translation
      expect(
        firstAnimatedContainerHovered.transform,
        Matrix4.translationValues(0.0, -3.0, 0.0),
      );
      // Shadow increases
      expect(hoveredDecoration.boxShadow!.first.blurRadius, 16.0);
      expect(hoveredDecoration.boxShadow!.first.offset, const Offset(0, 6.0));

      // Move mouse away (exit hover)
      await gesture.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final firstAnimatedContainerRestored = tester.widget<AnimatedContainer>(
        animatedContainers.first,
      );
      final restoredDecoration =
          firstAnimatedContainerRestored.decoration as BoxDecoration;
      expect(restoredDecoration.border?.top.color, const Color(0xFFDCE4EC));
      expect(
        firstAnimatedContainerRestored.transform,
        Matrix4.translationValues(0.0, 0.0, 0.0),
      );
    },
  );

  test('ShelterModel records are sorted nearest-first (10 km, 13 km, 30 km) with numeric distanceKm', () {
    expect(ShelterModel.demoShelters.length, 3);

    final s1 = ShelterModel.demoShelters[0];
    expect(s1.name, 'St. Antony’s Church');
    expect(s1.category, 'Temporary Stay');
    expect(s1.distanceKm, 10.0);
    expect(s1.sampleDistance, '10 km away');
    expect(s1.sampleDistance.contains('~'), isFalse);
    expect(s1.photoAsset, isNotNull);
    expect(s1.photoAsset, contains('shelter_st_antonys_church.jpg'));
    expect(s1.isVerifiedPhoto, isFalse);
    expect(s1.photoDescription, 'Representative church building imagery');

    final s2 = ShelterModel.demoShelters[1];
    expect(s2.name, 'Vaddukoddai Hindu College');
    expect(s2.category, 'Relief Center');
    expect(s2.distanceKm, 13.0);
    expect(s2.sampleDistance, '13 km away');
    expect(s2.sampleDistance.contains('~'), isFalse);
    expect(s2.photoAsset, isNotNull);
    expect(s2.photoAsset, contains('shelter_vaddukoddai_college.jpg'));
    expect(s2.isVerifiedPhoto, isFalse);
    expect(s2.photoDescription, 'Representative college building imagery');

    final s3 = ShelterModel.demoShelters[2];
    expect(s3.name, 'Vadamarachchi Hindu Girls’ College');
    expect(s3.category, 'Evacuation Center');
    expect(s3.distanceKm, 30.0);
    expect(s3.sampleDistance, '30 km away');
    expect(s3.sampleDistance.contains('~'), isFalse);
    expect(s3.photoAsset, isNotNull);
    expect(s3.photoAsset, contains('shelter_vadamarachchi_college.jpg'));
    expect(s3.isVerifiedPhoto, isTrue);
    expect(s3.photoDescription, 'Verified location photograph');

    // Verify numeric ascending order
    expect(s1.distanceKm < s2.distanceKm, isTrue);
    expect(s2.distanceKm < s3.distanceKm, isTrue);
  });
}
