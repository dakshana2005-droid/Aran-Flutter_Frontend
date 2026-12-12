import 'dart:typed_data';

import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/services/provider_registration_flow.dart';
import 'package:aran/modules/aran/role_management/repositories/role_application_api_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Applications implements RoleApplicationApiRepository {
  int created = 0;
  int frontUploads = 0;
  int backUploads = 0;
  bool front = false;
  bool back = false;
  bool failBack = true;
  bool submitted = false;

  ProviderIdentityDto get identity => ProviderIdentityDto(
    applicationId: 'application-id',
    status: submitted ? 'Submitted' : 'Draft',
    frontUploaded: front,
    backUploaded: back,
  );

  @override
  Future<ProviderOnboardingStatusDto> getProviderStatus({cancelToken}) async =>
      const ProviderOnboardingStatusDto(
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
    expect(roleCode, 'service_provider');
    expect(experienceYears, 3);
    created++;
    return RoleApplicationDto(
      applicationId: 'application-id', roleCode: roleCode, scope: 'nearfix',
      reason: reason, status: 'Pending', createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<ProviderIdentityDto> getIdentity(String applicationId) async => identity;

  @override
  Future<ProviderIdentityDto> uploadIdentity(String applicationId, String side, Uint8List bytes) async {
    if (side == 'front') {
      frontUploads++;
      front = true;
    } else {
      backUploads++;
      if (failBack) throw StateError('Storage unavailable');
      back = true;
    }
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

void main() {
  test('maps the existing experience ranges to their lower bounds', () {
    expect(ProviderRegistrationFlow.experienceLowerBound('Less than 1 year'), 0);
    expect(ProviderRegistrationFlow.experienceLowerBound('1–2 years'), 1);
    expect(ProviderRegistrationFlow.experienceLowerBound('3–4 years'), 3);
    expect(ProviderRegistrationFlow.experienceLowerBound('5–10 years'), 5);
    expect(ProviderRegistrationFlow.experienceLowerBound('3–5 years'), 3);
    expect(ProviderRegistrationFlow.experienceLowerBound('6–10 years'), 6);
    expect(ProviderRegistrationFlow.experienceLowerBound('More than 10 years'), 11);
    expect(ProviderRegistrationFlow.experienceLowerBound('unknown'), isNull);
  });
  test('resumes a partial upload without creating another application', () async {
    final flow = ProviderRegistrationFlow();
    final api = _Applications();
    flow.begin(RegistrationDraft(
      fullName: 'Example', phoneNumber: '+94700000000', email: 'test@example.test',
      password: 'not retained', agreedToTerms: true, selectedRole: 'service_provider',
      selectedServices: const {'electrical'}, experienceYears: '3–4 years', serviceArea: 'Colombo',
      aboutYou: 'Electrical service', nicFrontPhoto: Uint8List.fromList([1]),
      nicBackPhoto: Uint8List.fromList([2]),
    ));

    await expectLater(flow.submit(api), throwsStateError);
    expect(flow.matchesEmail('TEST@example.test'), isTrue);
    api.failBack = false;
    await flow.submit(api);
    expect(api.created, 1);
    expect(api.frontUploads, 1);
    expect(api.backUploads, 2);
    expect(api.submitted, isTrue);
    expect(flow.matchesEmail('test@example.test'), isFalse);
  });
  test('submits the application to the admin without NIC photos', () async {
    final flow = ProviderRegistrationFlow();
    final api = _Applications();
    flow.begin(RegistrationDraft(
      fullName: 'Example', phoneNumber: '+94700000000', email: 'test@example.test',
      password: 'not retained', agreedToTerms: true, selectedRole: 'service_provider',
      selectedServices: const {'electrical'}, experienceYears: '3–4 years', serviceArea: 'Colombo',
      aboutYou: 'Electrical service',
    ));

    await flow.submit(api);
    expect(api.created, 1);
    expect(api.frontUploads, 0);
    expect(api.backUploads, 0);
    expect(flow.matchesEmail('test@example.test'), isFalse);
  });
}
