import 'dart:typed_data';

import 'package:intl/intl.dart';

/// Strongly-typed data model representing an SOS emergency request in RescueLink LK.
///
/// Supports local preparation ("Not sent") and dynamic updates from actual backend
/// responses (serverRequestId, qrPayload, verificationCode, transmissionStatus, acknowledgedAt).
class RescueRequestModel {
  /// Unique local reference identifier (e.g., 'RL-REQ-4829').
  final String localReferenceId;

  /// Server-issued request ID if acknowledged by server (null when unsent).
  final String? serverRequestId;

  /// Category of emergency (e.g., 'Flood', 'Landslide', 'Fire', 'Medical', etc.).
  final String emergencyCategory;

  /// Location text (e.g., village, landmark, address).
  final String location;

  /// Optional GPS coordinates.
  final double? latitude;
  final double? longitude;
  final double? locationAccuracyMeters;
  final DateTime? locationCapturedAt;

  /// Number of people affected (optional, preserved for backend schema compatibility).
  final int? affectedPersonCount;

  /// Urgency level (optional, preserved for backend schema compatibility).
  final String? urgency;

  /// User's description of their situation and need.
  final String description;

  /// 9-digit contact number without country prefix (e.g., '712345678').
  final String contactNumber;

  /// Optional attached photo as raw byte data.
  final Uint8List? photoBytes;

  /// Optional photo reference path or URL.
  final String? photoReference;

  /// Timestamp when the request was prepared locally.
  final DateTime createdAt;

  /// Current transmission status: 'Not sent', 'Sending', or 'Received'.
  final String transmissionStatus;

  /// Standards-compliant QR payload issued by the backend (null if unsent/unavailable).
  final String? qrPayload;

  /// Standard backup verification code length for new requests (6 digits).
  static const int verificationCodeLength = 6;

  /// Legacy backup verification code length supported for backward compatibility.
  static const int legacyVerificationCodeLength = 4;

  /// Backup verification code (6-digit numeric string, or legacy 4-digit string; null if unset).
  /// Stored as a string to preserve leading zeros (e.g. '001234').
  final String? verificationCode;

  /// Validates an optional backup verification code string.
  /// Empty or null is valid because the code is optional.
  /// Accepts 6-digit numeric strings and preserves legacy 4-digit numeric strings.
  static bool isValidVerificationCode(String? code) {
    if (code == null || code.isEmpty) return true;
    return RegExp(r'^\d{6}$').hasMatch(code) ||
        RegExp(r'^\d{4}$').hasMatch(code);
  }

  /// Returns true when [code] is a complete 6-digit numeric string.
  static bool isCompleteSixDigitCode(String? code) =>
      code != null && RegExp(r'^\d{6}$').hasMatch(code);

  /// Server acknowledgment timestamp.
  final DateTime? acknowledgedAt;

  /// Optional backward-compatible fallback code for testing fixtures.
  final String? demoBackupReferenceCode;

  const RescueRequestModel({
    required this.localReferenceId,
    this.serverRequestId,
    required this.emergencyCategory,
    required this.location,
    this.latitude,
    this.longitude,
    this.locationAccuracyMeters,
    this.locationCapturedAt,
    this.affectedPersonCount,
    this.urgency,
    required this.description,
    required this.contactNumber,
    this.photoBytes,
    this.photoReference,
    required this.createdAt,
    this.transmissionStatus = 'Not sent',
    this.qrPayload,
    this.verificationCode,
    this.acknowledgedAt,
    this.demoBackupReferenceCode,
  });

  /// Displays the server-issued request ID when available; otherwise falls back to local reference ID.
  String get displayRequestId => serverRequestId ?? localReferenceId;

  /// True if an image is attached.
  bool get hasPhoto =>
      (photoBytes != null && photoBytes!.isNotEmpty) ||
      (photoReference != null && photoReference!.isNotEmpty);

  /// True if the request has been received/acknowledged by the server.
  bool get isReceived =>
      transmissionStatus.toLowerCase() == 'received' || acknowledgedAt != null;

  /// True if the request is currently transmitting.
  bool get isSending => transmissionStatus.toLowerCase() == 'sending';

  /// True if the request has not yet been transmitted or acknowledged.
  bool get isNotSent => !isReceived && !isSending;

  /// Dynamic verification code from backend or fallback fixture code (if any).
  String? get effectiveVerificationCode =>
      (verificationCode != null && verificationCode!.trim().isNotEmpty)
      ? verificationCode
      : ((demoBackupReferenceCode != null &&
                demoBackupReferenceCode!.trim().isNotEmpty)
            ? demoBackupReferenceCode
            : null);

  /// Returns masked contact number with +94 country code for privacy (e.g. +94 7X XXX XX89).
  String get formattedContactNumber {
    final cleaned = contactNumber.replaceAll(RegExp(r'\D'), '');
    if (cleaned.isEmpty) {
      return 'Not provided';
    }
    if (cleaned.length == 9) {
      final prefix = cleaned.substring(0, 1);
      final suffix = cleaned.substring(7);
      return '+94 ${prefix}X XXX XX$suffix';
    } else if (cleaned.length == 11 && cleaned.startsWith('94')) {
      final prefix = cleaned.substring(2, 3);
      final suffix = cleaned.substring(9);
      return '+94 ${prefix}X XXX XX$suffix';
    } else if (cleaned.length > 3) {
      final prefix = cleaned.substring(0, 1);
      final suffix = cleaned.substring(cleaned.length - 2);
      return '+94 ${prefix}X ••• ••$suffix';
    }
    return '+94 $cleaned';
  }

  /// Returns localized or human-readable creation date and time.
  String get formattedDate {
    try {
      final formatter = DateFormat('dd MMM yyyy, hh:mm a');
      return formatter.format(createdAt);
    } catch (_) {
      final y = createdAt.year;
      final m = createdAt.month.toString().padLeft(2, '0');
      final d = createdAt.day.toString().padLeft(2, '0');
      final h = createdAt.hour.toString().padLeft(2, '0');
      final min = createdAt.minute.toString().padLeft(2, '0');
      return '$d/$m/$y $h:$min';
    }
  }

  /// Returns standard QR code payload without exposing sensitive personal info.
  String? toQrPayload() {
    if (qrPayload != null && qrPayload!.trim().isNotEmpty) {
      return qrPayload;
    }
    return null;
  }

  RescueRequestModel copyWith({
    String? localReferenceId,
    String? serverRequestId,
    String? emergencyCategory,
    String? location,
    double? latitude,
    double? longitude,
    double? locationAccuracyMeters,
    DateTime? locationCapturedAt,
    int? affectedPersonCount,
    String? urgency,
    String? description,
    String? contactNumber,
    Uint8List? photoBytes,
    String? photoReference,
    DateTime? createdAt,
    String? transmissionStatus,
    String? qrPayload,
    String? verificationCode,
    bool clearVerificationCode = false,
    DateTime? acknowledgedAt,
    String? demoBackupReferenceCode,
  }) {
    return RescueRequestModel(
      localReferenceId: localReferenceId ?? this.localReferenceId,
      serverRequestId: serverRequestId ?? this.serverRequestId,
      emergencyCategory: emergencyCategory ?? this.emergencyCategory,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationAccuracyMeters:
          locationAccuracyMeters ?? this.locationAccuracyMeters,
      locationCapturedAt: locationCapturedAt ?? this.locationCapturedAt,
      affectedPersonCount: affectedPersonCount ?? this.affectedPersonCount,
      urgency: urgency ?? this.urgency,
      description: description ?? this.description,
      contactNumber: contactNumber ?? this.contactNumber,
      photoBytes: photoBytes ?? this.photoBytes,
      photoReference: photoReference ?? this.photoReference,
      createdAt: createdAt ?? this.createdAt,
      transmissionStatus: transmissionStatus ?? this.transmissionStatus,
      qrPayload: qrPayload ?? this.qrPayload,
      verificationCode: clearVerificationCode
          ? null
          : (verificationCode ?? this.verificationCode),
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      demoBackupReferenceCode:
          demoBackupReferenceCode ?? this.demoBackupReferenceCode,
    );
  }

  factory RescueRequestModel.fromJson(Map<String, dynamic> json) {
    return RescueRequestModel(
      localReferenceId: json['localReferenceId'] as String? ?? '',
      serverRequestId: json['serverRequestId'] as String?,
      emergencyCategory: json['emergencyCategory'] as String? ?? 'Other',
      location: json['location'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationAccuracyMeters: (json['locationAccuracyMeters'] as num?)
          ?.toDouble(),
      locationCapturedAt: json['locationCapturedAt'] != null
          ? DateTime.tryParse(json['locationCapturedAt'] as String)
          : null,
      affectedPersonCount: json['affectedPersonCount'] as int?,
      urgency: json['urgency'] as String?,
      description: json['description'] as String? ?? '',
      contactNumber: json['contactNumber'] as String? ?? '',
      photoReference: json['photoReference'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      transmissionStatus: json['transmissionStatus'] as String? ?? 'Not sent',
      qrPayload: json['qrPayload'] as String?,
      verificationCode: json['verificationCode'] as String?,
      acknowledgedAt: json['acknowledgedAt'] != null
          ? DateTime.tryParse(json['acknowledgedAt'] as String)
          : null,
      demoBackupReferenceCode: json['demoBackupReferenceCode'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'localReferenceId': localReferenceId,
    if (serverRequestId != null) 'serverRequestId': serverRequestId,
    'emergencyCategory': emergencyCategory,
    'location': location,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (locationAccuracyMeters != null)
      'locationAccuracyMeters': locationAccuracyMeters,
    if (locationCapturedAt != null)
      'locationCapturedAt': locationCapturedAt?.toIso8601String(),
    'description': description,
    'contactNumber': contactNumber,
    if (photoReference != null) 'photoReference': photoReference,
    'createdAt': createdAt.toIso8601String(),
    'transmissionStatus': transmissionStatus,
    if (qrPayload != null) 'qrPayload': qrPayload,
    if (verificationCode != null) 'verificationCode': verificationCode,
    if (acknowledgedAt != null)
      'acknowledgedAt': acknowledgedAt?.toIso8601String(),
  };
}
