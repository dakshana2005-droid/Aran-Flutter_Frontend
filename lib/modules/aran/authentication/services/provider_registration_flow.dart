import '../models/registration_draft.dart';
import '../../role_management/repositories/role_application_api_repository.dart';

/// Holds a provider's registration details only for the current app session.
class ProviderRegistrationFlow {
  static int? experienceLowerBound(String? range) {
    if (range == 'Less than 1 year') return 0;
    if (range == 'More than 10 years') return 11;
    final match = RegExp(r'^(\d+)[–-]\d+ years$').firstMatch(range ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }
  RegistrationDraft? _draft;
  String? _applicationId;

  bool matchesEmail(String email) =>
      _draft?.email?.trim().toLowerCase() == email.trim().toLowerCase();

  void begin(RegistrationDraft draft) {
    _draft = draft.copyWith(password: '');
    _applicationId = null;
  }

  void clear() {
    _draft = null;
    _applicationId = null;
  }

  Future<void> submit(RoleApplicationApiRepository repository) async {
    final draft = _draft;
    if (draft == null) {
      throw StateError('Provider registration details are unavailable.');
    }
    var applicationId = _applicationId;
    if (applicationId == null) {
      final status = await repository.getProviderStatus();
      if (status.applicationStatus == 'Pending') {
        applicationId = status.applicationId;
      } else if (status.applicationId != null) {
        throw StateError('An existing provider application needs review.');
      }
    }
    if (applicationId == null) {
      final experience = experienceLowerBound(draft.experienceYears);
      if (experience == null) throw StateError('Experience is unavailable.');
      final result = await repository.submitApplication(
        roleCode: 'service_provider',
        reason: draft.aboutYou ?? '',
        specialization: draft.selectedServices.join(', '),
        experienceYears: experience,
        serviceArea: draft.serviceArea,
        professionalDescription: draft.aboutYou,
      );
      if (result.applicationId.isEmpty || result.status != 'Pending') {
        throw StateError('Provider application response is invalid.');
      }
      applicationId = result.applicationId;
    }
    _applicationId = applicationId;
    // NIC photos are optional: without them the application still reaches
    // the admin, who can approve it without an identity case.
    if (!draft.hasValidNicPhotos) {
      _draft = null;
      return;
    }
    var identity = await repository.getIdentity(applicationId);
    if (identity.status == 'Submitted' || identity.status == 'Approved') {
      _draft = null;
      return;
    }
    if (identity.status != 'Draft' && identity.status != 'CorrectionRequired') {
      throw StateError('Provider identity needs review.');
    }
    if (!identity.frontUploaded) {
      identity = await repository.uploadIdentity(applicationId, 'front', draft.nicFrontPhoto!);
    }
    if (!identity.backUploaded) {
      identity = await repository.uploadIdentity(applicationId, 'back', draft.nicBackPhoto!);
    }
    if (!identity.frontUploaded || !identity.backUploaded) {
      throw StateError('Both identity images are required.');
    }
    final submitted = await repository.submitIdentity(applicationId);
    if (submitted.status != 'Submitted' && submitted.status != 'Approved') {
      throw StateError('Provider identity submission was not confirmed.');
    }
    _draft = null;
  }
}
