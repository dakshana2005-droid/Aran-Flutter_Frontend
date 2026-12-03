import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';

/// Backend role application DTO from `/api/role-applications`.
class RoleApplicationDto {
  final String applicationId;
  final String roleCode;
  final String scope;
  final String reason;
  final String status;
  final String? reviewNotes;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? specialization;
  final int? experienceYears;
  final String? serviceArea;
  final String? professionalDescription;

  const RoleApplicationDto({
    required this.applicationId,
    required this.roleCode,
    required this.scope,
    required this.reason,
    required this.status,
    this.reviewNotes,
    this.reviewedAt,
    required this.createdAt,
    required this.updatedAt,
    this.specialization,
    this.experienceYears,
    this.serviceArea,
    this.professionalDescription,
  });

  factory RoleApplicationDto.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    final rawReviewed = map['reviewedAt'] as String?;
    final rawCreated = map['createdAt'] as String?;
    final rawUpdated = map['updatedAt'] as String?;
    return RoleApplicationDto(
      applicationId: map['applicationId']?.toString() ?? '',
      roleCode: map['roleCode']?.toString() ?? '',
      scope: map['scope']?.toString() ?? '',
      reason: map['reason']?.toString() ?? '',
      status: map['status']?.toString() ?? '',
      reviewNotes: map['reviewNotes'] as String?,
      reviewedAt: rawReviewed != null ? DateTime.tryParse(rawReviewed) : null,
      createdAt: rawCreated != null
          ? (DateTime.tryParse(rawCreated) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: rawUpdated != null
          ? (DateTime.tryParse(rawUpdated) ?? DateTime.now())
          : DateTime.now(),
      specialization: map['specialization'] as String?,
      experienceYears: (map['experienceYears'] as num?)?.toInt(),
      serviceArea: map['serviceArea'] as String?,
      professionalDescription: map['professionalDescription'] as String?,
    );
  }
}

/// Provider onboarding status returned by `GET /api/role-applications/provider-status`.
class ProviderOnboardingStatusDto {
  final String? applicationId;
  final String? applicationStatus;
  final String identityVerificationStatus;
  final bool providerAccessEnabled;
  final bool nicSubmissionAvailable;

  const ProviderOnboardingStatusDto({
    this.applicationId,
    this.applicationStatus,
    required this.identityVerificationStatus,
    required this.providerAccessEnabled,
    required this.nicSubmissionAvailable,
  });

  factory ProviderOnboardingStatusDto.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    return ProviderOnboardingStatusDto(
      applicationId: map['applicationId']?.toString(),
      applicationStatus: map['applicationStatus'] as String?,
      identityVerificationStatus:
          map['identityVerificationStatus']?.toString() ?? 'not_required',
      providerAccessEnabled: map['providerAccessEnabled'] == true,
      nicSubmissionAvailable: map['nicSubmissionAvailable'] == true,
    );
  }
}

/// Repository connecting ARAN role & NearFix provider applications to `/api/role-applications`.
class RoleApplicationApiRepository {
  static const String basePath = '/role-applications';
  static const String myApplicationsPath = '/role-applications/me';
  static const String providerStatusPath = '/role-applications/provider-status';

  final ApiClient _apiClient;

  const RoleApplicationApiRepository({required this._apiClient});

  Future<RoleApplicationDto> submitApplication({
    required String roleCode,
    required String reason,
    String? specialization,
    int? experienceYears,
    String? serviceArea,
    String? professionalDescription,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<RoleApplicationDto>(
      basePath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'roleCode': roleCode,
        'reason': reason,
        'specialization': ?specialization,
        'experienceYears': ?experienceYears,
        'serviceArea': ?serviceArea,
        'professionalDescription': ?professionalDescription,
      },
      decoder: RoleApplicationDto.fromJson,
    );
    final data = response.data;
    if (data == null) throw const MalformedResponseException();
    return data;
  }

  Future<List<RoleApplicationDto>> getMyApplications({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<RoleApplicationDto>>(
      myApplicationsPath,
      queryParameters: {'Page': page, 'PageSize': pageSize},
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) {
        final map = json is Map<String, dynamic>
            ? json
            : Map<String, dynamic>.from(json as Map);
        final items = map['items'] as List? ?? const [];
        return items.map(RoleApplicationDto.fromJson).toList();
      },
    );
    return response.data ?? const <RoleApplicationDto>[];
  }

  Future<ProviderOnboardingStatusDto> getProviderStatus({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<ProviderOnboardingStatusDto>(
      providerStatusPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: ProviderOnboardingStatusDto.fromJson,
    );
    final data = response.data;
    if (data == null) throw const MalformedResponseException();
    return data;
  }

  Future<void> withdrawApplication(
    String applicationId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$basePath/$applicationId/withdraw',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }
}
