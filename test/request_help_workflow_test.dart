import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/app/routes/app_router.dart'
    show
        authSessionServiceProvider,
        reliefRequestApiRepositoryProvider,
        rescueSosApiRepositoryProvider;
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/rescuelink/relief/models/relief_request_model.dart';
import 'package:aran/modules/rescuelink/relief/repositories/relief_request_api_repository.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_notification_repository.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/edit_rescue_profile_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/my_profile_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/my_requests_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/shelters/screens/find_shelters_screen.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_sos_api_repository.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_details_screen.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_help_screen.dart';

List<ReliefRequestModel> _testReliefRequests = const [];
Map<String, Object?>? _lastReliefSubmission;

Widget _withRescueLinkProviders(Widget child) {
  final session = AuthSessionService(
    secureStorage: SecureStorageService(isWebOverride: true),
    initialState: const AuthSessionState(
      status: AuthStatus.authenticated,
      userId: 'test-user',
      roles: ['Customer'],
    ),
  );
  addTearDown(session.dispose);

  final apiClient = ApiClient(config: AppConfig.resolve());
  return ProviderScope(
    overrides: [
      authSessionServiceProvider.overrideWithValue(session),
      rescueSosApiRepositoryProvider.overrideWithValue(
        _EmptyRescueSosApiRepository(apiClient),
      ),
      reliefRequestApiRepositoryProvider.overrideWithValue(
        _EmptyReliefRequestApiRepository(apiClient),
      ),
    ],
    child: child,
  );
}

class _EmptyRescueSosApiRepository extends RescueSosApiRepository {
  _EmptyRescueSosApiRepository(super.apiClient);

  @override
  Future<List<Map<String, dynamic>>> listMine({
    String? guestToken,
    CancelToken? cancelToken,
  }) async => const [];
}

class _EmptyReliefRequestApiRepository extends ReliefRequestApiRepository {
  _EmptyReliefRequestApiRepository(super.apiClient);

  @override
  Future<List<ReliefRequestModel>> listMine({
    String? guestToken,
    CancelToken? cancelToken,
  }) async => _testReliefRequests;

  @override
  Future<ReliefRequestModel> submit({
    required String idempotencyKey,
    required int affectedPersonCount,
    required int urgency,
    required String locationDescription,
    required String itemCategory,
    required String itemName,
    required String itemUnit,
    required double itemQuantity,
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    _lastReliefSubmission = {
      'idempotencyKey': idempotencyKey,
      'affectedPersonCount': affectedPersonCount,
      'urgency': urgency,
      'locationDescription': locationDescription,
      'itemCategory': itemCategory,
      'itemName': itemName,
      'itemUnit': itemUnit,
      'itemQuantity': itemQuantity,
      'guestToken': guestToken,
    };
    return ReliefRequestModel(
      id: 'relief-demo-1',
      affectedPersonCount: affectedPersonCount,
      urgency: 'High',
      locationDescription: locationDescription,
      status: 'Submitted',
      createdAt: DateTime.utc(2026, 3, 10),
      items: [
        ReliefRequestItemModel(
          category: itemCategory,
          itemName: itemName,
          unit: itemUnit,
          quantity: itemQuantity,
        ),
      ],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _testReliefRequests = const [];
    _lastReliefSubmission = null;
    RescueProfileRepository.instance.reset();
    RescueRequestRepository.instance.clear();
  });

  // Helper to create sample RescueRequestModel
  RescueRequestModel createSampleRequest({
    String category = 'Flood',
    String location = 'Kelaniya River Road, Gampaha',
    int? affectedCount = 4,
    String? urgency = 'High',
    String description =
        'Water rising rapidly near bridge, need boat evacuation',
    String phone = '771234567',
    Uint8List? photoBytes,
    String? demoCode = '482910',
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
      demoBackupReferenceCode: demoCode,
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

    test('toQrPayload returns null if backend payload is not set', () {
      final request = createSampleRequest();
      expect(request.toQrPayload(), isNull);
    });

    test('toQrPayload returns backend-issued qrPayload when present', () {
      final request = createSampleRequest().copyWith(
        qrPayload: 'https://rescuelink.lk/verify?id=RL-4829',
      );
      expect(request.toQrPayload(), 'https://rescuelink.lk/verify?id=RL-4829');
    });

    test('Backup code validation accepts 6-digit codes, legacy 4-digit codes, optional empty/null, and preserves leading zeros', () {
      expect(RescueRequestModel.isValidVerificationCode(null), isTrue);
      expect(RescueRequestModel.isValidVerificationCode(''), isTrue);
      expect(RescueRequestModel.isValidVerificationCode('001234'), isTrue);
      expect(RescueRequestModel.isValidVerificationCode('987654'), isTrue);
      expect(
        RescueRequestModel.isValidVerificationCode('0042'),
        isTrue,
      ); // legacy 4-digit

      expect(RescueRequestModel.isValidVerificationCode('123'), isFalse);
      expect(RescueRequestModel.isValidVerificationCode('12345'), isFalse);
      expect(RescueRequestModel.isValidVerificationCode('1234567'), isFalse);
      expect(RescueRequestModel.isValidVerificationCode('12ab56'), isFalse);

      expect(RescueRequestModel.isCompleteSixDigitCode('001234'), isTrue);
      expect(RescueRequestModel.isCompleteSixDigitCode('0042'), isFalse);

      final req = createSampleRequest(
        demoCode: null,
      ).copyWith(localReferenceId: 'RL-20261201-0001', verificationCode: null);
      RescueRequestRepository.instance.addRequest(req);

      // Stores leading zeros as exact string
      expect(
        RescueRequestRepository.instance.updateVerificationCode(
          'RL-20261201-0001',
          '001234',
        ),
        isTrue,
      );
      expect(
        RescueRequestRepository.instance.getVerificationCode(
          'RL-20261201-0001',
        ),
        '001234',
      );

      // Rejects non-numeric and wrong-length codes
      expect(
        RescueRequestRepository.instance.updateVerificationCode(
          'RL-20261201-0001',
          '12ab34',
        ),
        isFalse,
      );
      expect(
        RescueRequestRepository.instance.getVerificationCode(
          'RL-20261201-0001',
        ),
        '001234',
      );

      // Preserves legacy 4-digit codes untouched
      final legacyReq = createSampleRequest(demoCode: '0042').copyWith(
        localReferenceId: 'RL-20261130-0001',
        verificationCode: '0042',
      );
      RescueRequestRepository.instance.addRequest(legacyReq);
      expect(
        RescueRequestRepository.instance.getVerificationCode(
          'RL-20261130-0001',
        ),
        '0042',
      );
      // Separate requests keep separate codes
      expect(
        RescueRequestRepository.instance.getVerificationCode(
          'RL-20261201-0001',
        ),
        '001234',
      );
    });
  });

  group('Requirement 1: Bottom Navigation Bar Restriction', () {
    testWidgets(
      '1. Bottom nav is displayed on RescueLink Home screen, and header shows notification bell with badge 3',
      (tester) async {
        RescueNotificationRepository.instance.setUnreadCount(3);
        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 0)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.byIcon(Icons.home_outlined), findsOneWidget);

        // Notification bell icon with badge "3" and profile button
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      },
    );

    testWidgets('2. Bottom nav is displayed on My Requests view', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 1)),
      );
      await tester.pumpAndSettle();

      // Top title and content for My Requests
      expect(
        find.text('My Requests'),
        findsNWidgets(2),
      ); // Heading and bottom nav item
      expect(
        find.text('Track your submitted emergency and relief requests.'),
        findsOneWidget,
      );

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

      // Top title and content for Profile matching reference image 1
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Your Profile'), findsOneWidget);
      expect(find.text('Personal Details'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);

      // Bottom nav is visible and functional
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.byIcon(Icons.person_outline_rounded), findsWidgets);
    });

    testWidgets('4. Bottom nav is NOT displayed on Request Help screen', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();

      // Verify header branding
      expect(find.text('Request Help'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Verify bottom nav items are NOT present
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.bottomNavigationBar, isNull);
    });

    testWidgets('5. Bottom nav is NOT displayed on secondary screens', (
      tester,
    ) async {
      // Safety Guide
      await tester.pumpWidget(const MaterialApp(home: SafetyGuideScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );

      // Disaster Updates
      await tester.pumpWidget(const MaterialApp(home: DisasterUpdatesScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );

      // Find Shelters
      await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );

      // Request Details
      final sample = createSampleRequest();
      await tester.pumpWidget(
        MaterialApp(home: RequestDetailsScreen(request: sample)),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );
    });
  });

  group('Requirements 2, 6, 12, 16: Request Help Form Validation and Submission Workflow', () {
    testWidgets('6. Form validation blocks empty location and invalid phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-kind-emergency')));
      await tester.pumpAndSettle();

      // Scroll to submit button and tap with empty fields
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      // Verify inline validation errors appear
      expect(find.text('Please enter your location'), findsOneWidget);
      expect(
        find.text('Please enter a valid 9-digit contact number'),
        findsOneWidget,
      );

      // Did NOT navigate to Request Details
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Enter invalid phone (< 9 digits)
      final textFields = find.byType(TextField);
      final phoneFinder = textFields.at(2);
      await tester.enterText(phoneFinder, '71234');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid 9-digit contact number'),
        findsOneWidget,
      );
      expect(find.byType(RequestDetailsScreen), findsNothing);

      // Enter phone starting with digit other than 7
      await tester.enterText(phoneFinder, '612345678');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid 9-digit contact number'),
        findsOneWidget,
      );
      expect(find.byType(RequestDetailsScreen), findsNothing);
    });

    testWidgets(
      '12 & 16. Thank You sheet is NOT displayed immediately upon submit, debouncing prevents repeated submissions',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        // Enter valid fields
        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), 'Kaduwela Bridge Road');
        await tester.enterText(textFields.at(2), '712345678');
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
      },
    );

    testWidgets(
      '7 & 8. Valid submit opens Request Details screen with submitted data',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();

        // Select Emergency type: Medical
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Medical'));
        await tester.pumpAndSettle();

        // Enter location
        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), 'Malabe Town Center');

        // Verify unrequested fields are NOT present on Request Help screen
        expect(find.text('Urgency Level'), findsNothing);
        expect(find.text('Affected People'), findsNothing);
        expect(find.text('Critical'), findsNothing);

        // Enter Description
        await tester.enterText(
          textFields.at(1),
          'Elderly patient needs oxygen support',
        );

        // Enter Phone
        await tester.enterText(textFields.at(2), '779876543');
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
        expect(
          find.text('Elderly patient needs oxygen support'),
          findsOneWidget,
        );
        expect(
          find.text('779876543'),
          findsOneWidget,
        ); // Full unmasked contact number
        expect(find.text('Urgency'), findsNothing);
        expect(find.text('Affected People'), findsNothing);
      },
    );

    testWidgets(
      'Relief submission uses the separate API and opens Relief details',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _withRescueLinkProviders(
            const MaterialApp(home: RequestHelpScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-relief')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Enter your village, landmark or address',
          ),
          'Kaduwela Centre',
        );
        await tester.enterText(
          find.byKey(const Key('relief-item-name')),
          'Bottled water',
        );
        await tester.enterText(
          find.byKey(const Key('relief-affected-people')),
          '4',
        );
        await tester.enterText(
          find.byKey(const Key('relief-item-unit')),
          'bottle',
        );
        await tester.enterText(
          find.byKey(const Key('relief-item-quantity')),
          '12',
        );

        await tester.ensureVisible(find.byKey(const Key('relief-category')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('relief-category')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Drinking water').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('relief-urgency')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('relief-urgency')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('High').last);
        await tester.pumpAndSettle();
        expect(
          tester
              .state<FormFieldState<String>>(
                find.byKey(const Key('relief-category')),
              )
              .value,
          'Drinking Water',
        );
        expect(
          tester
              .state<FormFieldState<String>>(
                find.byKey(const Key('relief-urgency')),
              )
              .value,
          'High',
        );

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(_lastReliefSubmission, isNotNull);
        expect(_lastReliefSubmission!['affectedPersonCount'], 4);
        expect(_lastReliefSubmission!['urgency'], 2);
        expect(
          _lastReliefSubmission!['locationDescription'],
          'Kaduwela Centre',
        );
        expect(_lastReliefSubmission!['itemCategory'], 'Drinking Water');
        expect(_lastReliefSubmission!['itemName'], 'Bottled water');
        expect(_lastReliefSubmission!['itemUnit'], 'bottle');
        expect(_lastReliefSubmission!['itemQuantity'], 12.0);
        expect(find.byType(RequestDetailsScreen), findsOneWidget);
        expect(find.text('relief-demo-1'), findsOneWidget);
        expect(find.text('Request QR Code'), findsNothing);
        expect(find.text('Backup Verification Code'), findsNothing);
      },
    );
  });

  group('Requirements 2, 3, 4, 5, 7: Request QR Code, 6-Box Backup Verification Code, and Details UI', () {
    testWidgets(
      // SOS request details no longer show the local QR / backup code.
      skip: true,
      'Displays visible QR code, 6 separate editable OTP-style boxes, focus movement, backspace, paste, and leading zeros',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final request = createSampleRequest(phone: '771234567');
        await tester.pumpWidget(
          MaterialApp(home: RequestDetailsScreen(request: request)),
        );
        await tester.pumpAndSettle();

        // Section A: Header (secondary page has back button)
        expect(find.text('Request Details'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

        // Section B: Unique Reference and compact "Not sent" badge
        expect(find.text('RL-DEMO-4829'), findsOneWidget);
        expect(find.text('Not sent'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

        // Section C: Unmasked Contact Number
        expect(find.text('771234567'), findsOneWidget);

        // Section D: Visible QR Code
        expect(find.text('Request QR Code'), findsOneWidget);
        expect(
          find.text(
            'Reference only; this QR code is not verified by the server.',
          ),
          findsOneWidget,
        );
        expect(find.byType(CustomPaint), findsWidgets);

        // Section D: 6-Box Backup Verification Code
        expect(find.text('Backup Verification Code'), findsOneWidget);
        expect(
          find.text('This locally stored code is not verified by the server.'),
          findsOneWidget,
        );

        // Exactly 6 separate OTP textfields in a single horizontal row
        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(6));
        final firstY = tester.getCenter(textFields.at(0)).dy;
        for (int i = 1; i < 6; i++) {
          expect(tester.getCenter(textFields.at(i)).dy, closeTo(firstY, 0.5));
        }

        // Boxes initially empty by default
        final state =
            tester.state(find.byType(RequestDetailsScreen)) as dynamic;
        expect(state.combinedVerificationCode, '');

        // Non-numeric input is rejected by digitsOnly formatter
        await tester.enterText(textFields.at(0), 'a');
        await tester.pumpAndSettle();
        expect(state.combinedVerificationCode, '');

        // User types individual digits with automatic focus movement (0 -> 1 -> ... -> 5)
        await tester.tap(textFields.at(0));
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(0), '0');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(textFields.at(1)).focusNode?.hasFocus,
          isTrue,
        );

        await tester.enterText(textFields.at(1), '0');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(textFields.at(2)).focusNode?.hasFocus,
          isTrue,
        );

        await tester.enterText(textFields.at(2), '5');
        await tester.enterText(textFields.at(3), '8');
        await tester.enterText(textFields.at(4), '2');
        await tester.enterText(textFields.at(5), '9');
        await tester.pumpAndSettle();

        expect(state.combinedVerificationCode, '005829');

        // Backspace navigation: clearing box 5 then sending Backspace on empty box 5 clears box 4 & moves focus back
        await tester.enterText(textFields.at(5), '');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(textFields.at(4)).focusNode?.hasFocus,
          isTrue,
        );

        await tester.tap(textFields.at(5));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(textFields.at(4)).focusNode?.hasFocus,
          isTrue,
        );
        expect(state.combinedVerificationCode, '0058');

        // Test pasting a complete 6-digit code with leading zeros into box 0
        await tester.enterText(textFields.at(0), '007341');
        await tester.pumpAndSettle();

        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('7'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(state.combinedVerificationCode, '007341');

        // Scanner elements are removed
        expect(find.text('Scan QR Code'), findsNothing);
        expect(find.text('Scan QR'), findsNothing);
        expect(find.text('Tap to scan a QR code'), findsNothing);
        expect(find.byIcon(Icons.qr_code_scanner_rounded), findsNothing);
        expect(find.text('QR Code Unavailable'), findsNothing);

        // Strictly NO bottom navigation bar
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
          isNull,
        );
      },
    );

    testWidgets(
      'Dynamic status displays compact Received badge when server acknowledges',
      (tester) async {
        final request = createSampleRequest().copyWith(
          serverRequestId: 'SRV-REQ-9901',
          transmissionStatus: 'Received',
          acknowledgedAt: DateTime(2026, 10, 12, 10, 25),
        );
        await tester.pumpWidget(
          MaterialApp(home: RequestDetailsScreen(request: request)),
        );
        await tester.pumpAndSettle();

        // Compact "Not sent" is removed
        expect(find.text('Not sent'), findsNothing);

        // Compact Received badge is displayed alongside Request ID
        expect(find.text('Request ID'), findsOneWidget);
        expect(find.text('SRV-REQ-9901'), findsOneWidget);
        expect(find.text('Received'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

        // Large card remains absent
        expect(find.text('Request Status: Received'), findsNothing);
      },
    );
  });

  group('Requirements 13 & 14: Continue button to Thank You bottom sheet and return to Home', () {
    testWidgets(
      '13 & 14. Continue opens Thank You bottom sheet, OK returns to Home',
      (tester) async {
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
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        // 2. Fill form and submit
        final formFields = find.byType(TextField);
        await tester.enterText(formFields.at(0), 'Wattala Junction');
        await tester.enterText(formFields.at(2), '701234567');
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
        expect(
          find.text('Your request details are ready — not sent yet.'),
          findsOneWidget,
        );
        expect(find.text('OK'), findsOneWidget);

        // 4. Tapping "OK" closes bottom sheet and pops back to RescueLink Home screen
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        // Bottom navigation bar is fully visible on Home
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
      },
    );
  });

  group('My Requests Screen & QR Code Tests (Reference Image 1)', () {
    setUp(() {
      RescueRequestRepository.instance.clear();
    });

    test(
      'generateLocalReferenceId produces RL-YYYYMMDD-XXXX formatted IDs',
      () {
        final now = DateTime(2026, 11, 30, 10, 0);
        final id1 = RescueRequestRepository.generateLocalReferenceId(now);
        expect(id1, 'RL-20261130-0001');

        final req = createSampleRequest().copyWith(localReferenceId: id1);
        RescueRequestRepository.instance.addRequest(req);

        final id2 = RescueRequestRepository.generateLocalReferenceId(now);
        expect(id2, 'RL-20261130-0002');
      },
    );

    testWidgets('Empty state displays when no requests exist', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Requests'), findsOneWidget);
      expect(
        find.text('Track your submitted emergency and relief requests.'),
        findsOneWidget,
      );
      expect(find.text('No Active Requests'), findsOneWidget);
      expect(find.text('Request Help'), findsOneWidget);
    });

    testWidgets('Loads Relief history and opens its SOS-free details', (
      tester,
    ) async {
      _testReliefRequests = [
        ReliefRequestModel(
          id: 'relief-history-1',
          affectedPersonCount: 3,
          urgency: 'High',
          locationDescription: 'Kaduwela Centre',
          status: 'Submitted',
          createdAt: DateTime.utc(2026, 3, 10),
          items: [
            ReliefRequestItemModel(
              category: 'Drinking Water',
              itemName: 'Bottled water',
              unit: 'bottle',
              quantity: 12,
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        _withRescueLinkProviders(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('relief-history-1'), findsNWidgets(2));
      expect(find.text('Relief support · Drinking water'), findsOneWidget);
      expect(find.text('Kaduwela Centre'), findsOneWidget);

      await tester.tap(find.text('View details'));
      await tester.pumpAndSettle();
      expect(find.text('Request QR Code'), findsNothing);
      expect(find.text('Backup Verification Code'), findsNothing);
      expect(find.text('relief-history-1'), findsOneWidget);
    });

    testWidgets(
      'Displays request info card and Request QR Code card for unsent request',
      (tester) async {
        final request = createSampleRequest(
          category: 'Rescue / Evacuation',
          location: 'Kinniya, Trincomalee, Sri Lanka',
          phone: '771234567',
        );
        RescueRequestRepository.instance.addRequest(request);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Request ID appears in both the ChoiceChip selector and Info Card
        expect(find.text('RL-DEMO-4829'), findsNWidgets(2));

        // Info card fields
        expect(find.text('Request ID'), findsOneWidget);
        expect(find.text('Help Type'), findsOneWidget);
        expect(find.text('Rescue / Evacuation'), findsOneWidget);
        expect(find.text('Location'), findsOneWidget);
        expect(find.text('Kinniya, Trincomalee, Sri Lanka'), findsOneWidget);
        expect(find.text('Submitted At'), findsOneWidget);
        expect(find.text('Current Status'), findsOneWidget);
        expect(find.text('Not sent'), findsOneWidget);

        // Request QR Code card replaces Request Tracking
        expect(find.text('Request QR Code'), findsOneWidget);
        expect(
          find.text(
            'Reference only; this QR code is not verified by the server.',
          ),
          findsOneWidget,
        );
        expect(find.byType(CustomPaint), findsWidgets);

        // Offline request must not fabricate server receipt
        expect(find.text('Received'), findsNothing);

        // Tracking timeline is completely removed
        expect(find.text('Request Tracking'), findsNothing);
        expect(find.text('Under Review'), findsNothing);
        expect(find.text('In Progress'), findsNothing);
        expect(find.text('Completed'), findsNothing);

        // Strictly NO buttons like Download, Share, OTP, or Continue
        expect(find.text('Download QR Code'), findsNothing);
        expect(find.text('Share'), findsNothing);
        expect(find.text('Continue'), findsNothing);
      },
    );

    testWidgets(
      'Server acknowledged request displays Received badge without equating receipt to rescue dispatch',
      (tester) async {
        final request =
            createSampleRequest(
              category: 'Flood',
              location: 'Kelaniya River Road',
            ).copyWith(
              serverRequestId: 'RL-20261114-0047',
              transmissionStatus: 'Received',
              acknowledgedAt: DateTime(2026, 11, 14, 10, 24),
            );
        RescueRequestRepository.instance.addRequest(request);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Request ID appears in both ChoiceChip selector and Info Card
        expect(find.text('RL-20261114-0047'), findsNWidgets(2));
        expect(find.text('Received'), findsOneWidget);
        expect(find.text('Not sent'), findsNothing);
        expect(find.text('Request QR Code'), findsOneWidget);

        expect(find.byType(CustomPaint), findsWidgets);
        expect(find.text('Request Tracking'), findsNothing);

        // Server receipt is not equated to dispatch or completion
        expect(find.text('In Progress'), findsNothing);
        expect(find.text('Completed'), findsNothing);
      },
    );

    testWidgets(
      'Multi-request selection lets user switch active request and updates details & QR',
      (tester) async {
        final req1 = createSampleRequest().copyWith(
          localReferenceId: 'RL-20261130-0001',
          serverRequestId: 'REQ-ALPHA',
          location: 'Location Alpha',
        );
        final req2 = createSampleRequest().copyWith(
          localReferenceId: 'RL-20261130-0002',
          serverRequestId: 'REQ-BETA',
          location: 'Location Beta',
        );
        RescueRequestRepository.instance.addRequest(req1);
        RescueRequestRepository.instance.addRequest(req2);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Selector chips visible
        expect(find.text('REQ-BETA'), findsWidgets);
        expect(find.text('REQ-ALPHA'), findsWidgets);

        // First request (REQ-BETA) initially active
        expect(find.text('Location Beta'), findsOneWidget);

        // Tap on REQ-ALPHA
        await tester.tap(find.widgetWithText(ChoiceChip, 'REQ-ALPHA'));
        await tester.pumpAndSettle();

        // Location Alpha is now shown
        expect(find.text('Location Alpha'), findsOneWidget);
        expect(find.text('Request QR Code'), findsOneWidget);
      },
    );

    testWidgets(
      'Displays previously entered 6-digit code in 6 read-only boxes and preserves leading zeros',
      (tester) async {
        final req = createSampleRequest(demoCode: '001234').copyWith(
          localReferenceId: 'RL-20261130-0001',
          verificationCode: '001234',
        );
        RescueRequestRepository.instance.addRequest(req);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Heading and subtitle for backup code
        expect(find.text('Backup Verification Code'), findsOneWidget);
        expect(
          find.text('This locally stored code is not verified by the server.'),
          findsOneWidget,
        );

        // Verify 6 read-only digit boxes preserving leading zeros ('0', '0', '1', '2', '3', '4')
        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
      },
    );

    testWidgets(
      'Preserves legacy 4-digit requests without invalidation and switches seamlessly to 6-digit requests',
      (tester) async {
        final legacyReq = createSampleRequest(demoCode: '0042').copyWith(
          localReferenceId: 'RL-20261130-0001',
          serverRequestId: 'REQ-LEGACY',
          verificationCode: '0042',
        );
        final sixDigitReq = createSampleRequest(demoCode: '135790').copyWith(
          localReferenceId: 'RL-20261201-0002',
          serverRequestId: 'REQ-6DIGIT',
          verificationCode: '135790',
        );
        RescueRequestRepository.instance.addRequest(legacyReq);
        RescueRequestRepository.instance.addRequest(sixDigitReq);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Latest is 6-digit request: 1, 3, 5, 7, 9, 0
        expect(find.text('1'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);

        // Switch to legacy 4-digit request: 0, 0, 4, 2
        await tester.tap(find.widgetWithText(ChoiceChip, 'REQ-LEGACY'));
        await tester.pumpAndSettle();
        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('4'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
      },
    );

    testWidgets(
      'Displays localized fallback notice when request has no verification code without generating dummy code',
      (tester) async {
        final req = createSampleRequest(demoCode: null).copyWith(
          localReferenceId: 'RL-20261130-0003',
          verificationCode: null,
        );
        RescueRequestRepository.instance.addRequest(req);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        expect(find.text('Backup Verification Code'), findsOneWidget);
        expect(find.text('No verification code provided'), findsOneWidget);
        // Ensure no boxes rendered when code is missing
        expect(find.text('0'), findsNothing);
        expect(find.text('4'), findsNothing);
      },
    );

    testWidgets(
      'Switching request IDs updates both QR code and the 6-digit verification code',
      (tester) async {
        final req1 = createSampleRequest(demoCode: '135792').copyWith(
          localReferenceId: 'RL-20261130-0001',
          serverRequestId: 'REQ-1',
          verificationCode: '135792',
        );
        final req2 = createSampleRequest(demoCode: '046801').copyWith(
          localReferenceId: 'RL-20261130-0002',
          serverRequestId: 'REQ-2',
          verificationCode: '046801',
        );
        RescueRequestRepository.instance.addRequest(req1);
        RescueRequestRepository.instance.addRequest(req2);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        // Initial active is REQ-2 (latest): 046801
        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('4'), findsOneWidget);
        expect(find.text('6'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // Switch to REQ-1: 135792
        await tester.tap(find.widgetWithText(ChoiceChip, 'REQ-1'));
        await tester.pumpAndSettle();

        expect(find.text('1'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
      },
    );

    testWidgets(
      'Entering 6-digit verification code in RequestDetailsScreen syncs to RescueRequestRepository and appears in MyRequestsScreen',
      // SOS request details no longer show the local QR / backup code.
      skip: true,
      (tester) async {
        final initialReq = createSampleRequest().copyWith(
          localReferenceId: 'RL-20261130-0099',
          verificationCode: null,
          demoBackupReferenceCode: null,
        );
        RescueRequestRepository.instance.addRequest(initialReq);

        // Render RequestDetailsScreen
        await tester.pumpWidget(
          MaterialApp(home: RequestDetailsScreen(request: initialReq)),
        );
        await tester.pumpAndSettle();

        // Enter 6 digits into the 6 input fields: 0, 9, 1, 5, 4, 2
        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(6));

        await tester.enterText(textFields.at(0), '0');
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(1), '9');
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(2), '1');
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(3), '5');
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(4), '4');
        await tester.pumpAndSettle();
        await tester.enterText(textFields.at(5), '2');
        await tester.pumpAndSettle();

        // Check repository was synced with leading zero preserved
        final storedReq = RescueRequestRepository.instance.requests.firstWhere(
          (r) => r.localReferenceId == 'RL-20261130-0099',
        );
        expect(storedReq.verificationCode, '091542');

        // Now open MyRequestsScreen and verify 091542 appears in the 6 digit boxes
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();

        expect(find.text('0'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
      },
    );
  });

  group('My Profile Screen & Red Log Out Tests (Reference Image 1)', () {
    setUp(() {
      RescueProfileRepository.instance.reset();
    });

    testWidgets(
      'Displays profile layout with fallback Not added and red Log Out button',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyProfileScreen())),
        );
        await tester.pumpAndSettle();

        // Header and title
        expect(find.text('My Profile'), findsOneWidget);
        expect(
          find.text('Manage your details and preferences.'),
          findsOneWidget,
        );
        expect(find.text('Your Profile'), findsOneWidget);

        // Personal Details card with 'Not added'
        expect(find.text('Personal Details'), findsOneWidget);
        expect(find.text('Name'), findsOneWidget);
        expect(find.text('Contact Number'), findsOneWidget);
        expect(find.text('Preferred Language'), findsOneWidget);
        expect(
          find.text('Not added'),
          findsNWidgets(2),
        ); // Name & contact number
        expect(find.text('English'), findsOneWidget);

        // Edit Profile button
        expect(find.text('Edit Profile'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

        // Red Log Out button matching #DC2626
        expect(find.text('Log Out'), findsOneWidget);
        expect(find.byIcon(Icons.logout_rounded), findsOneWidget);

        final logoutButton = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Log Out'),
        );
        final side = logoutButton.style?.side?.resolve({})?.color;
        expect(side, const Color(0xFFDC2626));
      },
    );

    testWidgets(
      'Tapping Preferred Language opens language selector bottom sheet',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyProfileScreen())),
        );
        await tester.pumpAndSettle();

        // Tap Preferred Language row
        await tester.tap(find.text('Preferred Language'));
        await tester.pumpAndSettle();

        expect(find.text('Select Preferred Language'), findsOneWidget);
        expect(find.text('English'), findsWidgets);
        expect(find.text('Tamil'), findsOneWidget);
        expect(find.text('Sinhala'), findsOneWidget);

        // Select Tamil
        await tester.tap(find.text('Tamil'));
        await tester.pumpAndSettle();

        // Profile updated to Tamil
        expect(
          RescueProfileRepository.instance.currentProfile.preferredLanguage,
          'Tamil',
        );
      },
    );

    testWidgets(
      'EditProfileScreen allows updating details and has strictly NO bottom nav',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: EditRescueProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Zero bottom nav
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
          isNull,
        );

        // Enter name and phone
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter your name'),
          'Kamal Perera',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'e.g. 0771234567'),
          '0771234567',
        );
        // Select Sinhala
        await tester.tap(find.text('Sinhala'));
        await tester.pumpAndSettle();

        // Save
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        final profile = RescueProfileRepository.instance.currentProfile;
        expect(profile.name, 'Kamal Perera');
        expect(profile.contactNumber, '0771234567');
        expect(profile.preferredLanguage, 'Sinhala');
      },
    );
  });

  group('Requirement 17: Multi-screen widths (320-480px) and Text Scale Responsiveness', () {
    const testWidths = [320.0, 360.0, 375.0, 390.0, 393.0, 414.0, 430.0, 480.0];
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
              description:
                  'Emergency rescue needed for a large family with infants.',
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

        testWidgets(
          'MyRequestsScreen zero overflow at ${width}px with textScale $textScale',
          (tester) async {
            tester.view.physicalSize = Size(width * 2, 852 * 2);
            tester.view.devicePixelRatio = 2.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            final sample = createSampleRequest(
              category: 'Rescue / Evacuation',
              location: 'Kinniya, Trincomalee, Sri Lanka',
            );
            RescueRequestRepository.instance.addRequest(sample);

            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 852),
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: const Scaffold(body: MyRequestsScreen()),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(MyRequestsScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'MyProfileScreen zero overflow at ${width}px with textScale $textScale',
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
                  child: const Scaffold(body: MyProfileScreen()),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(MyProfileScreen), findsOneWidget);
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

        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        // Simulate attaching a photo by setting photoBytes via state
        final state = tester.state(find.byType(RequestHelpScreen)) as dynamic;
        // Create 1x1 transparent png byte array
        final dummyBytes = Uint8List.fromList([
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0x00,
          0x00,
          0x00,
          0x0D,
          0x49,
          0x48,
          0x44,
          0x52,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x00,
          0x00,
          0x01,
          0x08,
          0x06,
          0x00,
          0x00,
          0x00,
          0x1F,
          0x15,
          0xC4,
          0x89,
          0x00,
          0x00,
          0x00,
          0x0A,
          0x49,
          0x44,
          0x41,
          0x54,
          0x78,
          0x9C,
          0x63,
          0x00,
          0x01,
          0x00,
          0x00,
          0x05,
          0x00,
          0x01,
          0x0D,
          0x0A,
          0x2D,
          0xB4,
          0x00,
          0x00,
          0x00,
          0x00,
          0x49,
          0x45,
          0x4E,
          0x44,
          0xAE,
          0x42,
          0x60,
          0x82,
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

  group('Requirement: Remove Back Buttons from Main Bottom-Nav Pages', () {
    testWidgets('MyRequestsScreen has NO back arrow button', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      expect(find.text('My Requests'), findsOneWidget);
    });

    testWidgets('MyProfileScreen has NO back arrow button', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MyProfileScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      expect(find.text('My Profile'), findsOneWidget);
    });

    testWidgets(
      'RescueLinkHomeScreen shows ARAN back button on Home tab only; My Requests and Profile tabs have NO back arrow',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 0)),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('rescuelink_home_back_button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

        for (int i = 1; i < 3; i++) {
          await tester.pumpWidget(
            MaterialApp(
              home: RescueLinkHomeScreen(key: ValueKey(i), initialIndex: i),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
        }
      },
    );

    testWidgets('True secondary screens DO have back arrow buttons', (
      tester,
    ) async {
      // RequestHelpScreen
      await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // RequestDetailsScreen
      final sample = createSampleRequest();
      await tester.pumpWidget(
        MaterialApp(home: RequestDetailsScreen(request: sample)),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // EditRescueProfileScreen
      await tester.pumpWidget(
        const MaterialApp(home: EditRescueProfileScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });
  });

  group('Requirement: Full-Page Localization (English, Tamil, Sinhala)', () {
    setUp(() {
      RescueProfileRepository.instance.reset();
    });

    testWidgets(
      'Switching to Tamil localizes Home, My Requests, My Profile, Request Help, and Request Details',
      (tester) async {
        // Set language to Tamil
        RescueProfileRepository.instance.setLanguage('Tamil');

        // 1. Home Screen in Tamil
        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('முகப்பு'), findsOneWidget);
        expect(find.text('எனது கோரிக்கைகள்'), findsOneWidget);
        expect(find.text('சுயவிவரம்'), findsOneWidget);
        expect(find.text('உதவி கோருக'), findsOneWidget);
        expect(find.text('பேரிடர் தகவல்கள்'), findsOneWidget);
        expect(find.text('தங்குமிடங்கள்'), findsOneWidget);
        expect(find.text('பாதுகாப்பு வழிகாட்டி'), findsOneWidget);

        // 2. My Requests in Tamil
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('எனது கோரிக்கைகள்'), findsOneWidget);
        expect(
          find.text(
            'நீங்கள் சமர்ப்பித்த அவசர மற்றும் நிவாரண கோரிக்கைகளைக் கண்காணிக்கவும்.',
          ),
          findsOneWidget,
        );
        expect(find.text('செயலில் உள்ள கோரிக்கைகள் இல்லை'), findsOneWidget);

        // 3. My Profile in Tamil
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyProfileScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('எனது சுயவிவரம்'), findsOneWidget);
        expect(find.text('உங்கள் சுயவிவரம்'), findsOneWidget);
        expect(find.text('தனிப்பட்ட விவரங்கள்'), findsOneWidget);
        expect(find.text('சுயவிவரத்தைத் திருத்து'), findsOneWidget);
        expect(find.text('வெளியேறு'), findsOneWidget);

        // 4. Request Help in Tamil
        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();
        expect(find.text('உதவி கோருக'), findsOneWidget);
        expect(find.text('அவசர வகை'), findsOneWidget);
        expect(find.text('உங்கள் இடம்'), findsOneWidget);
        expect(find.text('உங்கள் தேவையை விவரிக்கவும்'), findsOneWidget);
        expect(find.text('தொடர்பு எண்'), findsOneWidget);

        // 5. Request Details in Tamil
        final sample = createSampleRequest();
        await tester.pumpWidget(
          MaterialApp(home: RequestDetailsScreen(request: sample)),
        );
        await tester.pumpAndSettle();
        expect(find.text('கோரிக்கை விவரங்கள்'), findsOneWidget);
        expect(find.text('கோரிக்கை QR குறியீடு'), findsOneWidget);
        expect(find.text('காப்பு சரிபார்ப்புக் குறியீடு'), findsOneWidget);
        expect(
          find.text('இந்த உள்ளூர் குறியீடு சேவையகத்தால் சரிபார்க்கப்படாது.'),
          findsOneWidget,
        );
        expect(find.text('தொடரவும்'), findsOneWidget);

        // 6. Find Shelters in Tamil
        await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
        await tester.pumpAndSettle();
        expect(find.text('தங்குமிடங்களைக் கண்டறிக'), findsOneWidget);
        expect(
          find.text(
            'உங்களுக்கு அருகிலுள்ள பாதுகாப்பான பகுதிகளைக் கண்டறியவும்.',
          ),
          findsOneWidget,
        );
        expect(find.text('தங்குமிட இடங்கள் (3)'), findsOneWidget);
        expect(
          find.text(
            'யாழ் நகரத்திலிருந்து குறிப்பு தூரங்கள். செயல்பாட்டு நிலை சரிபார்க்கப்படவில்லை.',
          ),
          findsOneWidget,
        );
        expect(find.text('தற்காலிக தங்குமிடம்'), findsOneWidget);
        expect(find.text('10 கி.மீ தொலைவில்'), findsOneWidget);
        // Official shelter names remain untranslated
        expect(find.text('St. Antony’s Church'), findsOneWidget);

        // 7. My Requests with active submitted request in Tamil (6-digit code)
        final activeReq =
            createSampleRequest(
              category: 'Custom Medicine Need',
              location: 'Jaffna Town',
              demoCode: '004218',
            ).copyWith(
              localReferenceId: 'RL-20261130-0042',
              verificationCode: '004218',
            );
        RescueRequestRepository.instance.addRequest(activeReq);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('கோரிக்கை எண்'), findsOneWidget);
        expect(find.text('உதவி வகை'), findsOneWidget);
        expect(find.text('இடம்'), findsOneWidget);
        expect(find.text('சமர்ப்பிக்கப்பட்ட நேரம்'), findsOneWidget);
        expect(find.text('தற்போதைய நிலை'), findsOneWidget);
        expect(find.text('கோரிக்கை QR குறியீடு'), findsOneWidget);
        expect(find.text('காப்பு சரிபார்ப்புக் குறியீடு'), findsOneWidget);
        expect(
          find.text('இந்த உள்ளூர் குறியீடு சேவையகத்தால் சரிபார்க்கப்படாது.'),
          findsOneWidget,
        );
        // User entered custom category is preserved as-is
        expect(find.text('Custom Medicine Need'), findsOneWidget);
        // 6-digit code preserved with leading zeros
        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('4'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
      },
    );

    testWidgets(
      'Switching to Sinhala localizes Home, My Requests, My Profile, Request Help, and Request Details',
      (tester) async {
        // Set language to Sinhala
        RescueProfileRepository.instance.setLanguage('Sinhala');

        // 1. Home Screen in Sinhala
        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('මුල් පිටුව'), findsOneWidget);
        expect(find.text('මගේ ඉල්ලීම්'), findsOneWidget);
        expect(find.text('පැතිකඩ'), findsOneWidget);
        expect(find.text('උදව් ඉල්ලන්න'), findsOneWidget);
        expect(find.text('ආපදා යාවත්කාලීන'), findsOneWidget);
        expect(find.text('ආරක්ෂිත ස්ථාන'), findsOneWidget);
        expect(find.text('ආරක්ෂිත මාර්ගෝපදේශය'), findsOneWidget);

        // 2. My Requests in Sinhala
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('මගේ ඉල්ලීම්'), findsOneWidget);
        expect(
          find.text('ඔබ ඉදිරිපත් කළ හදිසි සහ සහන ඉල්ලීම් නිරීක්ෂණය කරන්න.'),
          findsOneWidget,
        );
        expect(find.text('ක්‍රියාකාරී ඉල්ලීම් නොමැත'), findsOneWidget);

        // 3. My Profile in Sinhala
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyProfileScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('මගේ පැතිකඩ'), findsOneWidget);
        expect(find.text('ඔබගේ පැතිකඩ'), findsOneWidget);
        expect(find.text('පුද්ගලික විස්තර'), findsOneWidget);
        expect(find.text('පැතිකඩ සංස්කරණය'), findsOneWidget);
        expect(find.text('ඉවත් වන්න'), findsOneWidget);

        // 4. Request Help in Sinhala
        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();
        expect(find.text('උදව් ඉල්ලන්න'), findsOneWidget);
        expect(find.text('හදිසි අවස්ථා වර්ගය'), findsOneWidget);
        expect(find.text('ඔබගේ ස්ථානය'), findsOneWidget);
        expect(find.text('ඔබගේ අවශ්‍යතාවය විස්තර කරන්න'), findsOneWidget);
        expect(find.text('දුරකථන අංකය'), findsOneWidget);

        // 5. Request Details in Sinhala
        final sample = createSampleRequest();
        await tester.pumpWidget(
          MaterialApp(home: RequestDetailsScreen(request: sample)),
        );
        await tester.pumpAndSettle();
        expect(find.text('ඉල්ලීම් විස්තර'), findsOneWidget);
        expect(find.text('ඉල්ලීම් QR කේතය'), findsOneWidget);
        expect(find.text('අතිරේක තහවුරු කිරීමේ කේතය'), findsOneWidget);
        expect(
          find.text('මෙම දේශීය කේතය සේවාදායකය මගින් තහවුරු නොකෙරේ.'),
          findsOneWidget,
        );
        expect(find.text('ඉදිරියට යන්න'), findsOneWidget);

        // 6. Find Shelters in Sinhala
        await tester.pumpWidget(const MaterialApp(home: FindSheltersScreen()));
        await tester.pumpAndSettle();
        expect(find.text('ආරක්ෂිත ස්ථාන සොයන්න'), findsOneWidget);
        expect(
          find.text('ඔබට ආසන්න ක්‍රියාකාරී ආරක්ෂිත ස්ථාන සොයන්න.'),
          findsOneWidget,
        );
        expect(find.text('ආරක්ෂිත ස්ථාන (3)'), findsOneWidget);
        expect(find.text('තාවකාලික නවාතැන'), findsOneWidget);
        expect(find.text('10 කි.මී. දුරින්'), findsOneWidget);
        expect(find.text('St. Antony’s Church'), findsOneWidget);

        // 7. My Requests with active submitted request in Sinhala (6-digit code)
        final activeReq =
            createSampleRequest(
              category: 'Custom Medicine Need',
              location: 'Kandy Road',
              demoCode: '078912',
            ).copyWith(
              localReferenceId: 'RL-20261130-0789',
              verificationCode: '078912',
            );
        RescueRequestRepository.instance.addRequest(activeReq);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: MyRequestsScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('ඉල්ලීම් අංකය'), findsOneWidget);
        expect(find.text('උපකාර වර්ගය'), findsOneWidget);
        expect(find.text('ස්ථානය'), findsOneWidget);
        expect(find.text('ඉදිරිපත් කළ වේලාව'), findsOneWidget);
        expect(find.text('වත්මන් තත්ත්වය'), findsOneWidget);
        expect(find.text('ඉල්ලීම් QR කේතය'), findsOneWidget);
        expect(find.text('අතිරේක තහවුරු කිරීමේ කේතය'), findsOneWidget);
        expect(
          find.text('මෙම දේශීය කේතය සේවාදායකය මගින් තහවුරු නොකෙරේ.'),
          findsOneWidget,
        );
        expect(find.text('Custom Medicine Need'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
      },
    );

    testWidgets(
      'Requirement: 4 Emergency Types and Other Custom Input Field Behavior',
      (tester) async {
        RescueProfileRepository.instance.setLanguage('English');
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        // 1. Exactly four emergency type cards are displayed
        expect(find.text('Disaster'), findsOneWidget);
        expect(find.text('Food & Water'), findsOneWidget);
        expect(find.text('Medical'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);

        // Verify custom input is NOT visible initially (Disaster is selected by default)
        expect(find.text('Specify Emergency Type'), findsNothing);
        expect(find.text('Enter your emergency type'), findsNothing);

        // 2. Tap Other -> Specify Emergency Type field appears
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();

        expect(find.text('Specify Emergency Type'), findsOneWidget);
        expect(find.text('Enter your emergency type'), findsOneWidget);

        // 3. Try to submit with empty Other -> validation error appears
        // When Other is selected, TextField 0 is Other, TextField 1 is Location, TextField 2 is Description, TextField 3 is Phone
        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Enter your village, landmark or address',
          ),
          'Galle Fort',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '7X XXX XXXX (9 digits without 0)'),
          '712345678',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(find.text('Please specify the emergency type'), findsOneWidget);
        expect(find.byType(RequestDetailsScreen), findsNothing);

        // Whitespace only also rejected
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter your emergency type'),
          '   ',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(find.text('Please specify the emergency type'), findsOneWidget);
        expect(find.byType(RequestDetailsScreen), findsNothing);

        // 4. Enter valid custom emergency type -> Submit succeeds and carries custom type to details
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter your emergency type'),
          'Water Rescue',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(find.byType(RequestDetailsScreen), findsOneWidget);
        expect(find.text('Water Rescue'), findsOneWidget);

        // 5. Selecting Disaster/Medical/Food & Water hides the Specify field
        Navigator.of(tester.element(find.byType(RequestDetailsScreen))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Medical'));
        await tester.pumpAndSettle();

        expect(find.text('Specify Emergency Type'), findsNothing);
        expect(find.text('Enter your emergency type'), findsNothing);
      },
    );
  });

  group('Requirement: Direct Back Navigation Without Unsent SOS Details Confirmation', () {
    setUp(() {
      RescueRequestRepository.instance.clear();
      RescueProfileRepository.instance.reset();
      RescueProfileRepository.instance.setLanguage('English');
      RescueLinkHomeScreen.selectTab(0);
    });

    testWidgets(
      'Top-left back arrow returns directly to Home without confirmation popup even when form has unsent data, preserving existing requests',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Seed an existing saved request with QR payload and Not sent status
        final existing = RescueRequestModel(
          localReferenceId: 'RL-20261201-EXISTING',
          emergencyCategory: 'Flood',
          location: 'Kelaniya River Road, Gampaha',
          description: 'Need boat evacuation',
          contactNumber: '771234567',
          createdAt: DateTime(2026, 12, 1, 10, 0),
          transmissionStatus: 'Not sent',
          qrPayload: 'RESCUELINK|RL-20261201-EXISTING',
        );
        RescueRequestRepository.instance.addRequest(existing);

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 0)),
        );
        await tester.pumpAndSettle();

        // Navigate Home -> Request Help
        await tester.tap(find.text('Request\nHelp'));
        await tester.pumpAndSettle();
        expect(find.byType(RequestHelpScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        // Fill unfinished SOS details
        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), 'Matara Town');
        await tester.enterText(textFields.at(1), 'Need medical supplies');
        await tester.enterText(textFields.at(2), '771234567');
        await tester.pumpAndSettle();

        // Tap top-left back arrow
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // No confirmation popup or dialog options
        expect(find.text('Unsent SOS Details'), findsNothing);
        expect(find.text('Stay on Form'), findsNothing);
        expect(find.text('Leave to Home'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);

        // Directly back on single RescueLinkHomeScreen without auto-submitting
        expect(find.byType(RequestHelpScreen), findsNothing);
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(RescueLinkHomeScreen.tabNotifier.value, 0);
        expect(RescueRequestRepository.instance.requests.length, 1);
        expect(
          RescueRequestRepository.instance.requests.first.localReferenceId,
          'RL-20261201-EXISTING',
        );
        expect(
          RescueRequestRepository.instance.requests.first.transmissionStatus,
          'Not sent',
        );
        expect(
          RescueRequestRepository.instance.requests.first.toQrPayload(),
          'RESCUELINK|RL-20261201-EXISTING',
        );
      },
    );

    testWidgets(
      'System/browser back returns directly to Home without confirmation dialog from pushed stack and root route without duplicating Home',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Case 1: Pushed from My Requests tab (tab index 1)
        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen(initialIndex: 1)),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Request Help'));
        await tester.pumpAndSettle();
        expect(find.byType(RequestHelpScreen), findsOneWidget);
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Enter your village, landmark or address',
          ),
          'Kalutara North',
        );
        await tester.pumpAndSettle();

        // Simulate Android system back / browser back
        await Navigator.of(tester.element(find.byType(RequestHelpScreen)))
            .maybePop();
        await tester.pumpAndSettle();

        expect(find.text('Unsent SOS Details'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(RequestHelpScreen), findsNothing);
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(RescueLinkHomeScreen.tabNotifier.value, 0);

        // Case 2: Opened as standalone root route -> maybePop replaces with single Home
        await tester.pumpWidget(const MaterialApp(home: RequestHelpScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-kind-emergency')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Enter your village, landmark or address',
          ),
          'Kandy City',
        );
        await tester.pumpAndSettle();

        await Navigator.of(tester.element(find.byType(RequestHelpScreen)))
            .maybePop();
        await tester.pumpAndSettle();

        expect(find.text('Unsent SOS Details'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(RequestHelpScreen), findsNothing);
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
      },
    );
  });
}
