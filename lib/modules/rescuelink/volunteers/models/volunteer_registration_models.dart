import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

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
      relationship == 'Other' &&
          (customRelationship?.trim().isNotEmpty ?? false)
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
enum VolunteerIdType { nic, passport, drivingLicence }

/// Sides of an identity document captured locally in VOL-05.
enum VolunteerDocumentSide { front, back }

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
      extension.isNotEmpty &&
      kVolunteerAllowedImageExtensions.contains(extension);
  final hasValidMime =
      normalizedMime.isNotEmpty &&
      kVolunteerAllowedImageMimeTypes.contains(normalizedMime);

  if (!hasValidExtension && !hasValidMime) {
    return VolunteerDocumentValidationError.unsupportedFormat;
  }
  if (extension.isNotEmpty &&
      !kVolunteerAllowedImageExtensions.contains(extension)) {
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

/// Normalizes a Passport number by trimming outer whitespace and converting
/// ASCII lowercase letters to uppercase without removing internal characters.
String normalizeVolunteerPassport(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  return trimmed.toUpperCase();
}

/// Validates app-configured Passport formats (based on supplied UI specs, not
/// represented as officially verified government document standards):
/// - Ordinary Passport: `P` followed by exactly 7 digits (e.g. `P1234567`)
/// - Official Passport: `OL` followed by digits (e.g. `OL1234567`)
/// - Diplomatic Passport: `D` followed by digits (e.g. `D1234567`)
bool isValidVolunteerPassport(String raw) {
  final normalized = normalizeVolunteerPassport(raw);
  return RegExp(r'^(P\d{7}|OL\d+|D\d+)$').hasMatch(normalized);
}

/// Normalizes a Driving Licence number by trimming outer whitespace and
/// converting ASCII lowercase letters to uppercase without removing internal
/// characters.
String normalizeVolunteerDrivingLicence(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  return trimmed.toUpperCase();
}

/// Validates app-configured Driving Licence formats (based on supplied UI specs,
/// not represented as officially verified government document standards):
/// - Old driving licence: exactly 7 digits (e.g. `1234567`)
/// - New smart card driving licence: 1 English letter followed by 7 digits
///   (e.g. `B1234567`)
bool isValidVolunteerDrivingLicence(String raw) {
  final normalized = normalizeVolunteerDrivingLicence(raw);
  return RegExp(r'^(\d{7}|[A-Z]\d{7})$').hasMatch(normalized);
}

/// Normalizes [raw] according to [idType] without silently stripping invalid
/// internal characters.
String normalizeVolunteerDocumentNumber(VolunteerIdType idType, String raw) {
  switch (idType) {
    case VolunteerIdType.nic:
      return normalizeSriLankanNic(raw);
    case VolunteerIdType.passport:
      return normalizeVolunteerPassport(raw);
    case VolunteerIdType.drivingLicence:
      return normalizeVolunteerDrivingLicence(raw);
  }
}

/// Validates the document number according to [idType].
bool isValidVolunteerDocumentNumber(VolunteerIdType idType, String raw) {
  switch (idType) {
    case VolunteerIdType.nic:
      return isValidSriLankanNic(raw);
    case VolunteerIdType.passport:
      return isValidVolunteerPassport(raw);
    case VolunteerIdType.drivingLicence:
      return isValidVolunteerDrivingLicence(raw);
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

  String get normalizedDocumentNumber =>
      normalizeVolunteerDocumentNumber(idType, documentNumber);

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
      frontDocument: clearFrontDocument
          ? null
          : (frontDocument ?? this.frontDocument),
      backDocument: clearBackDocument
          ? null
          : (backDocument ?? this.backDocument),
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
enum VolunteerCorrectionItemType { frontDocument, backDocument, facePhoto }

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
enum VolunteerDeliveryMethod { localDelivery, hubTransfer }

/// Lifecycle state of an assistance or relief task.
enum VolunteerTaskStatus { open, assigned, cancelled, completed }

/// Urgency priority of a nearby task.
enum VolunteerTaskPriority { normal, urgent }

/// Collection progress stages for authorized volunteer donor pickup workflows.
enum VolunteerPickupStage {
  accepted,
  arrived,
  verified,
  collected,
}

/// Delivery progress stages for Screen 24 local delivery workflow.
enum VolunteerDeliveryStage {
  collected,
  onTheWay,
  arrived,
  delivered,
}

/// Maximum distance (in metres) from an authorized pickup point that unlocks
/// arrival confirmation.
const double kVolunteerPickupArrivalRadiusMeters = 100.0;

/// Maximum GPS age accepted for confirming arrival within 100 metres.
const Duration kVolunteerPickupMaxGpsAge = Duration(minutes: 2);

/// Maximum reported GPS horizontal uncertainty (in metres) trusted for the
/// 100-metre geofence check.
const double kVolunteerPickupMaxGpsAccuracyMeters = 100.0;

/// GPS sample evaluated against a pickup point for Screen 18/19 arrival gating.
class VolunteerPickupLocationSample {
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final DateTime? recordedAt;
  final bool isPermissionDenied;
  final bool isUnavailable;
  final bool isSimulated;

  const VolunteerPickupLocationSample({
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.recordedAt,
    this.isPermissionDenied = false,
    this.isUnavailable = false,
    this.isSimulated = false,
  });

  bool get hasCoordinates =>
      !isPermissionDenied &&
      !isUnavailable &&
      latitude != null &&
      longitude != null;
}

/// Time-limited Volunteer ID QR token bound to an assigned task and volunteer.
class VolunteerPickupQrToken {
  final String qrPayload;
  final String taskId;
  final String volunteerId;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final bool isRedeemed;
  final bool isSimulated;

  const VolunteerPickupQrToken({
    required this.qrPayload,
    required this.taskId,
    required this.volunteerId,
    required this.issuedAt,
    required this.expiresAt,
    this.isRedeemed = false,
    this.isSimulated = false,
  });

  bool isValidFor({
    required String activeTaskId,
    required String activeVolunteerId,
    required DateTime now,
  }) {
    if (qrPayload.trim().isEmpty || isRedeemed) return false;
    if (taskId != activeTaskId || volunteerId != activeVolunteerId) {
      return false;
    }
    return now.isBefore(expiresAt);
  }
}

/// Computes great-circle distance in metres between two WGS-84 coordinates.
double calculateDistanceMeters(
  double startLatitude,
  double startLongitude,
  double endLatitude,
  double endLongitude,
) {
  const double earthRadiusMeters = 6371000.0;
  final dLat = _degToRad(endLatitude - startLatitude);
  final dLon = _degToRad(endLongitude - startLongitude);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degToRad(startLatitude)) *
          math.cos(_degToRad(endLatitude)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusMeters * c;
}

double _degToRad(double degrees) => degrees * (math.pi / 180.0);

bool _isSampleWithinTargetRange({
  required double? targetLat,
  required double? targetLon,
  required VolunteerPickupLocationSample? sample,
  required DateTime now,
  required double radiusMeters,
  required Duration maxAge,
  required double maxAccuracyMeters,
}) {
  if (targetLat == null || targetLon == null) return false;
  if (sample == null || !sample.hasCoordinates) return false;

  final recordedAt = sample.recordedAt;
  if (recordedAt == null) return false;
  final age = now.difference(recordedAt);
  if (age < const Duration(seconds: -5) || age > maxAge) {
    return false;
  }

  final accuracy = sample.accuracyMeters;
  if (accuracy == null || accuracy < 0 || accuracy > maxAccuracyMeters) {
    return false;
  }

  final distance = calculateDistanceMeters(
    sample.latitude!,
    sample.longitude!,
    targetLat,
    targetLon,
  );
  return distance <= radiusMeters;
}

/// Returns `true` only when [sample] provides sufficiently recent and reliable
/// location coordinates within [radiusMeters] of [task]'s authorized pickup
/// coordinates. Never fabricates arrival when GPS is missing/denied/stale.
bool isWithinPickupArrivalRange({
  required VolunteerTaskItem task,
  required VolunteerPickupLocationSample? sample,
  required DateTime now,
  double radiusMeters = kVolunteerPickupArrivalRadiusMeters,
  Duration maxAge = kVolunteerPickupMaxGpsAge,
  double maxAccuracyMeters = kVolunteerPickupMaxGpsAccuracyMeters,
}) {
  return _isSampleWithinTargetRange(
    targetLat: task.pickupLatitude,
    targetLon: task.pickupLongitude,
    sample: sample,
    now: now,
    radiusMeters: radiusMeters,
    maxAge: maxAge,
    maxAccuracyMeters: maxAccuracyMeters,
  );
}

/// Returns `true` only when [sample] provides sufficiently recent and reliable
/// location coordinates within [radiusMeters] of [task]'s authorized delivery
/// destination coordinates.
bool isWithinDeliveryArrivalRange({
  required VolunteerTaskItem task,
  required VolunteerPickupLocationSample? sample,
  required DateTime now,
  double radiusMeters = kVolunteerPickupArrivalRadiusMeters,
  Duration maxAge = kVolunteerPickupMaxGpsAge,
  double maxAccuracyMeters = kVolunteerPickupMaxGpsAccuracyMeters,
}) {
  return _isSampleWithinTargetRange(
    targetLat: task.deliveryDestinationLatitude,
    targetLon: task.deliveryDestinationLongitude,
    sample: sample,
    now: now,
    radiusMeters: radiusMeters,
    maxAge: maxAge,
    maxAccuracyMeters: maxAccuracyMeters,
  );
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
  final String? protectedDonorName;
  final String? protectedPickupAddress;
  final String? protectedDropoffAddress;
  final String? protectedContactPhone;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final String? pickupWindowLabel;
  final VolunteerPickupStage pickupStage;
  final DateTime? arrivedAt;
  final DateTime? verifiedAt;
  final DateTime? collectedAt;
  final List<VolunteerDonationItem> donationItems;
  final String? deliveryDestinationName;
  final String? deliveryDestinationAddress;
  final double? deliveryDestinationLatitude;
  final double? deliveryDestinationLongitude;
  final String? protectedRecipientName;
  final String? protectedRecipientPhone;
  final String? protectedHubCoordinatorName;
  final String? protectedHubCoordinatorPhone;
  final String? deliveryDistanceLabel;
  final String? deliveryEtaLabel;
  final bool isDeliveryRoutingSimulated;
  final VolunteerPickupCollectionConfirmation? collectionConfirmation;
  final VolunteerDeliveryStage deliveryStage;
  final DateTime? deliveryArrivedAt;
  final DateTime? deliveredAt;
  final VolunteerDeliveryConfirmation? deliveryConfirmation;
  final VolunteerHubHandoverConfirmation? hubHandoverConfirmation;
  final bool isAssigned;
  final bool isCompletedToday;
  final bool isFreeService;
  final bool isSimulatedPreviewData;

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
    this.protectedDonorName,
    this.protectedPickupAddress,
    this.protectedDropoffAddress,
    this.protectedContactPhone,
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupWindowLabel,
    this.pickupStage = VolunteerPickupStage.accepted,
    this.arrivedAt,
    this.verifiedAt,
    this.collectedAt,
    this.donationItems = const [],
    this.deliveryDestinationName,
    this.deliveryDestinationAddress,
    this.deliveryDestinationLatitude,
    this.deliveryDestinationLongitude,
    this.protectedRecipientName,
    this.protectedRecipientPhone,
    this.protectedHubCoordinatorName,
    this.protectedHubCoordinatorPhone,
    this.deliveryDistanceLabel,
    this.deliveryEtaLabel,
    this.isDeliveryRoutingSimulated = false,
    this.collectionConfirmation,
    this.deliveryStage = VolunteerDeliveryStage.collected,
    this.deliveryArrivedAt,
    this.deliveredAt,
    this.deliveryConfirmation,
    this.hubHandoverConfirmation,
    this.isAssigned = false,
    this.isCompletedToday = false,
    this.isFreeService = true,
    this.isSimulatedPreviewData = false,
  });

  bool get isOpenForAcceptance =>
      status == VolunteerTaskStatus.open && !isAssigned;

  bool get requiresVehicle =>
      requiredVehicleLabel != null && requiredVehicleLabel!.trim().isNotEmpty;

  bool get hasPickupCoordinates =>
      pickupLatitude != null && pickupLongitude != null;

  bool get hasDeliveryCoordinates =>
      deliveryDestinationLatitude != null && deliveryDestinationLongitude != null;

  bool get isDeliveryCompleted =>
      deliveryStage == VolunteerDeliveryStage.delivered ||
      deliveryConfirmation != null ||
      hubHandoverConfirmation != null ||
      status == VolunteerTaskStatus.completed;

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
    return volunteer.selectedSkills
        .any((skill) => skill.trim().toLowerCase() == 'driving');
  }

  /// Returns true only when both required skills and vehicle needs are satisfied.
  bool meetsAllRequirements(VolunteerApplicationRecord volunteer) =>
      matchesVolunteerSkills(volunteer) && meetsVehicleRequirement(volunteer);

  /// Returns structured donation items for quantity verification/confirmation.
  /// If [donationItems] is empty, parses a single structured item from
  /// [quantityAndWeightLabel] / [title] while preserving the task description.
  List<VolunteerDonationItem> get resolvedDonationItems {
    if (donationItems.isNotEmpty) {
      return donationItems;
    }
    return [parsePrimaryVolunteerDonationItem(this)];
  }

  /// Returns formatted delivery distance/ETA summary if actual routing data exists.
  String? get formattedDeliveryRouteSummary {
    final dist = deliveryDistanceLabel?.trim() ?? '';
    final eta = deliveryEtaLabel?.trim() ?? '';
    if (dist.isNotEmpty && eta.isNotEmpty) {
      return '$dist · $eta';
    }
    if (dist.isNotEmpty) return dist;
    if (eta.isNotEmpty) return eta;
    return null;
  }

  VolunteerTaskItem copyWith({
    VolunteerDeliveryMethod? deliveryMethod,
    VolunteerTaskStatus? status,
    VolunteerPickupStage? pickupStage,
    DateTime? arrivedAt,
    DateTime? verifiedAt,
    DateTime? collectedAt,
    List<VolunteerDonationItem>? donationItems,
    String? deliveryDestinationName,
    String? deliveryDestinationAddress,
    double? deliveryDestinationLatitude,
    double? deliveryDestinationLongitude,
    String? protectedRecipientName,
    String? protectedRecipientPhone,
    String? protectedHubCoordinatorName,
    String? protectedHubCoordinatorPhone,
    String? deliveryDistanceLabel,
    String? deliveryEtaLabel,
    bool? isDeliveryRoutingSimulated,
    VolunteerPickupCollectionConfirmation? collectionConfirmation,
    VolunteerDeliveryStage? deliveryStage,
    DateTime? deliveryArrivedAt,
    DateTime? deliveredAt,
    VolunteerDeliveryConfirmation? deliveryConfirmation,
    VolunteerHubHandoverConfirmation? hubHandoverConfirmation,
    bool? isAssigned,
    bool? isCompletedToday,
  }) {
    final nextAssigned = isAssigned ?? this.isAssigned;
    final nextStatus =
        status ??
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
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      status: nextStatus,
      requiredSkills: requiredSkills,
      requiredVehicleLabel: requiredVehicleLabel,
      completionWindow: completionWindow,
      completionDeadlineLabel: completionDeadlineLabel,
      summaryNote: summaryNote,
      protectedDonorName: protectedDonorName,
      protectedPickupAddress: protectedPickupAddress,
      protectedDropoffAddress: protectedDropoffAddress,
      protectedContactPhone: protectedContactPhone,
      pickupLatitude: pickupLatitude,
      pickupLongitude: pickupLongitude,
      pickupWindowLabel: pickupWindowLabel,
      pickupStage: pickupStage ?? this.pickupStage,
      arrivedAt: arrivedAt ?? this.arrivedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      collectedAt: collectedAt ?? this.collectedAt,
      donationItems: donationItems ?? this.donationItems,
      deliveryDestinationName:
          deliveryDestinationName ?? this.deliveryDestinationName,
      deliveryDestinationAddress:
          deliveryDestinationAddress ?? this.deliveryDestinationAddress,
      deliveryDestinationLatitude:
          deliveryDestinationLatitude ?? this.deliveryDestinationLatitude,
      deliveryDestinationLongitude:
          deliveryDestinationLongitude ?? this.deliveryDestinationLongitude,
      protectedRecipientName:
          protectedRecipientName ?? this.protectedRecipientName,
      protectedRecipientPhone:
          protectedRecipientPhone ?? this.protectedRecipientPhone,
      protectedHubCoordinatorName:
          protectedHubCoordinatorName ?? this.protectedHubCoordinatorName,
      protectedHubCoordinatorPhone:
          protectedHubCoordinatorPhone ?? this.protectedHubCoordinatorPhone,
      deliveryDistanceLabel:
          deliveryDistanceLabel ?? this.deliveryDistanceLabel,
      deliveryEtaLabel: deliveryEtaLabel ?? this.deliveryEtaLabel,
      isDeliveryRoutingSimulated:
          isDeliveryRoutingSimulated ?? this.isDeliveryRoutingSimulated,
      collectionConfirmation:
          collectionConfirmation ?? this.collectionConfirmation,
      deliveryStage: deliveryStage ?? this.deliveryStage,
      deliveryArrivedAt: deliveryArrivedAt ?? this.deliveryArrivedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      deliveryConfirmation: deliveryConfirmation ?? this.deliveryConfirmation,
      hubHandoverConfirmation:
          hubHandoverConfirmation ?? this.hubHandoverConfirmation,
      isAssigned: nextAssigned,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      isFreeService: isFreeService,
      isSimulatedPreviewData: isSimulatedPreviewData,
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
      verifiedAlert: clearVerifiedAlert
          ? null
          : (verifiedAlert ?? this.verifiedAlert),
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
  bool get canAccessVolunteerDashboard =>
      isApproved && hasApprovedVolunteerRole;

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
      reviewFeedback: clearReviewFeedback
          ? null
          : (reviewFeedback ?? this.reviewFeedback),
    );
  }
}

/// Supported emergency categories on VOL-13 Emergency SOS screen.
enum VolunteerSosType { medical, accident, trapped, other }

/// Optional situational details supported alongside [RescueRequestModel].
enum VolunteerSosDetailFlag { twoOrMorePeople, someoneInjured }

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

/// Structured donation item expected in an authorized donor pickup task.
class VolunteerDonationItem {
  final String id;
  final String name;
  final int expectedQuantity;
  final String unit;
  final int? maxAllowedQuantity;

  const VolunteerDonationItem({
    required this.id,
    required this.name,
    required this.expectedQuantity,
    this.unit = '',
    this.maxAllowedQuantity,
  });

  String formatQuantity(int quantity) {
    final cleanUnit = unit.trim();
    if (cleanUnit.isNotEmpty) {
      return '$quantity $cleanUnit';
    }
    final cleanName = name.trim();
    if (cleanName.isNotEmpty) {
      return '$quantity $cleanName';
    }
    return '$quantity';
  }
}

/// Parses a fallback [VolunteerDonationItem] from a task when structured
/// [VolunteerTaskItem.donationItems] were not separately provided.
VolunteerDonationItem parsePrimaryVolunteerDonationItem(VolunteerTaskItem task) {
  final raw = (task.quantityAndWeightLabel ?? '').trim();
  final primarySegment = raw.split('·').first.trim();
  final match = RegExp(r'^(\d+)\s*(.*)$').firstMatch(primarySegment);
  if (match != null) {
    final qty = int.tryParse(match.group(1) ?? '') ?? 1;
    final unit = (match.group(2) ?? '').trim();
    return VolunteerDonationItem(
      id: '${task.id}_primary',
      name: unit.isNotEmpty ? unit : task.title,
      expectedQuantity: qty > 0 ? qty : 1,
      unit: unit,
    );
  }
  final cleanTitle = task.title
      .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), '')
      .trim()
      .toLowerCase();
  return VolunteerDonationItem(
    id: '${task.id}_primary',
    name: cleanTitle.isNotEmpty ? cleanTitle : 'item',
    expectedQuantity: 1,
    unit: cleanTitle.isNotEmpty ? cleanTitle : 'item',
  );
}

/// Immutable per-item collected quantity record preserving the original
/// [expectedQuantity] separately from [collectedQuantity].
class VolunteerCollectionQuantityEntry {
  final String itemId;
  final String itemName;
  final String unit;
  final int expectedQuantity;
  final int collectedQuantity;

  const VolunteerCollectionQuantityEntry({
    required this.itemId,
    required this.itemName,
    required this.unit,
    required this.expectedQuantity,
    required this.collectedQuantity,
  });

  bool get hasDiscrepancy => collectedQuantity != expectedQuantity;

  String get formattedCollected {
    final cleanUnit = unit.trim();
    if (cleanUnit.isNotEmpty) return '$collectedQuantity $cleanUnit';
    final cleanName = itemName.trim();
    if (cleanName.isNotEmpty) return '$collectedQuantity $cleanName';
    return '$collectedQuantity';
  }

  String get formattedExpected {
    final cleanUnit = unit.trim();
    if (cleanUnit.isNotEmpty) return '$expectedQuantity $cleanUnit';
    final cleanName = itemName.trim();
    if (cleanName.isNotEmpty) return '$expectedQuantity $cleanName';
    return '$expectedQuantity';
  }
}

/// Confirmed pickup collection payload returned by the backend (or isolated
/// development preview simulator) after donor handover verification succeeds.
class VolunteerPickupCollectionConfirmation {
  final String taskId;
  final String volunteerId;
  final String donorName;
  final List<VolunteerCollectionQuantityEntry> items;
  final DateTime confirmedAt;
  final String idempotencyKey;
  final bool isSimulated;

  const VolunteerPickupCollectionConfirmation({
    required this.taskId,
    required this.volunteerId,
    required this.donorName,
    required this.items,
    required this.confirmedAt,
    required this.idempotencyKey,
    this.isSimulated = false,
  });

  bool get hasAnyDiscrepancy => items.any((entry) => entry.hasDiscrepancy);

  String get formattedCollectedSummary =>
      items.map((entry) => entry.formattedCollected).join(', ');

  String get formattedExpectedSummary =>
      items.map((entry) => entry.formattedExpected).join(', ');
}

/// Required numeric digit length for the donor pickup verification code.
const int kVolunteerPickupVerificationCodeLength = 6;

/// Request sent to an authorized verification handler to validate the donor's
/// 6-digit code and confirm collected item quantities.
class VolunteerPickupVerificationRequest {
  final VolunteerApplicationRecord volunteer;
  final VolunteerTaskItem task;
  final String enteredCode;
  final List<VolunteerCollectionQuantityEntry> items;
  final String idempotencyKey;
  final VolunteerPickupQrToken? activeQrToken;
  final bool isQrVerified;

  const VolunteerPickupVerificationRequest({
    required this.volunteer,
    required this.task,
    required this.enteredCode,
    required this.items,
    required this.idempotencyKey,
    this.activeQrToken,
    this.isQrVerified = false,
  });
}

/// Outcome returned when validating a donor's pickup verification QR code.
enum VolunteerDonorQrVerificationStatus {
  verified,
  invalid,
  expired,
  unrelatedTask,
  alreadyUsed,
  unauthorized,
  networkError,
  serviceUnavailable,
}

class VolunteerDonorQrVerificationResult {
  final VolunteerDonorQrVerificationStatus status;
  final String? verifiedCode;
  final String? errorMessage;
  final bool isSimulated;

  const VolunteerDonorQrVerificationResult({
    required this.status,
    this.verifiedCode,
    this.errorMessage,
    this.isSimulated = false,
  });

  bool get isVerified =>
      status == VolunteerDonorQrVerificationStatus.verified;
}

/// Outcome returned by donor verification & collection confirmation service.
enum VolunteerPickupVerificationStatus {
  verified,
  incorrectCode,
  attemptsExhausted,
  unauthorized,
  networkError,
  serviceUnavailable,
  invalidQuantity,
  alreadyCollected,
}

class VolunteerPickupVerificationResult {
  final VolunteerPickupVerificationStatus status;
  final int? remainingAttempts;
  final String? errorMessage;
  final VolunteerTaskItem? updatedTask;
  final VolunteerPickupCollectionConfirmation? confirmation;

  const VolunteerPickupVerificationResult({
    required this.status,
    this.remainingAttempts,
    this.errorMessage,
    this.updatedTask,
    this.confirmation,
  });

  bool get isVerified => status == VolunteerPickupVerificationStatus.verified;

  bool get consumesAttempt =>
      status == VolunteerPickupVerificationStatus.incorrectCode ||
      status == VolunteerPickupVerificationStatus.attemptsExhausted;
}

/// Result returned when triggering supported donor-code recovery assistance.
class VolunteerDonorCodeRecoveryResult {
  final bool supported;
  final bool didResetAttempts;
  final int? remainingAttempts;
  final String message;
  final bool isSimulated;

  const VolunteerDonorCodeRecoveryResult({
    required this.supported,
    this.didResetAttempts = false,
    this.remainingAttempts,
    required this.message,
    this.isSimulated = false,
  });
}

/// In-memory session guard preserving non-sensitive remaining attempt counts
/// and lockout status across screen reopens without storing any donor code.
class VolunteerPickupVerificationSessionStore {
  VolunteerPickupVerificationSessionStore._();

  static final VolunteerPickupVerificationSessionStore instance =
      VolunteerPickupVerificationSessionStore._();

  final Map<String, int?> _remainingAttemptsByTask = {};
  final Map<String, bool> _lockedByTask = {};
  final Map<String, VolunteerPickupCollectionConfirmation>
      _confirmedByTask = {};

  String _key(String taskId, String volunteerId) => '$volunteerId::$taskId';

  int? remainingAttemptsFor(String taskId, String volunteerId) =>
      _remainingAttemptsByTask[_key(taskId, volunteerId)];

  bool isLockedFor(String taskId, String volunteerId) =>
      _lockedByTask[_key(taskId, volunteerId)] ?? false;

  VolunteerPickupCollectionConfirmation? confirmationFor(
    String taskId,
    String volunteerId,
  ) =>
      _confirmedByTask[_key(taskId, volunteerId)];

  void recordOutcome({
    required String taskId,
    required String volunteerId,
    required VolunteerPickupVerificationResult result,
  }) {
    final k = _key(taskId, volunteerId);
    if (result.remainingAttempts != null) {
      _remainingAttemptsByTask[k] = result.remainingAttempts;
    }
    if (result.status == VolunteerPickupVerificationStatus.attemptsExhausted ||
        (result.remainingAttempts != null && result.remainingAttempts! <= 0)) {
      _lockedByTask[k] = true;
    }
    if (result.isVerified && result.confirmation != null) {
      _confirmedByTask[k] = result.confirmation!;
      _lockedByTask[k] = false;
    }
  }

  void applyRecovery({
    required String taskId,
    required String volunteerId,
    required VolunteerDonorCodeRecoveryResult recovery,
  }) {
    final k = _key(taskId, volunteerId);
    if (recovery.didResetAttempts) {
      _lockedByTask[k] = false;
      if (recovery.remainingAttempts != null) {
        _remainingAttemptsByTask[k] = recovery.remainingAttempts;
      } else {
        _remainingAttemptsByTask.remove(k);
      }
    }
  }

  void clearTaskForVolunteer({
    required String taskId,
    required String volunteerId,
  }) {
    final k = _key(taskId, volunteerId);
    _remainingAttemptsByTask.remove(k);
    _lockedByTask.remove(k);
    _confirmedByTask.remove(k);
  }

  void clear() {
    _remainingAttemptsByTask.clear();
    _lockedByTask.clear();
    _confirmedByTask.clear();
  }
}
/// Immutable per-item delivered quantity record preserving [collectedQuantity]
/// separately from [deliveredQuantity] without modifying collection history.
class VolunteerDeliveryQuantityEntry {
  final String itemId;
  final String itemName;
  final String unit;
  final int collectedQuantity;
  final int deliveredQuantity;

  const VolunteerDeliveryQuantityEntry({
    required this.itemId,
    required this.itemName,
    required this.unit,
    required this.collectedQuantity,
    required this.deliveredQuantity,
  });

  bool get hasDiscrepancy => deliveredQuantity != collectedQuantity;

  String get formattedDelivered {
    final cleanUnit = unit.trim();
    if (cleanUnit.isNotEmpty) return '$deliveredQuantity $cleanUnit';
    final cleanName = itemName.trim();
    if (cleanName.isNotEmpty) return '$deliveredQuantity $cleanName';
    return '$deliveredQuantity';
  }

  String get formattedCollected {
    final cleanUnit = unit.trim();
    if (cleanUnit.isNotEmpty) return '$collectedQuantity $cleanUnit';
    final cleanName = itemName.trim();
    if (cleanName.isNotEmpty) return '$collectedQuantity $cleanName';
    return '$collectedQuantity';
  }
}

/// Confirmed delivery completion record returned by the authorized delivery
/// confirmation service (or isolated preview simulator).
class VolunteerDeliveryConfirmation {
  final String taskId;
  final String volunteerId;
  final String destinationName;
  final String recipientName;
  final List<VolunteerDeliveryQuantityEntry> items;
  final DateTime confirmedAt;
  final String idempotencyKey;
  final bool isSynced;
  final bool isSimulated;
  final bool hasPhotoEvidence;
  final String? photoFileName;

  const VolunteerDeliveryConfirmation({
    required this.taskId,
    required this.volunteerId,
    required this.destinationName,
    required this.recipientName,
    required this.items,
    required this.confirmedAt,
    required this.idempotencyKey,
    this.isSynced = true,
    this.isSimulated = false,
    this.hasPhotoEvidence = false,
    this.photoFileName,
  });

  bool get hasAnyDiscrepancy => items.any((entry) => entry.hasDiscrepancy);

  String get formattedDeliveredSummary =>
      items.map((entry) => entry.formattedDelivered).join(', ');

  String get formattedCollectedSummary =>
      items.map((entry) => entry.formattedCollected).join(', ');
}

/// Request submitted to verify a recipient's 6-digit handover code and
/// complete a local delivery task.
class VolunteerDeliveryVerificationRequest {
  final VolunteerApplicationRecord volunteer;
  final VolunteerTaskItem task;
  final String enteredCode;
  final List<VolunteerDeliveryQuantityEntry> items;
  final String idempotencyKey;
  final VolunteerPickedImage? photoEvidence;

  const VolunteerDeliveryVerificationRequest({
    required this.volunteer,
    required this.task,
    required this.enteredCode,
    required this.items,
    required this.idempotencyKey,
    this.photoEvidence,
  });
}

enum VolunteerDeliveryVerificationStatus {
  verified,
  incorrectCode,
  attemptsExhausted,
  unauthorized,
  notArrived,
  alreadyDelivered,
  networkError,
  serviceUnavailable,
  invalidQuantity,
}

class VolunteerDeliveryVerificationResult {
  final VolunteerDeliveryVerificationStatus status;
  final int? remainingAttempts;
  final String? errorMessage;
  final VolunteerTaskItem? updatedTask;
  final VolunteerDeliveryConfirmation? confirmation;
  final int? updatedCompletedToday;

  const VolunteerDeliveryVerificationResult({
    required this.status,
    this.remainingAttempts,
    this.errorMessage,
    this.updatedTask,
    this.confirmation,
    this.updatedCompletedToday,
  });

  bool get isVerified => status == VolunteerDeliveryVerificationStatus.verified;

  bool get consumesAttempt =>
      status == VolunteerDeliveryVerificationStatus.incorrectCode ||
      status == VolunteerDeliveryVerificationStatus.attemptsExhausted;
}

/// Result returned when invoking recipient recovery assistance.
class VolunteerRecipientRecoveryResult {
  final bool supported;
  final bool didResetAttempts;
  final int? remainingAttempts;
  final String message;
  final bool isSimulated;

  const VolunteerRecipientRecoveryResult({
    required this.supported,
    this.didResetAttempts = false,
    this.remainingAttempts,
    required this.message,
    this.isSimulated = false,
  });
}

/// Separate in-memory session guard preserving non-sensitive remaining attempt
/// counts and delivery completion across reopens without storing recipient codes.
class VolunteerDeliveryVerificationSessionStore {
  VolunteerDeliveryVerificationSessionStore._();

  static final VolunteerDeliveryVerificationSessionStore instance =
      VolunteerDeliveryVerificationSessionStore._();

  final Map<String, int?> _remainingAttemptsByTask = {};
  final Map<String, bool> _lockedByTask = {};
  final Map<String, VolunteerDeliveryConfirmation> _confirmedByTask = {};

  String _key(String taskId, String volunteerId) => '$volunteerId::$taskId';

  int? remainingAttemptsFor(String taskId, String volunteerId) =>
      _remainingAttemptsByTask[_key(taskId, volunteerId)];

  bool isLockedFor(String taskId, String volunteerId) =>
      _lockedByTask[_key(taskId, volunteerId)] ?? false;

  VolunteerDeliveryConfirmation? confirmationFor(
    String taskId,
    String volunteerId,
  ) =>
      _confirmedByTask[_key(taskId, volunteerId)];

  void recordOutcome({
    required String taskId,
    required String volunteerId,
    required VolunteerDeliveryVerificationResult result,
  }) {
    final k = _key(taskId, volunteerId);
    if (result.remainingAttempts != null) {
      _remainingAttemptsByTask[k] = result.remainingAttempts;
    }
    if (result.status == VolunteerDeliveryVerificationStatus.attemptsExhausted ||
        (result.remainingAttempts != null && result.remainingAttempts! <= 0)) {
      _lockedByTask[k] = true;
    }
    if (result.isVerified && result.confirmation != null) {
      _confirmedByTask[k] = result.confirmation!;
      _lockedByTask[k] = false;
    }
  }

  void applyRecovery({
    required String taskId,
    required String volunteerId,
    required VolunteerRecipientRecoveryResult recovery,
  }) {
    final k = _key(taskId, volunteerId);
    if (recovery.didResetAttempts) {
      _lockedByTask[k] = false;
      if (recovery.remainingAttempts != null) {
        _remainingAttemptsByTask[k] = recovery.remainingAttempts;
      } else {
        _remainingAttemptsByTask.remove(k);
      }
    }
  }

  void clearTaskForVolunteer({
    required String taskId,
    required String volunteerId,
  }) {
    final k = _key(taskId, volunteerId);
    _remainingAttemptsByTask.remove(k);
    _lockedByTask.remove(k);
    _confirmedByTask.remove(k);
  }

  void clear() {
    _remainingAttemptsByTask.clear();
    _lockedByTask.clear();
    _confirmedByTask.clear();
  }
}
/// Confirmed hub handover completion record returned by the authorized hub
/// handover verification service (or isolated preview simulator).
class VolunteerHubHandoverConfirmation {
  final String taskId;
  final String volunteerId;
  final String hubName;
  final String coordinatorName;
  final List<VolunteerDeliveryQuantityEntry> items;
  final DateTime confirmedAt;
  final String idempotencyKey;
  final bool isSynced;
  final bool isSimulated;
  final String photoFileName;

  const VolunteerHubHandoverConfirmation({
    required this.taskId,
    required this.volunteerId,
    required this.hubName,
    required this.coordinatorName,
    required this.items,
    required this.confirmedAt,
    required this.idempotencyKey,
    this.isSynced = true,
    this.isSimulated = false,
    required this.photoFileName,
  });

  String get formattedDeliveredSummary =>
      items.map((entry) => entry.formattedDelivered).join(', ');
}

/// Request submitted to verify a hub coordinator's 6-digit handover code and
/// mandatory handover photo evidence.
class VolunteerHubHandoverVerificationRequest {
  final VolunteerApplicationRecord volunteer;
  final VolunteerTaskItem task;
  final String enteredCode;
  final List<VolunteerDeliveryQuantityEntry> items;
  final String idempotencyKey;
  final VolunteerPickedImage photoEvidence;

  const VolunteerHubHandoverVerificationRequest({
    required this.volunteer,
    required this.task,
    required this.enteredCode,
    required this.items,
    required this.idempotencyKey,
    required this.photoEvidence,
  });
}

enum VolunteerHubHandoverVerificationStatus {
  verified,
  incorrectCode,
  expiredCode,
  attemptsExhausted,
  unauthorized,
  notArrived,
  alreadyHandedOver,
  missingPhoto,
  networkError,
  serviceUnavailable,
  invalidQuantity,
}

class VolunteerHubHandoverVerificationResult {
  final VolunteerHubHandoverVerificationStatus status;
  final int? remainingAttempts;
  final String? errorMessage;
  final VolunteerTaskItem? updatedTask;
  final VolunteerHubHandoverConfirmation? confirmation;
  final int? updatedCompletedToday;

  const VolunteerHubHandoverVerificationResult({
    required this.status,
    this.remainingAttempts,
    this.errorMessage,
    this.updatedTask,
    this.confirmation,
    this.updatedCompletedToday,
  });

  bool get isVerified =>
      status == VolunteerHubHandoverVerificationStatus.verified;

  bool get consumesAttempt =>
      status == VolunteerHubHandoverVerificationStatus.incorrectCode ||
      status == VolunteerHubHandoverVerificationStatus.attemptsExhausted;
}

/// Result returned when invoking hub coordinator recovery assistance.
class VolunteerHubHandoverRecoveryResult {
  final bool supported;
  final bool didResetAttempts;
  final int? remainingAttempts;
  final String message;
  final bool isSimulated;

  const VolunteerHubHandoverRecoveryResult({
    required this.supported,
    this.didResetAttempts = false,
    this.remainingAttempts,
    required this.message,
    this.isSimulated = false,
  });
}

/// Separate in-memory session guard preserving non-sensitive remaining attempt
/// counts and handover completion across reopens without storing coordinator codes.
class VolunteerHubHandoverSessionStore {
  VolunteerHubHandoverSessionStore._();

  static final VolunteerHubHandoverSessionStore instance =
      VolunteerHubHandoverSessionStore._();

  final Map<String, int?> _remainingAttemptsByTask = {};
  final Map<String, bool> _lockedByTask = {};
  final Map<String, VolunteerHubHandoverConfirmation> _confirmedByTask = {};

  String _key(String taskId, String volunteerId) => '$volunteerId::$taskId';

  int? remainingAttemptsFor(String taskId, String volunteerId) =>
      _remainingAttemptsByTask[_key(taskId, volunteerId)];

  bool isLockedFor(String taskId, String volunteerId) =>
      _lockedByTask[_key(taskId, volunteerId)] ?? false;

  VolunteerHubHandoverConfirmation? confirmationFor(
    String taskId,
    String volunteerId,
  ) =>
      _confirmedByTask[_key(taskId, volunteerId)];

  void recordOutcome({
    required String taskId,
    required String volunteerId,
    required VolunteerHubHandoverVerificationResult result,
  }) {
    final k = _key(taskId, volunteerId);
    if (result.remainingAttempts != null) {
      _remainingAttemptsByTask[k] = result.remainingAttempts;
    }
    if (result.status ==
            VolunteerHubHandoverVerificationStatus.attemptsExhausted ||
        (result.remainingAttempts != null && result.remainingAttempts! <= 0)) {
      _lockedByTask[k] = true;
    }
    if (result.isVerified && result.confirmation != null) {
      _confirmedByTask[k] = result.confirmation!;
      _lockedByTask[k] = false;
    }
  }

  void applyRecovery({
    required String taskId,
    required String volunteerId,
    required VolunteerHubHandoverRecoveryResult recovery,
  }) {
    final k = _key(taskId, volunteerId);
    if (recovery.didResetAttempts) {
      _lockedByTask[k] = false;
      if (recovery.remainingAttempts != null) {
        _remainingAttemptsByTask[k] = recovery.remainingAttempts;
      } else {
        _remainingAttemptsByTask.remove(k);
      }
    }
  }

  void clearTaskForVolunteer({
    required String taskId,
    required String volunteerId,
  }) {
    final k = _key(taskId, volunteerId);
    _remainingAttemptsByTask.remove(k);
    _lockedByTask.remove(k);
    _confirmedByTask.remove(k);
  }

  void clear() {
    _remainingAttemptsByTask.clear();
    _lockedByTask.clear();
    _confirmedByTask.clear();
  }
}

/// Supported ground incident categories for Screens 35–37.
enum VolunteerIncidentType {
  flood,
  landslide,
  fire,
  roadBlocked,
  other,
}

/// Ground incident severity levels for Screens 35–37.
enum VolunteerIncidentSeverity {
  low,
  medium,
  high,
}

/// Submission & review status of a volunteer incident report.
enum VolunteerIncidentReportStatus {
  sentUnderReview,
  acknowledged,
  pendingSync,
}

/// Incident location distinguishing device GPS from a manually adjusted pin.
class VolunteerIncidentLocation {
  final double latitude;
  final double longitude;
  final String displayName;
  final double? accuracyMeters;
  final DateTime recordedAt;
  final bool isManualPin;
  final bool isSimulated;

  const VolunteerIncidentLocation({
    required this.latitude,
    required this.longitude,
    required this.displayName,
    this.accuracyMeters,
    required this.recordedAt,
    this.isManualPin = false,
    this.isSimulated = false,
  });

  bool get hasValidCoordinates =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'displayName': displayName,
        'accuracyMeters': accuracyMeters,
        'recordedAt': recordedAt.toIso8601String(),
        'isManualPin': isManualPin,
        'isSimulated': isSimulated,
      };

  factory VolunteerIncidentLocation.fromJson(Map<String, dynamic> json) {
    return VolunteerIncidentLocation(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      displayName: (json['displayName'] as String?) ?? '',
      accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble(),
      recordedAt: DateTime.tryParse((json['recordedAt'] as String?) ?? '') ??
          DateTime.now(),
      isManualPin: (json['isManualPin'] as bool?) ?? false,
      isSimulated: (json['isSimulated'] as bool?) ?? false,
    );
  }
}

/// Request payload submitted for ground incident reporting (Screens 35–36).
class VolunteerIncidentSubmissionRequest {
  final VolunteerApplicationRecord volunteer;
  final VolunteerIncidentType type;
  final VolunteerIncidentLocation location;
  final VolunteerIncidentSeverity severity;
  final String description;
  final VolunteerPickedImage? photoEvidence;
  final String idempotencyKey;
  final DateTime submittedAt;

  const VolunteerIncidentSubmissionRequest({
    required this.volunteer,
    required this.type,
    required this.location,
    required this.severity,
    required this.description,
    this.photoEvidence,
    required this.idempotencyKey,
    required this.submittedAt,
  });
}

/// Result status returned by incident submission callbacks.
enum VolunteerIncidentSubmissionStatus {
  acknowledged,
  pendingSync,
  networkError,
  serviceUnavailable,
  unauthorized,
  validationError,
}

/// Server-acknowledged or durably queued ground incident report record.
class VolunteerIncidentReportRecord {
  final String localId;
  final String referenceCode;
  final VolunteerIncidentType type;
  final VolunteerIncidentLocation location;
  final VolunteerIncidentSeverity severity;
  final String description;
  final VolunteerIncidentReportStatus status;
  final DateTime submittedAt;
  final String idempotencyKey;
  final bool supportsAdminReview;
  final bool isSimulated;
  final String? photoFileName;

  const VolunteerIncidentReportRecord({
    required this.localId,
    required this.referenceCode,
    required this.type,
    required this.location,
    required this.severity,
    required this.description,
    required this.status,
    required this.submittedAt,
    required this.idempotencyKey,
    this.supportsAdminReview = false,
    this.isSimulated = false,
    this.photoFileName,
  });

  VolunteerIncidentReportRecord copyWith({
    String? referenceCode,
    VolunteerIncidentReportStatus? status,
    bool? supportsAdminReview,
  }) {
    return VolunteerIncidentReportRecord(
      localId: localId,
      referenceCode: referenceCode ?? this.referenceCode,
      type: type,
      location: location,
      severity: severity,
      description: description,
      status: status ?? this.status,
      submittedAt: submittedAt,
      idempotencyKey: idempotencyKey,
      supportsAdminReview: supportsAdminReview ?? this.supportsAdminReview,
      isSimulated: isSimulated,
      photoFileName: photoFileName,
    );
  }

  Map<String, dynamic> toJson() => {
        'localId': localId,
        'referenceCode': referenceCode,
        'type': type.name,
        'location': location.toJson(),
        'severity': severity.name,
        'description': description,
        'status': status.name,
        'submittedAt': submittedAt.toIso8601String(),
        'idempotencyKey': idempotencyKey,
        'supportsAdminReview': supportsAdminReview,
        'isSimulated': isSimulated,
        'photoFileName': photoFileName,
      };

  factory VolunteerIncidentReportRecord.fromJson(Map<String, dynamic> json) {
    return VolunteerIncidentReportRecord(
      localId: (json['localId'] as String?) ?? '',
      referenceCode: (json['referenceCode'] as String?) ?? '',
      type: VolunteerIncidentType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => VolunteerIncidentType.other,
      ),
      location: VolunteerIncidentLocation.fromJson(
        Map<String, dynamic>.from(json['location'] as Map),
      ),
      severity: VolunteerIncidentSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
        orElse: () => VolunteerIncidentSeverity.low,
      ),
      description: (json['description'] as String?) ?? '',
      status: VolunteerIncidentReportStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => VolunteerIncidentReportStatus.pendingSync,
      ),
      submittedAt: DateTime.tryParse((json['submittedAt'] as String?) ?? '') ??
          DateTime.now(),
      idempotencyKey: (json['idempotencyKey'] as String?) ?? '',
      supportsAdminReview: (json['supportsAdminReview'] as bool?) ?? false,
      isSimulated: (json['isSimulated'] as bool?) ?? false,
      photoFileName: json['photoFileName'] as String?,
    );
  }
}

/// Outcome of submitting an incident report.
class VolunteerIncidentSubmissionResult {
  final VolunteerIncidentSubmissionStatus status;
  final VolunteerIncidentReportRecord? record;
  final String? errorMessage;

  const VolunteerIncidentSubmissionResult({
    required this.status,
    this.record,
    this.errorMessage,
  });

  bool get isAcknowledged =>
      status == VolunteerIncidentSubmissionStatus.acknowledged &&
      record != null;
}

/// Durable SharedPreferences-backed queue for offline ground incident reports.
class VolunteerOfflineIncidentQueueStore {
  VolunteerOfflineIncidentQueueStore._();

  static final VolunteerOfflineIncidentQueueStore instance =
      VolunteerOfflineIncidentQueueStore._();

  static const String _storageKey = 'volunteer_offline_incident_reports_v1';

  Future<List<VolunteerIncidentReportRecord>> loadPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map(
            (e) => VolunteerIncidentReportRecord.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> enqueue(VolunteerIncidentReportRecord record) async {
    final existing = await loadPending();
    if (existing.any((e) => e.idempotencyKey == record.idempotencyKey)) {
      return;
    }
    final next = [...existing, record];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> removeByIdempotencyKey(String idempotencyKey) async {
    final existing = await loadPending();
    final next =
        existing.where((e) => e.idempotencyKey != idempotencyKey).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}

/// Filter tabs for Screen 38–39 Live Map.
enum VolunteerMapFilter {
  all,
  donations,
  hubs,
  incidents,
}

/// Marker/list item category on Screen 38–39 Live Map.
enum VolunteerMapLocationKind {
  donation,
  hub,
  incident,
}

/// Map marker and nearby list item for Screen 38–39.
/// Never stores exact donor addresses prior to authorized task acceptance,
/// nor private recipient/SOS locations.
class VolunteerLiveMapItem {
  final String id;
  final VolunteerMapLocationKind kind;
  final String title;
  final String approximateArea;
  final String subtitle;
  final double latitude;
  final double longitude;
  final double? distanceKm;
  final int? estimatedMinutes;
  final bool isUrgent;
  final bool isVerifiedIncident;
  final VolunteerIncidentSeverity? incidentSeverity;
  final VolunteerTaskItem? taskItem;
  final String? hubAcceptsLabel;
  final String? hubHoursLabel;
  final bool isSimulated;

  const VolunteerLiveMapItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.approximateArea,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
    this.estimatedMinutes,
    this.isUrgent = false,
    this.isVerifiedIncident = false,
    this.incidentSeverity,
    this.taskItem,
    this.hubAcceptsLabel,
    this.hubHoursLabel,
    this.isSimulated = false,
  });
}

/// Live or cached snapshot rendered by VolunteerLiveMapScreen.
class VolunteerLiveMapSnapshot {
  final List<VolunteerLiveMapItem> items;
  final double? volunteerLatitude;
  final double? volunteerLongitude;
  final DateTime? lastUpdated;
  final bool isFromCache;
  final bool isSimulated;
  final VolunteerOfflineMapDownloadInfo? offlineDownloadInfo;

  const VolunteerLiveMapSnapshot({
    required this.items,
    this.volunteerLatitude,
    this.volunteerLongitude,
    this.lastUpdated,
    this.isFromCache = false,
    this.isSimulated = false,
    this.offlineDownloadInfo,
  });
}

/// Authorized offline map region download metadata for Screen 40.
/// Never hardcodes sizes or falsely claims an offline map is downloaded.
class VolunteerOfflineMapDownloadInfo {
  final String regionName;
  final String? downloadSizeLabel;
  final bool supportsOfflineDownload;
  final bool requiresInternetForDownload;
  final bool isDownloaded;

  const VolunteerOfflineMapDownloadInfo({
    required this.regionName,
    this.downloadSizeLabel,
    this.supportsOfflineDownload = false,
    this.requiresInternetForDownload = true,
    this.isDownloaded = false,
  });
}

/// Tabs for Screens 41–42 My Tasks.
enum VolunteerMyTasksTab {
  active,
  completed,
  cancelled,
}

/// Sync state for active/pending operations on My Tasks.
enum VolunteerTaskSyncState {
  synced,
  savedSyncing,
  pendingSync,
}

/// Confirmed cancelled task record for Screen 42.
class VolunteerCancelledTaskRecord {
  final VolunteerTaskItem task;
  final String reason;
  final DateTime cancelledAt;

  const VolunteerCancelledTaskRecord({
    required this.task,
    required this.reason,
    required this.cancelledAt,
  });
}

/// Authorized statistics shown on Screen 43 Volunteer Profile.
/// Leaves [volunteeredHoursLabel] null when unavailable so unsupported hours are
/// never fabricated.
class VolunteerProfileStats {
  final int completedCount;
  final int activeCount;
  final String? volunteeredHoursLabel;

  const VolunteerProfileStats({
    required this.completedCount,
    required this.activeCount,
    this.volunteeredHoursLabel,
  });
}

/// Authoritative server/service check result for switching to User mode.
class VolunteerModeSwitchCheckResult {
  final bool canSwitch;
  final List<String> blockingTaskRefs;
  final String? errorMessage;

  const VolunteerModeSwitchCheckResult({
    required this.canSwitch,
    this.blockingTaskRefs = const [],
    this.errorMessage,
  });
}

/// Primary tabs on Screens 46–49 Notifications.
enum VolunteerNotificationPrimaryTab {
  all,
  unread,
}

/// Category filters on Screens 46–49 Notifications.
enum VolunteerNotificationCategory {
  all,
  tasks,
  alerts,
  system,
}

/// Supported notification card types on Screens 46–49.
enum VolunteerNotificationKind {
  disasterAlert,
  accountSecurity,
  newDonationTask,
  deliveryCompleted,
  savedItemsSynced,
  taskCancelled,
}

/// Notification item model for Screens 46–49.
class VolunteerNotificationItem {
  final String id;
  final VolunteerNotificationKind kind;
  final VolunteerNotificationCategory category;
  final String title;
  final String body;
  final DateTime timestamp;
  final String timeLabel;
  final bool isUnread;
  final bool isSimulated;

  // Disaster alert fields
  final String? alertCategory;
  final String? affectedArea;
  final String? validityLabel;
  final String? officialSource;
  final VolunteerLiveMapItem? mapTargetItem;

  // Account security fields
  final bool supportsNotMeAction;

  // Donation task notification fields
  final VolunteerTaskItem? taskItem;
  final bool isTaskAvailable;

  // Task cancelled fields
  final String? cancelledTaskRef;
  final String? cancellationReason;

  const VolunteerNotificationItem({
    required this.id,
    required this.kind,
    required this.category,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.timeLabel,
    this.isUnread = false,
    this.isSimulated = false,
    this.alertCategory,
    this.affectedArea,
    this.validityLabel,
    this.officialSource,
    this.mapTargetItem,
    this.supportsNotMeAction = false,
    this.taskItem,
    this.isTaskAvailable = true,
    this.cancelledTaskRef,
    this.cancellationReason,
  });

  VolunteerNotificationItem copyWith({
    bool? isUnread,
    bool? isTaskAvailable,
  }) {
    return VolunteerNotificationItem(
      id: id,
      kind: kind,
      category: category,
      title: title,
      body: body,
      timestamp: timestamp,
      timeLabel: timeLabel,
      isUnread: isUnread ?? this.isUnread,
      isSimulated: isSimulated,
      alertCategory: alertCategory,
      affectedArea: affectedArea,
      validityLabel: validityLabel,
      officialSource: officialSource,
      mapTargetItem: mapTargetItem,
      supportsNotMeAction: supportsNotMeAction,
      taskItem: taskItem,
      isTaskAvailable: isTaskAvailable ?? this.isTaskAvailable,
      cancelledTaskRef: cancelledTaskRef,
      cancellationReason: cancellationReason,
    );
  }
}

/// Snapshot of notifications with cache/update metadata for Screen 48.
class VolunteerNotificationFeedState {
  final List<VolunteerNotificationItem> items;
  final DateTime? lastUpdated;
  final bool isSavedOnPhone;
  final bool isSimulated;

  const VolunteerNotificationFeedState({
    required this.items,
    this.lastUpdated,
    this.isSavedOnPhone = false,
    this.isSimulated = false,
  });

  int get unreadCount => items.where((e) => e.isUnread).length;

  VolunteerNotificationFeedState copyWith({
    List<VolunteerNotificationItem>? items,
    DateTime? lastUpdated,
    bool? isSavedOnPhone,
    bool? isSimulated,
  }) {
    return VolunteerNotificationFeedState(
      items: items ?? this.items,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isSavedOnPhone: isSavedOnPhone ?? this.isSavedOnPhone,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }
}
