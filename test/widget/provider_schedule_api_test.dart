import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/nearfix/home/repositories/nearfix_provider_api_repository.dart';
import 'package:aran/modules/nearfix/home/screens/availability_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScheduleApi implements NearFixProviderApiRepository {
  Map<String, dynamic>? submitted;
  @override
  Future<Map<String, dynamic>?> getMySchedule() async => null;
  @override
  Future<Map<String, dynamic>> setMySchedule(Map<String, dynamic> schedule) async {
    submitted = schedule;
    throw StateError('Unavailable');
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('failed backend save does not show success or save preview data', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DemoAvailabilityStore.reset();
    final api = _ScheduleApi();
    final session = AuthSessionService(
      secureStorage: SecureStorageService(),
      initialState: const AuthSessionState(status: AuthStatus.authenticated,
          userId: 'provider', roles: ['service_provider']),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(ProviderScope(overrides: [
      authSessionServiceProvider.overrideWithValue(session),
      nearFixProviderApiRepositoryProvider.overrideWithValue(api),
    ], child: const MaterialApp(home: AvailabilityScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('day_Sunday')));
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(api.submitted?['workingDaysMask'], 127);
    expect(find.text('Availability could not be saved. Please reopen and try again.'), findsOneWidget);
    expect(DemoAvailabilityStore.selectedDays.contains(7), isFalse);
    expect(find.byType(AvailabilityScreen), findsOneWidget);
  });
}
