import 'dart:typed_data';

/// Models supporting RescueLink LK Volunteer Registration (VOL-01..VOL-06).
class VolunteerAccountSummary {
  final String fullName;
  final String phoneNumber;
  final String email;
  final bool isEmailVerified;

  const VolunteerAccountSummary({
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    this.isEmailVerified = false,
  });

  /// Derives up to two uppercase initials from [fullName].
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  /// Returns a privacy-masked email string such as `ku•••@gmail.com`.
  String get maskedEmail {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return 'Not added';
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex == trimmed.length - 1) {
      return trimmed;
    }
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex);
    if (local.contains('•')) {
      return trimmed;
    }
    final visibleCount = local.length >= 2 ? 2 : 1;
    final prefix = local.substring(0, visibleCount);
    return '$prefix•••$domain';
  }

  VolunteerAccountSummary copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    bool? isEmailVerified,
  }) {
    return VolunteerAccountSummary(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    );
  }
}

/// Validated emergency contact entry captured in VOL-01 / VOL-03 for Step 2/3 handoff.
class VolunteerEmergencyContactData {
  final String name;
  final String relationship;
  final String? customRelationship;
  final String phoneNumber;

  const VolunteerEmergencyContactData({
    required this.name,
    required this.relationship,
    this.customRelationship,
    required this.phoneNumber,
  });

  String get effectiveRelationship =>
      relationship == 'Other' && (customRelationship?.trim().isNotEmpty ?? false)
          ? customRelationship!.trim()
          : relationship;
}

/// Validated VOL-01 / VOL-03 Personal Details payload preserved for the next registration step.
class VolunteerPersonalDetailsData {
  final VolunteerAccountSummary account;
  final String district;
  final String dsDivision;
  final String currentAddress;
  final List<VolunteerEmergencyContactData> emergencyContacts;
  final String languageCode;

  const VolunteerPersonalDetailsData({
    required this.account,
    required this.district,
    required this.dsDivision,
    required this.currentAddress,
    required this.emergencyContacts,
    required this.languageCode,
  });

  /// Extracts up to 9 national digits (`7XXXXXXXX`) from raw/pasted Sri Lankan
  /// local (`07XXXXXXXX`), international (`+947XXXXXXXX`, `00947XXXXXXXX`,
  /// `947XXXXXXXX`), or duplicate-prefixed input.
  static String normalizeSriLankanNationalDigits(String raw) {
    var cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '').trim();
    while (true) {
      if (cleaned.startsWith('+94')) {
        cleaned = cleaned.substring(3);
      } else if (cleaned.startsWith('0094')) {
        cleaned = cleaned.substring(4);
      } else {
        break;
      }
    }
    var digits = cleaned.replaceAll(RegExp(r'\D'), '');
    while (digits.startsWith('94') &&
        (digits.length > 9 ||
            digits.startsWith('947') ||
            digits.startsWith('940'))) {
      digits = digits.substring(2);
    }
    while (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 9) {
      digits = digits.substring(0, 9);
    }
    return digits;
  }

  /// Validates the 9-digit national Sri Lankan mobile number (`7XXXXXXXX`).
  static bool isValidSriLankanNationalDigits(String raw) {
    return RegExp(r'^7[0-9]{8}$').hasMatch(raw.trim());
  }

  /// Normalizes Sri Lankan mobile numbers consistently with ARAN auth flows (`+947XXXXXXXX`).
  static String normalizeSriLankanPhone(String raw) {
    final national = normalizeSriLankanNationalDigits(raw);
    if (national.isEmpty) return '';
    return '+94$national';
  }
}

/// Canonical Skills & Availability option keys for VOL-04 (language-independent).
const List<String> kVolunteerSkillKeys = [
  'First aid / Medical',
  'Swimming / Water rescue',
  'Driving',
  'Logistics & packing',
  'Other',
];

const List<String> kVolunteerAvailabilityKeys = [
  'Weekdays',
  'Weekends',
  'Anytime',
  'Nights only',
];

const List<String> kVolunteerTravelDistanceKeys = [
  'Up to 5 km',
  'Up to 25 km',
  'Whole district',
  'Anywhere',
];

/// Data model capturing VOL-04 Skills & Availability selections for Step 3 handoff
/// and preservation when navigating back to Step 1.
class VolunteerSkillsAvailabilityData {
  final Set<String> selectedSkills;
  final String? vehicleAvailable;
  final String? otherSkillDetail;
  final String? availability;
  final String? travelDistance;

  const VolunteerSkillsAvailabilityData({
    required this.selectedSkills,
    this.vehicleAvailable,
    this.otherSkillDetail,
    this.availability,
    this.travelDistance,
  });

  VolunteerSkillsAvailabilityData copyWith({
    Set<String>? selectedSkills,
    String? vehicleAvailable,
    String? otherSkillDetail,
    String? availability,
    String? travelDistance,
  }) {
    return VolunteerSkillsAvailabilityData(
      selectedSkills: selectedSkills ?? this.selectedSkills,
      vehicleAvailable: vehicleAvailable ?? this.vehicleAvailable,
      otherSkillDetail: otherSkillDetail ?? this.otherSkillDetail,
      availability: availability ?? this.availability,
      travelDistance: travelDistance ?? this.travelDistance,
    );
  }
}

/// Supported identity document types in VOL-05.
enum VolunteerIdType {
  nic,
  passport,
  drivingLicence,
}

/// Sides of an identity document captured locally in VOL-05.
enum VolunteerDocumentSide {
  front,
  back,
}

/// Maximum accepted image file size (5 MB) for local document/face uploads.
const int kVolunteerDocumentMaxBytes = 5 * 1024 * 1024;

/// Allowed image file extensions for Volunteer identity verification.
const Set<String> kVolunteerAllowedImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
};

/// Allowed MIME types for Volunteer identity verification images.
const Set<String> kVolunteerAllowedImageMimeTypes = {
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
};

/// Validation outcomes for locally picked document or camera images.
enum VolunteerDocumentValidationError {
  none,
  emptyOrMissing,
  unsupportedFormat,
  fileTooLarge,
}

/// Lightweight in-memory image payload picked or captured on VOL-05.
/// Never logged or persisted to insecure local storage.
class VolunteerPickedImage {
  final Uint8List bytes;
  final String fileName;
  final String mimeType;
  final bool isSimulated;

  const VolunteerPickedImage({
    required this.bytes,
    required this.fileName,
    this.mimeType = 'image/jpeg',
    this.isSimulated = false,
  });

  int get sizeBytes => bytes.length;
}

/// Validates a picked image file for non-empty bytes, supported image format,
/// and 5 MB maximum size.
VolunteerDocumentValidationError validateVolunteerPickedImage(
  VolunteerPickedImage? image,
) {
  if (image == null || image.bytes.isEmpty) {
    return VolunteerDocumentValidationError.emptyOrMissing;
  }
  if (image.sizeBytes > kVolunteerDocumentMaxBytes) {
    return VolunteerDocumentValidationError.fileTooLarge;
  }

  final normalizedName = image.fileName.trim().toLowerCase();
  final dotIndex = normalizedName.lastIndexOf('.');
  final extension = dotIndex >= 0 && dotIndex < normalizedName.length - 1
      ? normalizedName.substring(dotIndex + 1)
      : '';
  final normalizedMime = image.mimeType.trim().toLowerCase();

  final hasValidExtension =
      extension.isNotEmpty && kVolunteerAllowedImageExtensions.contains(extension);
  final hasValidMime =
      normalizedMime.isNotEmpty && kVolunteerAllowedImageMimeTypes.contains(normalizedMime);

  if (!hasValidExtension && !hasValidMime) {
    return VolunteerDocumentValidationError.unsupportedFormat;
  }
  if (extension.isNotEmpty && !kVolunteerAllowedImageExtensions.contains(extension)) {
    return VolunteerDocumentValidationError.unsupportedFormat;
  }
  return VolunteerDocumentValidationError.none;
}

/// Normalizes a Sri Lankan NIC string by trimming whitespace and uppercasing
/// a trailing `v` or `x`. Leading zeros are strictly preserved.
String normalizeSriLankanNic(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final upper = trimmed.toUpperCase();
  return upper;
}

/// Validates Sri Lankan NIC formats:
/// - Old format: 9 digits followed by V or X (case-insensitive)
/// - New format: 12 digits
bool isValidSriLankanNic(String raw) {
  final normalized = normalizeSriLankanNic(raw);
  return RegExp(r'^(\d{9}[VX]|\d{12})$').hasMatch(normalized);
}

/// Validates the document number according to [idType].
/// Applies strict Sri Lankan NIC validation for [VolunteerIdType.nic], and
/// avoids inventing unverified country regexes for Passport or Driving Licence.
bool isValidVolunteerDocumentNumber(VolunteerIdType idType, String raw) {
  switch (idType) {
    case VolunteerIdType.nic:
      return isValidSriLankanNic(raw);
    case VolunteerIdType.passport:
    case VolunteerIdType.drivingLicence:
      return raw.trim().isNotEmpty;
  }
}

/// In-memory data model capturing VOL-05 Identity Verification form state.
/// Cleared/held in memory only across Steps 1-3 Back navigation and submission.
class VolunteerIdentityVerificationData {
  final VolunteerIdType idType;
  final String documentNumber;
  final VolunteerPickedImage? frontDocument;
  final VolunteerPickedImage? backDocument;
  final VolunteerPickedImage? facePhoto;
  final bool isConfirmed;

  const VolunteerIdentityVerificationData({
    this.idType = VolunteerIdType.nic,
    this.documentNumber = '',
    this.frontDocument,
    this.backDocument,
    this.facePhoto,
    this.isConfirmed = false,
  });

  bool get hasFrontDocument => frontDocument != null;
  bool get hasBackDocument => backDocument != null;
  bool get hasFacePhoto => facePhoto != null;

  String get normalizedDocumentNumber => idType == VolunteerIdType.nic
      ? normalizeSriLankanNic(documentNumber)
      : documentNumber.trim();

  bool get isDocumentNumberValid =>
      isValidVolunteerDocumentNumber(idType, documentNumber);

  bool get isComplete =>
      isDocumentNumberValid &&
      hasFrontDocument &&
      hasBackDocument &&
      hasFacePhoto &&
      isConfirmed;

  VolunteerIdentityVerificationData copyWith({
    VolunteerIdType? idType,
    String? documentNumber,
    VolunteerPickedImage? frontDocument,
    bool clearFrontDocument = false,
    VolunteerPickedImage? backDocument,
    bool clearBackDocument = false,
    VolunteerPickedImage? facePhoto,
    bool clearFacePhoto = false,
    bool? isConfirmed,
  }) {
    return VolunteerIdentityVerificationData(
      idType: idType ?? this.idType,
      documentNumber: documentNumber ?? this.documentNumber,
      frontDocument:
          clearFrontDocument ? null : (frontDocument ?? this.frontDocument),
      backDocument:
          clearBackDocument ? null : (backDocument ?? this.backDocument),
      facePhoto: clearFacePhoto ? null : (facePhoto ?? this.facePhoto),
      isConfirmed: isConfirmed ?? this.isConfirmed,
    );
  }
}

/// Lifecycle state of a volunteer application.
enum VolunteerApplicationStatus {
  none,
  pendingAdminReview,
  correctionRequired,
  approved,
  rejected,
  withdrawn,
}

/// Specific verification artifacts an admin may request a volunteer to retake.
enum VolunteerCorrectionItemType {
  frontDocument,
  backDocument,
  facePhoto,
}

/// Sections already verified and accepted during admin review.
enum VolunteerAcceptedItemType {
  personalDetails,
  skillsAndAvailability,
  frontDocument,
  backDocument,
  facePhoto,
}

/// Individual correction request returned by the review team.
class VolunteerCorrectionRequirement {
  final VolunteerCorrectionItemType itemType;
  final String? customTitle;
  final String reason;

  const VolunteerCorrectionRequirement({
    required this.itemType,
    this.customTitle,
    required this.reason,
  });
}

/// Server review feedback attached when [VolunteerApplicationStatus.correctionRequired]
/// is active for an applicant.
class VolunteerApplicationReviewFeedback {
  final String adminMessage;
  final DateTime reviewedAt;
  final List<VolunteerCorrectionRequirement> requirementsToFix;
  final List<VolunteerAcceptedItemType> acceptedItems;

  const VolunteerApplicationReviewFeedback({
    required this.adminMessage,
    required this.reviewedAt,
    required this.requirementsToFix,
    this.acceptedItems = const [VolunteerAcceptedItemType.personalDetails],
  });
}

/// Four-state availability machine on the Volunteer Home Dashboard.
enum VolunteerAvailabilityStatus {
  offline,
  confirmGoOnline,
  online,
  confirmGoOffline,
}

/// Verified alert item displayed on the Volunteer Home Dashboard only when
/// confirmed by the disaster alert service.
class VolunteerAlertSummary {
  final String id;
  final String title;
  final String subtitle;
  final String? severity;
  final bool isVerified;

  const VolunteerAlertSummary({
    required this.id,
    required this.title,
    required this.subtitle,
    this.severity,
    this.isVerified = true,
  });
}

/// Categories of free humanitarian assistance tasks for verified volunteers.
enum VolunteerTaskCategory {
  donationPickup,
  reliefDelivery,
  shelterSupport,
  fieldAssistance,
}

/// Delivery route methods for free volunteer donation & relief tasks.
enum VolunteerDeliveryMethod {
  localDelivery,
  hubTransfer,
}

/// Lifecycle state of an assistance or relief task.
enum VolunteerTaskStatus {
  open,
  assigned,
  cancelled,
  completed,
}

/// Urgency priority of a nearby task.
enum VolunteerTaskPriority {
  normal,
  urgent,
}

/// Task summary shown in Nearby Tasks, Task Details (Screen 17), or Active Task.
/// Exact requester addresses and contact numbers are excluded or locked until
/// authorized task acceptance succeeds.
class VolunteerTaskItem {
  final String id;
  final String? referenceCode;
  final String title;
  final String generalArea;
  final VolunteerTaskCategory category;
  final String? distanceLabel;
  final String? timeAgoLabel;
  final DateTime? createdAt;
  final String? quantityAndWeightLabel;
  final VolunteerTaskPriority priority;
  final VolunteerDeliveryMethod deliveryMethod;
  final VolunteerTaskStatus status;
  final List<String> requiredSkills;
  final String? requiredVehicleLabel;
  final Duration? completionWindow;
  final String? completionDeadlineLabel;
  final String? summaryNote;
  final String? protectedPickupAddress;
  final String? protectedDropoffAddress;
  final String? protectedContactPhone;
  final bool isAssigned;
  final bool isCompletedToday;
  final bool isFreeService;

  const VolunteerTaskItem({
    required this.id,
    this.referenceCode,
    required this.title,
    required this.generalArea,
    required this.category,
    this.distanceLabel,
    this.timeAgoLabel,
    this.createdAt,
    this.quantityAndWeightLabel,
    this.priority = VolunteerTaskPriority.normal,
    this.deliveryMethod = VolunteerDeliveryMethod.localDelivery,
    this.status = VolunteerTaskStatus.open,
    this.requiredSkills = const [],
    this.requiredVehicleLabel,
    this.completionWindow,
    this.completionDeadlineLabel,
    this.summaryNote,
    this.protectedPickupAddress,
    this.protectedDropoffAddress,
    this.protectedContactPhone,
    this.isAssigned = false,
    this.isCompletedToday = false,
    this.isFreeService = true,
  });

  bool get isOpenForAcceptance =>
      status == VolunteerTaskStatus.open && !isAssigned;

  bool get requiresVehicle =>
      requiredVehicleLabel != null && requiredVehicleLabel!.trim().isNotEmpty;

  /// Evaluates skill compatibility against [volunteer]'s approved skills.
  bool matchesVolunteerSkills(VolunteerApplicationRecord volunteer) {
    if (requiredSkills.isEmpty) {
      return volunteer.selectedSkills.isNotEmpty;
    }
    return requiredSkills.every(volunteer.selectedSkills.contains);
  }

  /// Evaluates vehicle eligibility when the task specifies a vehicle need.
  bool meetsVehicleRequirement(VolunteerApplicationRecord volunteer) {
    if (!requiresVehicle) return true;
    return volunteer.selectedSkills.contains('driving');
  }

  /// Returns true only when both required skills and vehicle needs are satisfied.
  bool meetsAllRequirements(VolunteerApplicationRecord volunteer) =>
      matchesVolunteerSkills(volunteer) && meetsVehicleRequirement(volunteer);

  VolunteerTaskItem copyWith({
    VolunteerTaskStatus? status,
    bool? isAssigned,
    bool? isCompletedToday,
  }) {
    final nextAssigned = isAssigned ?? this.isAssigned;
    final nextStatus = status ??
        (nextAssigned && this.status == VolunteerTaskStatus.open
            ? VolunteerTaskStatus.assigned
            : this.status);
    return VolunteerTaskItem(
      id: id,
      referenceCode: referenceCode,
      title: title,
      generalArea: generalArea,
      category: category,
      distanceLabel: distanceLabel,
      timeAgoLabel: timeAgoLabel,
      createdAt: createdAt,
      quantityAndWeightLabel: quantityAndWeightLabel,
      priority: priority,
      deliveryMethod: deliveryMethod,
      status: nextStatus,
      requiredSkills: requiredSkills,
      requiredVehicleLabel: requiredVehicleLabel,
      completionWindow: completionWindow,
      completionDeadlineLabel: completionDeadlineLabel,
      summaryNote: summaryNote,
      protectedPickupAddress: protectedPickupAddress,
      protectedDropoffAddress: protectedDropoffAddress,
      protectedContactPhone: protectedContactPhone,
      isAssigned: nextAssigned,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      isFreeService: isFreeService,
    );
  }
}

/// Dashboard state container with clean non-hardcoded production defaults.
class VolunteerDashboardState {
  final VolunteerAvailabilityStatus availability;
  final bool hasInternetConnection;
  final bool isCoordinatorServiceConnected;
  final bool hasLocationPermission;
  final bool isLiveLocationSharingActive;
  final DateTime? onlineSessionStartedAt;
  final int completedToday;
  final VolunteerTaskItem? activeTask;
  final VolunteerAlertSummary? verifiedAlert;
  final List<VolunteerTaskItem> nearbyTasks;
  final int unreadNotificationCount;

  const VolunteerDashboardState({
    this.availability = VolunteerAvailabilityStatus.offline,
    this.hasInternetConnection = true,
    this.isCoordinatorServiceConnected = false,
    this.hasLocationPermission = false,
    this.isLiveLocationSharingActive = false,
    this.onlineSessionStartedAt,
    this.completedToday = 0,
    this.activeTask,
    this.verifiedAlert,
    this.nearbyTasks = const [],
    this.unreadNotificationCount = 0,
  });

  bool get isAvailableForTasks =>
      availability == VolunteerAvailabilityStatus.online ||
      availability == VolunteerAvailabilityStatus.confirmGoOffline;

  /// Only true when availability is online/active, network is up, and
  /// coordinator visibility service connection has been confirmed.
  bool get isVisibleToCoordinators =>
      isAvailableForTasks &&
      hasInternetConnection &&
      isCoordinatorServiceConnected;

  /// Only true when volunteer is online, location permission is granted,
  /// and live location sharing is actually active.
  bool get isSharingLiveLocation =>
      isAvailableForTasks &&
      hasLocationPermission &&
      isLiveLocationSharingActive;

  VolunteerDashboardState copyWith({
    VolunteerAvailabilityStatus? availability,
    bool? hasInternetConnection,
    bool? isCoordinatorServiceConnected,
    bool? hasLocationPermission,
    bool? isLiveLocationSharingActive,
    DateTime? onlineSessionStartedAt,
    bool clearOnlineSessionStartedAt = false,
    int? completedToday,
    VolunteerTaskItem? activeTask,
    bool clearActiveTask = false,
    VolunteerAlertSummary? verifiedAlert,
    bool clearVerifiedAlert = false,
    List<VolunteerTaskItem>? nearbyTasks,
    int? unreadNotificationCount,
  }) {
    return VolunteerDashboardState(
      availability: availability ?? this.availability,
      hasInternetConnection:
          hasInternetConnection ?? this.hasInternetConnection,
      isCoordinatorServiceConnected:
          isCoordinatorServiceConnected ?? this.isCoordinatorServiceConnected,
      hasLocationPermission:
          hasLocationPermission ?? this.hasLocationPermission,
      isLiveLocationSharingActive:
          isLiveLocationSharingActive ?? this.isLiveLocationSharingActive,
      onlineSessionStartedAt: clearOnlineSessionStartedAt
          ? null
          : (onlineSessionStartedAt ?? this.onlineSessionStartedAt),
      completedToday: completedToday ?? this.completedToday,
      activeTask: clearActiveTask ? null : (activeTask ?? this.activeTask),
      verifiedAlert:
          clearVerifiedAlert ? null : (verifiedAlert ?? this.verifiedAlert),
      nearbyTasks: nearbyTasks ?? this.nearbyTasks,
      unreadNotificationCount:
          unreadNotificationCount ?? this.unreadNotificationCount,
    );
  }
}

/// Masks a phone number while keeping only a safe prefix and the last 4 digits
/// (e.g. `+94 77 123 4521` -> `+94 77 ••• 4521`).
String maskVolunteerPhone(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '••••••••';

  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.length >= 11 && digits.startsWith('94')) {
    final local = digits.substring(2);
    if (local.length >= 6) {
      return '+94 ${local.substring(0, 2)} ••• ${local.substring(local.length - 4)}';
    }
  } else if (digits.length == 10 && digits.startsWith('0')) {
    final local = digits.substring(1);
    return '+94 ${local.substring(0, 2)} ••• ${local.substring(local.length - 4)}';
  }

  if (digits.length <= 4) {
    return '••••';
  }
  return '${'•' * (digits.length - 4)}${digits.substring(digits.length - 4)}';
}

/// Masks an identity document number so the complete NIC/Passport/Licence
/// number is never stored or displayed in summary records (e.g. `••••••••1234`).
String maskVolunteerDocumentNumber(String raw) {
  final cleaned = raw.trim().replaceAll(' ', '');
  if (cleaned.isEmpty) return '••••••••';
  if (cleaned.length <= 4) {
    return '••••';
  }
  final visibleSuffix = cleaned.substring(cleaned.length - 4);
  return '${'•' * (cleaned.length - 4)}$visibleSuffix';
}

/// Non-sensitive summary record shown on VOL-06 Application Submitted and
/// VOL-07 Application Approved. Deliberately excludes plaintext NIC/document
/// numbers, uploaded images, face photo, and emergency contact phone numbers.
class VolunteerApplicationRecord {
  final String applicationId;
  final String applicantName;
  final String? maskedPhoneNumber;
  final String district;
  final String dsDivision;
  final List<String> selectedSkills;
  final String? availability;
  final String? travelDistance;
  final VolunteerIdType idType;
  final String? maskedDocumentNumber;
  final DateTime submittedAt;
  final VolunteerApplicationStatus status;
  final String? volunteerId;
  final DateTime? approvedAt;
  final bool hasApprovedVolunteerRole;
  final bool isSimulatedPreview;
  final VolunteerApplicationReviewFeedback? reviewFeedback;

  const VolunteerApplicationRecord({
    required this.applicationId,
    required this.applicantName,
    this.maskedPhoneNumber,
    required this.district,
    required this.dsDivision,
    required this.selectedSkills,
    this.availability,
    this.travelDistance,
    required this.idType,
    this.maskedDocumentNumber,
    required this.submittedAt,
    this.status = VolunteerApplicationStatus.pendingAdminReview,
    this.volunteerId,
    this.approvedAt,
    this.hasApprovedVolunteerRole = false,
    this.isSimulatedPreview = false,
    this.reviewFeedback,
  });

  /// True strictly when the application has reached `approved` status with valid
  /// approval metadata (`approvedAt` and non-empty `volunteerId`).
  bool get isApproved =>
      status == VolunteerApplicationStatus.approved &&
      approvedAt != null &&
      (volunteerId?.trim().isNotEmpty ?? false);

  /// True when the application requires applicant corrections with valid review
  /// instructions returned by the review team.
  bool get requiresCorrection =>
      status == VolunteerApplicationStatus.correctionRequired &&
      reviewFeedback != null &&
      reviewFeedback!.requirementsToFix.isNotEmpty;

  /// Only explicitly approved applications may open VOL-07.
  bool get canOpenApprovedScreen => isApproved;

  /// Volunteer Dashboard access requires both approved status and an
  /// authorized Volunteer role claim (backend-verified in production).
  bool get canAccessVolunteerDashboard => isApproved && hasApprovedVolunteerRole;

  /// Extracts the applicant's first name safely for the dashboard greeting.
  String get firstName {
    final trimmed = applicantName.trim();
    if (trimmed.isEmpty) return 'Volunteer';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  VolunteerApplicationRecord copyWith({
    VolunteerApplicationStatus? status,
    String? volunteerId,
    DateTime? approvedAt,
    bool? hasApprovedVolunteerRole,
    String? maskedPhoneNumber,
    String? maskedDocumentNumber,
    VolunteerApplicationReviewFeedback? reviewFeedback,
    bool clearReviewFeedback = false,
  }) {
    return VolunteerApplicationRecord(
      applicationId: applicationId,
      applicantName: applicantName,
      maskedPhoneNumber: maskedPhoneNumber ?? this.maskedPhoneNumber,
      district: district,
      dsDivision: dsDivision,
      selectedSkills: selectedSkills,
      availability: availability,
      travelDistance: travelDistance,
      idType: idType,
      maskedDocumentNumber: maskedDocumentNumber ?? this.maskedDocumentNumber,
      submittedAt: submittedAt,
      status: status ?? this.status,
      volunteerId: volunteerId ?? this.volunteerId,
      approvedAt: approvedAt ?? this.approvedAt,
      hasApprovedVolunteerRole:
          hasApprovedVolunteerRole ?? this.hasApprovedVolunteerRole,
      isSimulatedPreview: isSimulatedPreview,
      reviewFeedback:
          clearReviewFeedback ? null : (reviewFeedback ?? this.reviewFeedback),
    );
  }
}

/// Supported emergency categories on VOL-13 Emergency SOS screen.
enum VolunteerSosType {
  medical,
  accident,
  trapped,
  other,
}

/// Optional situational details supported alongside [RescueRequestModel].
enum VolunteerSosDetailFlag {
  twoOrMorePeople,
  someoneInjured,
}

/// Location snapshot displayed on VOL-13 Emergency SOS.
/// Coordinates and GPS accuracy are null unless returned by real GPS/location services.
class VolunteerSosLocationSnapshot {
  final String area;
  final String district;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final DateTime? updatedAt;
  final bool isManual;
  final bool isGpsUnavailable;
  final bool isPermissionDenied;

  const VolunteerSosLocationSnapshot({
    this.area = '',
    this.district = '',
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.updatedAt,
    this.isManual = false,
    this.isGpsUnavailable = false,
    this.isPermissionDenied = false,
  });

  bool get hasValidLocation =>
      area.trim().isNotEmpty || district.trim().isNotEmpty;

  String get displayTitle => [
        if (area.trim().isNotEmpty) area.trim(),
        if (district.trim().isNotEmpty) district.trim(),
      ].join(', ');

  VolunteerSosLocationSnapshot copyWith({
    String? area,
    String? district,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    DateTime? updatedAt,
    bool clearGps = false,
    bool? isManual,
    bool? isGpsUnavailable,
    bool? isPermissionDenied,
  }) {
    return VolunteerSosLocationSnapshot(
      area: area ?? this.area,
      district: district ?? this.district,
      latitude: clearGps ? null : (latitude ?? this.latitude),
      longitude: clearGps ? null : (longitude ?? this.longitude),
      accuracyMeters: clearGps ? null : (accuracyMeters ?? this.accuracyMeters),
      updatedAt: updatedAt ?? this.updatedAt,
      isManual: isManual ?? this.isManual,
      isGpsUnavailable: isGpsUnavailable ?? this.isGpsUnavailable,
      isPermissionDenied: isPermissionDenied ?? this.isPermissionDenied,
    );
  }
}

/// Verified national hotline resolution for Volunteer SOS screens based on
/// the repository's verified disaster emergency contacts.
String resolveVerifiedSosHotline(VolunteerSosType emergencyType) {
  // Sri Lanka Disaster Management Centre (DMC) 24/7 hotline (`117`) verified in
  // DisasterContact.defaultContacts.
  switch (emergencyType) {
    case VolunteerSosType.medical:
    case VolunteerSosType.accident:
    case VolunteerSosType.trapped:
    case VolunteerSosType.other:
      return '117';
  }
}

/// Converts stored wire category string (`Medical`, `Accident`, etc.) back
/// to [VolunteerSosType].
VolunteerSosType volunteerSosTypeFromWire(String wireValue) {
  switch (wireValue.trim().toLowerCase()) {
    case 'medical':
      return VolunteerSosType.medical;
    case 'accident':
      return VolunteerSosType.accident;
    case 'trapped':
      return VolunteerSosType.trapped;
    default:
      return VolunteerSosType.other;
  }
}
