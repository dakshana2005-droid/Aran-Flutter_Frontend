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

        // 1. Verify all 3 shelter records appear
        expect(find.text('Vadamarachchi Hindu Girls’ College'), findsOneWidget);
        expect(find.text('Vaddukoddai Hindu College'), findsOneWidget);
        expect(find.text('St. Antony’s Church'), findsOneWidget);

        // 2. Verify categories
        expect(find.text('Evacuation Center'), findsOneWidget);
        expect(find.text('Relief Center'), findsOneWidget);
        expect(find.text('Temporary Stay'), findsOneWidget);

        // 3. Verify clean distances without tilde (~)
        expect(find.text('30 km away'), findsOneWidget);
        expect(find.text('13 km away'), findsOneWidget);
        expect(find.text('10 km away'), findsOneWidget);
        expect(find.textContaining('~'), findsNothing);

        // 4. Verify ZERO "Demo" text appears anywhere on the screen
        expect(
          find.textContaining(RegExp(r'demo', caseSensitive: false)),
          findsNothing,
        );

        // 5. Verify prominent header and hero section elements
        expect(find.text('Find Shelters'), findsOneWidget);
        expect(find.text('Locate active safe zones near you.'), findsOneWidget);
        expect(find.text('Active Safe Zones (3)'), findsOneWidget);

        // Verify introduction starts below header with at least 12px spacing
        final headerLogo = tester.getRect(find.textContaining('RescueLink'));
        final backBtn = tester.getRect(find.byIcon(Icons.arrow_back_rounded));
        final titleRect = tester.getRect(find.text('Find Shelters'));
        final headerBottom = backBtn.bottom > headerLogo.bottom
            ? backBtn.bottom
            : headerLogo.bottom;
        expect(titleRect.top, greaterThanOrEqualTo(headerBottom + 12.0));

        // 6. Test search filtering
        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);

        await tester.enterText(searchField, 'Vadamarachchi');
        await tester.pumpAndSettle();
        expect(find.text('Vadamarachchi Hindu Girls’ College'), findsOneWidget);
        expect(find.text('Vaddukoddai Hindu College'), findsNothing);
        expect(find.text('St. Antony’s Church'), findsNothing);

        // Test empty search state
        await tester.enterText(searchField, 'UnknownFacility');
        await tester.pumpAndSettle();
        expect(find.textContaining('No safe zones found'), findsOneWidget);
        expect(
          find.textContaining(
            '"Vadamarachchi", "Vaddukoddai", or "St. Antony"',
          ),
          findsOneWidget,
        );

        // Clear search
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();
        expect(find.text('Vadamarachchi Hindu Girls’ College'), findsOneWidget);

        // 7. Test tapping shelter card opens bottom sheet with clean details
        await tester.tap(find.text('Vadamarachchi Hindu Girls’ College'));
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

  test('ShelterModel records have clean distances and valid properties', () {
    expect(ShelterModel.demoShelters.length, 3);

    final s1 = ShelterModel.demoShelters[0];
    expect(s1.name, 'Vadamarachchi Hindu Girls’ College');
    expect(s1.category, 'Evacuation Center');
    expect(s1.sampleDistance, '30 km away');
    expect(s1.sampleDistance.contains('~'), isFalse);

    final s2 = ShelterModel.demoShelters[1];
    expect(s2.name, 'Vaddukoddai Hindu College');
    expect(s2.category, 'Relief Center');
    expect(s2.sampleDistance, '13 km away');
    expect(s2.sampleDistance.contains('~'), isFalse);

    final s3 = ShelterModel.demoShelters[2];
    expect(s3.name, 'St. Antony’s Church');
    expect(s3.category, 'Temporary Stay');
    expect(s3.sampleDistance, '10 km away');
    expect(s3.sampleDistance.contains('~'), isFalse);
  });
}
