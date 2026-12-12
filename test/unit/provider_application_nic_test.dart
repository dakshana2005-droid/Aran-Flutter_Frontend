import 'dart:typed_data';

import 'package:aran/modules/aran/role_management/repositories/role_application_api_repository.dart';
import 'package:aran/modules/nearfix/provider_application/provider_application_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Applications implements RoleApplicationApiRepository {
  int created = 0;
  final uploads = <String>[];
  bool failBack = false;
  bool submitted = false;
  String? pendingId;

  ProviderIdentityDto get identity => ProviderIdentityDto(
    applicationId: 'app-1',
    status: submitted ? 'Submitted' : 'Draft',
    frontUploaded: uploads.contains('front'),
    backUploaded: uploads.contains('back'),
  );

  @override
  Future<ProviderOnboardingStatusDto> getProviderStatus({cancelToken}) async =>
      ProviderOnboardingStatusDto(
        applicationId: pendingId,
        applicationStatus: pendingId == null ? null : 'Pending',
        identityVerificationStatus: 'Pending',
        providerAccessEnabled: false,
        nicSubmissionAvailable: false,
      );

  @override
  Future<RoleApplicationDto> submitApplication({
    required String roleCode,
    required String reason,
    String? specialization,
    int? experienceYears,
    String? serviceArea,
    String? professionalDescription,
    cancelToken,
  }) async {
    created++;
    pendingId = 'app-1';
    return RoleApplicationDto(
      applicationId: 'app-1', roleCode: roleCode, scope: 'nearfix',
      reason: reason, status: 'Pending', createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<ProviderIdentityDto> getIdentity(String applicationId) async => identity;

  @override
  Future<ProviderIdentityDto> uploadIdentity(
    String applicationId,
    String side,
    Uint8List bytes,
  ) async {
    if (side == 'back' && failBack) throw StateError('Storage unavailable');
    uploads.add(side);
    return identity;
  }

  @override
  Future<ProviderIdentityDto> submitIdentity(String applicationId) async {
    submitted = true;
    return identity;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderApplicationDraft _validDraft() => ProviderApplicationDraft({
  'name': 'Local Applicant',
  'email': 'applicant@example.test',
  'phone': '+94 77 123 4567',
  'address': 'Private address',
  'categories': ['Electrical'],
  'experience': '3–5 years',
  'title': 'Electrician',
  'about': 'Residential service experience.',
  'languages': ['English'],
  'district': 'Colombo',
  'city': 'Maharagama',
  'radius': '12',
  'location': 'Maharagama town',
  'days': ['Monday'],
  'start': 540,
  'end': 1020,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderApplicationRepository repository(_Applications api) =>
      ProviderApplicationRepository(enabled: true, accountId: () => 'account')
        ..attachApiRepository(api);

  test('requires distinct NIC front and back photos before calling the API', () async {
    final api = _Applications();
    final repo = repository(api);
    expect(repo.requiresNic, isTrue);
    await expectLater(
      repo.submit(_validDraft(), acknowledged: true),
      throwsStateError,
    );
    await expectLater(
      repo.submit(
        _validDraft(),
        acknowledged: true,
        nicFront: Uint8List.fromList([1]),
        nicBack: Uint8List.fromList([1]),
      ),
      throwsStateError,
    );
    expect(api.created, 0);
  });

  test('uploads and submits NIC with the application and resumes a failed upload', () async {
    final api = _Applications()..failBack = true;
    final repo = repository(api);
    final front = Uint8List.fromList([1]);
    final back = Uint8List.fromList([2]);

    await expectLater(
      repo.submit(_validDraft(), acknowledged: true, nicFront: front, nicBack: back),
      throwsStateError,
    );
    expect(repo.current, isNull);

    api.failBack = false;
    final application = await repo.submit(
      _validDraft(),
      acknowledged: true,
      nicFront: front,
      nicBack: back,
    );
    expect(application.id, 'app-1');
    expect(api.created, 1);
    expect(api.uploads, ['front', 'back']);
    expect(api.submitted, isTrue);
  });
}
