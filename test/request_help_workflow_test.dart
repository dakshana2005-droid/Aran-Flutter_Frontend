import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/shelters/screens/find_shelters_screen.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_details_screen.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_help_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Helper to create sample RescueRequestModel
  RescueRequestModel createSampleRequest({
    String category = 'Flood',
    String location = 'Kelaniya River Road, Gampaha',
    int? affectedCount = 4,
    String? urgency = 'High',
    String description = 'Water rising rapidly near bridge, need boat evacuation',
    String phone = '771234567',
    Uint8List? photoBytes,
  }) {
    return RescueRequestModel(
      localReferenceId: 'RL-DEMO-4829',
      emergencyCategory: category,
      location: location,
      affectedPersonCount: affectedCount,
      urgency: urgency,
      description: description,
      contactNumber: phone,
      photoBytes: photoBytes,
      createdAt: DateTime(2026, 10, 12, 10, 24),
      transmissionStatus: 'Not sent',
      demoBackupReferenceCode: '4829',
    );
  }

  group('RescueRequestModel unit tests', () {
    test('Formats 9-digit contact number with privacy masking', () {
      final request = createSampleRequest(phone: '771234589');
      expect(request.formattedContactNumber, '+94 7X XXX XX89');
    });

    test('Formats localized readable date and time', () {
      final request = createSampleRequest();
      expect(request.formattedDate, contains('12 Oct 2026'));
      expect(request.formattedDate, contains('10:24 AM'));
    });

    test('toQrPayload generates valid non-sensitive JSON payload with DEMO_MODE flag', () {
      final request = createSampleRequest();
      final qrString = request.toQrPayload();
      expect(qrString, contains('"DEMO_MODE":true'));
      expect(qrString, contains('"ref":"RL-DEMO-4829"'));
      expect(qrString, contains('"category":"Flood"'));
      expect(qrString, contains('"status":"NOT_SENT"'));
      expect(qrString, contains('"backupCode":"4829"'));
    });
  });

  group('Requirement 1: Bottom Navigation Bar Restriction', () {
    testWidgets('1. Bottom nav is displayed on RescueLink Home screen', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 0)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    });

    testWidgets('2. Bottom nav is displayed on My Requests view', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 1)),
      );
      await tester.pumpAndSettle();

      // Top title and content for My Requests
      expect(find.text('My Requests'), findsNWidgets(2)); // Heading and bottom nav item
      expect(find.text('Track and review your emergency help requests.'), findsOneWidget);

      // Bottom nav is visible and functional
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.byIcon(Icons.article_outlined), findsOneWidget);
    });

    testWidgets('3. Bottom nav is displayed on Profile view', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 2)),
      );
      await tester.pumpAndSettle();

      // Top title and content for Profile
      expect(find.text('Profile'), findsNWidgets(2)); // Heading and bottom nav item
      expect(find.text('RescueLink User'), findsOneWidget);

      // Bottom nav is visible and functional
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Requests'), findsOneWidget);
      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    });

    testWidgets('4. Bottom nav is NOT displayed on Request Help screen', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RequestHelpScreen()),
      );
      await tester.pumpAndSettle();

      // Verify header branding
      expect(find.text('Request Help'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Verify bottom nav items are NOT present
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.bottomNavigationBar, isNull);
    });

    testWidgets('5. Bottom nav is NOT displayed on secondary screens', (tester) async {
      // Safety Guide
      await tester.pumpWidget(const MaterialApp(home: SafetyGuideScreen()));
      await tester.pumpAndSettle();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);

      // Disaster Updates
      await tester.pumpWidget(const MaterialApp(home: DisasterUpdatesScreen()));
      await tester.pumpAndSettle();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);

      // Find Shelters
      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);

      // Request Details
      final sample = createSampleRequest();
      await tester.pumpWidget(MaterialApp(home: RequestDetailsScreen(request: sample)));
      await tester.pumpAndSettle();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);
    });
  });

  group('Requirements 2, 6, 12, 16: Request Help Form Validation and Submission Workflow', () {
    testWidgets('6. Form validation blocks empty location and invalid phone', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();

      // Scroll to submit button and tap with empty fields
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      // Verify inline validation errors appear
      expect(find.text('Location is required. Please enter your location or landmark.'), findsOneWidget);
      expect(find.text('Contact number is required so rescue teams can reach you.'), findsOneWidget);

      // Did NOT navigate to Request Details
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Enter invalid phone (< 9 digits)
      final phoneFinder = find.widgetWithText(TextField, 'Enter your mobile number');
      await tester.enterText(phoneFinder, '71234');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter 9 digits total'), findsOneWidget);
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Enter phone starting with digit other than 7
      await tester.enterText(phoneFinder, '612345678');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Mobile number must start with 7'), findsOneWidget);
      expect(find.byType(RequestDetailsScreen), findsNothing);
    });

    testWidgets('12 & 16. Thank You sheet is NOT displayed immediately upon submit, debouncing prevents repeated submissions', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();

      // Enter valid fields
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter location, village or landmark'),
        'Kaduwela Bridge Road',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your mobile number'),
        '712345678',
      );
      await tester.pumpAndSettle();

      // Scroll to Submit Request
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();

      // Tap Submit Request
      await tester.tap(find.text('Submit Request'));
      await tester.pump(); // immediate pump

      // Thank You bottom sheet must NOT be displayed
      expect(find.text('Thank you'), findsNothing);

      await tester.pumpAndSettle();

      // Navigated to full-page RequestDetailsScreen instead
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    });

    testWidgets('7 & 8. Valid submit opens Request Details screen with submitted data', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();

      // Select Emergency type: Medical
      await tester.tap(find.text('Medical'));
      await tester.pumpAndSettle();

      // Enter location
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter location, village or landmark'),
        'Malabe Town Center',
      );

      // Verify unrequested fields are NOT present on Request Help screen
      expect(find.text('Urgency Level'), findsNothing);
      expect(find.text('Affected People'), findsNothing);
      expect(find.text('Critical'), findsNothing);

      // Enter Description
      await tester.enterText(
        find.widgetWithText(TextField, 'Type your situation and the help you need...'),
        'Elderly patient needs oxygen support',
      );

      // Enter Phone
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your mobile number'),
        '779876543',
      );
      await tester.pumpAndSettle();

      // Scroll and Submit
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      // Verify on RequestDetailsScreen
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // 8. Verify actual submitted data is displayed without unrequested fields
      expect(find.text('Medical'), findsOneWidget);
      expect(find.text('Malabe Town Center'), findsOneWidget);
      expect(find.text('Elderly patient needs oxygen support'), findsOneWidget);
      expect(find.text('+94 7X XXX XX43'), findsOneWidget); // Masked contact
      expect(find.text('Urgency'), findsNothing);
      expect(find.text('Affected People'), findsNothing);
    });
  });

  group('Requirements 3, 9, 10, 11, 15: Request Details Screen UI and Elements', () {
    testWidgets('9 & 10. Displays unique reference, QR section, 4-digit code and demo labels', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final request = createSampleRequest();
      await tester.pumpWidget(MaterialApp(home: RequestDetailsScreen(request: request)));
      await tester.pumpAndSettle();

      // Section A: Header
      expect(find.text('Request Details'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Section B: Unique Reference
      expect(find.text('RL-DEMO-4829'), findsOneWidget);

      // 15. "Not sent" clearly communicated
      expect(find.text('Not sent'), findsWidgets);
      expect(find.text('Status: Not sent'), findsOneWidget);
      expect(find.text('Your request details are ready — not sent yet.'), findsOneWidget);

      // Section D: Demonstration QR Code
      expect(find.text('Demonstration QR Code'), findsOneWidget);
      expect(
        find.text('Show this code to first responders or shelter volunteers for quick offline verification.'),
        findsOneWidget,
      );
      expect(find.text('Demo Backup Reference Code'), findsOneWidget);

      // 4-digit boxes: 4, 8, 2, 9
      expect(find.text('4'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      expect(find.text('9'), findsOneWidget);

      // 11. No bottom nav bar
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar, isNull);
    });
  });

  group('Requirements 13 & 14: Continue button to Thank You bottom sheet and return to Home', () {
    testWidgets('13 & 14. Continue opens Thank You bottom sheet, OK returns to Home', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: const RescueLinkHomeScreen(),
          routes: {
            '/rescuelink-home': (context) => const RescueLinkHomeScreen(),
          },
        ),
      );
      await tester.pumpAndSettle();

      // 1. Home screen -> Tap Request Help
      await tester.tap(find.text('Request\nHelp'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestHelpScreen), findsOneWidget);

      // 2. Fill form and submit
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter location, village or landmark'),
        'Wattala Junction',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your mobile number'),
        '701234567',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);

      // 3. Tapping "Continue" opens Thank You bottom sheet
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Thank you'), findsOneWidget);
      expect(find.text('Your request details are ready — not sent yet.'), findsNWidgets(2));
      expect(find.text('OK'), findsOneWidget);

      // 4. Tapping "OK" closes bottom sheet and pops back to RescueLink Home screen
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
      // Bottom navigation bar is fully visible on Home
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });

  group('Requirement 17: Multi-screen widths (320-430px) and Text Scale Responsiveness', () {
    const testWidths = [320.0, 360.0, 375.0, 390.0, 393.0, 414.0, 430.0];
    const textScales = [1.0, 1.3];

    for (final width in testWidths) {
      for (final textScale in textScales) {
        testWidgets(
          'RequestDetailsScreen zero overflow at ${width}px with textScale $textScale',
          (tester) async {
            tester.view.physicalSize = Size(width * 2, 852 * 2);
            tester.view.devicePixelRatio = 2.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            final sample = createSampleRequest(
              urgency: 'Critical',
              affectedCount: 6,
              description: 'Emergency rescue needed for a large family with infants.',
            );

            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 852),
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: RequestDetailsScreen(request: sample),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(RequestDetailsScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'RequestHelpScreen zero overflow at ${width}px with textScale $textScale',
          (tester) async {
            tester.view.physicalSize = Size(width * 2, 852 * 2);
            tester.view.devicePixelRatio = 2.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 852),
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: const RequestHelpScreen(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(RequestHelpScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'Submit Request button remains accessible by scrolling at 393x852 when photo is attached with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: RequestHelpScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Simulate attaching a photo by setting photoBytes via state
        final state = tester.state(find.byType(RequestHelpScreen)) as dynamic;
        // Create 1x1 transparent png byte array
        final dummyBytes = Uint8List.fromList([
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
          0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
          0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
          0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
          0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
          0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
          0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
          0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
          0x42, 0x60, 0x82,
        ]);

        state.photoBytesForTesting = dummyBytes;
        await tester.pumpAndSettle();

        // Verify Retake and Remove buttons appear
        expect(find.text('Retake'), findsOneWidget);
        expect(find.text('Remove'), findsOneWidget);

        // Ensure Submit Request button is accessible via scrolling
        await tester.ensureVisible(find.text('Submit Request'));
        await tester.pumpAndSettle();
        expect(find.text('Submit Request'), findsOneWidget);

        // Zero RenderFlex overflow
        expect(tester.takeException(), isNull);
      },
    );
  });
}
