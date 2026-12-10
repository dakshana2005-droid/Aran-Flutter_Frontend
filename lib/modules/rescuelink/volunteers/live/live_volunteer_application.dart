import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../aran/role_management/repositories/role_application_api_repository.dart';
import '../models/volunteer_registration_models.dart';

/// Sends the volunteer registration form to the backend as a `volunteer` role
/// application. An admin approves it in the admin portal; only then does the
/// user get the volunteer role.
class VolunteerApplicationApi {
  VolunteerApplicationApi(this._roles, this._api);

  final RoleApplicationApiRepository _roles;
  final ApiClient _api;

  static const String roleCode = 'volunteer';

  /// The user's most recent volunteer application, or null if none.
  Future<RoleApplicationDto?> latest() async {
    final all = await _roles.getMyApplications(pageSize: 50);
    final mine = all.where((a) => a.roleCode == roleCode).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return mine.isEmpty ? null : mine.first;
  }

  Future<VolunteerApplicationRecord> submit(
    VolunteerPersonalDetailsData personal,
    VolunteerSkillsAvailabilityData skills,
    VolunteerIdentityVerificationData identity,
  ) async {
    photoUploadFailed = false;
    final dto = await _roles.submitApplication(
      roleCode: roleCode,
      reason: reasonOf(personal, skills, identity),
    );
    await _uploadPhotos(dto.applicationId, identity);
    return recordOf(dto, applicantName: personal.account.fullName);
  }

  /// Sends the ID document and face photos for the admin to check. The
  /// application itself is already saved, so a failed photo does not lose it.
  Future<void> _uploadPhotos(
    String applicationId,
    VolunteerIdentityVerificationData identity,
  ) async {
    final front = identity.frontDocument;
    final back = identity.backDocument;
    final face = identity.facePhoto;
    try {
      if (front != null && !front.isSimulated) {
        await _roles.uploadIdentity(applicationId, 'front', front.bytes);
      }
      if (back != null && !back.isSimulated) {
        await _roles.uploadIdentity(applicationId, 'back', back.bytes);
      }
      if (face != null && !face.isSimulated) {
        await _roles.uploadIdentity(applicationId, 'face', face.bytes);
      }
      // The admin can open the photos once front and back are submitted.
      if (front != null &&
          back != null &&
          !front.isSimulated &&
          !back.isSimulated) {
        await _roles.submitIdentity(applicationId);
      }
    } catch (_) {
      photoUploadFailed = true;
    }
  }

  /// True when the last [submit] saved the application but a photo upload
  /// failed (the admin can still review the written details).
  bool photoUploadFailed = false;

  /// The signed-in user's own sign-in email, or '' if it cannot be read.
  Future<String> signInEmail() async {
    try {
      final r = await _api.get<String>(
        '/profiles/me/contact',
        requiresAuth: true,
        decoder: (json) => json is Map ? '${json['email'] ?? ''}' : '',
      );
      return r.data ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<bool> withdraw(String applicationId) async {
    await _api.patch<void>(
      '${RoleApplicationApiRepository.basePath}/$applicationId/withdraw',
      requiresAuth: true,
    );
    return true;
  }

  /// The form details as readable text for the admin reviewer (max 1000 chars).
  static String reasonOf(
    VolunteerPersonalDetailsData personal,
    VolunteerSkillsAvailabilityData skills,
    VolunteerIdentityVerificationData identity,
  ) {
    final lines = <String>[
      'Volunteer registration',
      'Name: ${personal.account.fullName}',
      if (personal.account.phoneNumber.trim().isNotEmpty)
        'Phone: ${personal.account.phoneNumber.trim()}',
      'District: ${personal.district}',
      'DS Division: ${personal.dsDivision}',
      if (personal.currentAddress.trim().isNotEmpty)
        'Address: ${personal.currentAddress.trim()}',
      if (skills.selectedSkills.isNotEmpty)
        'Skills: ${skills.selectedSkills.join(', ')}',
      if ((skills.otherSkillDetail ?? '').trim().isNotEmpty)
        'Other skill: ${skills.otherSkillDetail!.trim()}',
      if ((skills.vehicleAvailable ?? '').trim().isNotEmpty)
        'Vehicle: ${skills.vehicleAvailable}',
      if ((skills.availability ?? '').trim().isNotEmpty)
        'Availability: ${skills.availability}',
      if ((skills.travelDistance ?? '').trim().isNotEmpty)
        'Travel distance: ${skills.travelDistance}',
      'ID: ${identity.idType.name.toUpperCase()} ${identity.normalizedDocumentNumber}',
      for (final c in personal.emergencyContacts)
        'Emergency contact: ${c.name} (${c.customRelationship ?? c.relationship}) ${c.phoneNumber}',
    ];
    final text = lines.join('\n');
    return text.length <= 1000 ? text : text.substring(0, 1000);
  }

  static String _field(String reason, String label) {
    for (final line in reason.split('\n')) {
      if (line.startsWith('$label: ')) {
        return line.substring(label.length + 2).trim();
      }
    }
    return '';
  }

  static VolunteerApplicationStatus statusOf(String status) =>
      switch (status) {
        'Approved' => VolunteerApplicationStatus.approved,
        'Rejected' => VolunteerApplicationStatus.rejected,
        'Withdrawn' => VolunteerApplicationStatus.withdrawn,
        _ => VolunteerApplicationStatus.pendingAdminReview,
      };

  static VolunteerApplicationRecord recordOf(
    RoleApplicationDto dto, {
    String? applicantName,
  }) {
    final reason = dto.reason;
    final skills = _field(reason, 'Skills');
    final phone = _field(reason, 'Phone');
    final name = (applicantName ?? '').trim().isNotEmpty
        ? applicantName!.trim()
        : _field(reason, 'Name');
    return VolunteerApplicationRecord(
      applicationId: dto.applicationId,
      applicantName: name.isEmpty ? 'Volunteer' : name,
      maskedPhoneNumber: phone.isEmpty ? null : maskVolunteerPhone(phone),
      district: _field(reason, 'District'),
      dsDivision: _field(reason, 'DS Division'),
      selectedSkills: skills.isEmpty ? const [] : skills.split(', '),
      availability: _field(reason, 'Availability').isEmpty
          ? null
          : _field(reason, 'Availability'),
      travelDistance: _field(reason, 'Travel distance').isEmpty
          ? null
          : _field(reason, 'Travel distance'),
      idType: VolunteerIdType.nic,
      submittedAt: dto.createdAt.toLocal(),
      status: statusOf(dto.status),
    );
  }
}

final volunteerApplicationApiProvider = Provider<VolunteerApplicationApi>((
  ref,
) {
  return VolunteerApplicationApi(
    ref.watch(roleApplicationApiRepositoryProvider),
    ref.watch(apiClientProvider),
  );
});
