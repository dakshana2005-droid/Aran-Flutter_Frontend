import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

/// Strongly-typed data model representing a prepared SOS emergency request in RescueLink LK.
class RescueRequestModel {
  /// Unique local reference identifier (e.g., 'RL-DEMO-4829').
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

  /// Number of people affected (optional).
  final int? affectedPersonCount;

  /// Urgency level (e.g., 'Critical', 'High', 'Medium', 'Low', or null if unprovided).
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

  /// Current transmission status (e.g., 'Not sent', 'Pending', 'Received').
  final String transmissionStatus;

  /// 4-digit demo backup verification code (e.g., '4829').
  final String demoBackupReferenceCode;

  const RescueRequestModel({
    required this.localReferenceId,
    this.serverRequestId,
    required this.emergencyCategory,
    required this.location,
    this.latitude,
    this.longitude,
    this.affectedPersonCount,
    this.urgency,
    required this.description,
    required this.contactNumber,
    this.photoBytes,
    this.photoReference,
    required this.createdAt,
    this.transmissionStatus = 'Not sent',
    required this.demoBackupReferenceCode,
  });

  /// True if an image is attached.
  bool get hasPhoto => (photoBytes != null && photoBytes!.isNotEmpty) || (photoReference != null && photoReference!.isNotEmpty);

  /// Returns masked contact number with +94 country code for privacy (e.g. +94 7X XXX XX89).
  String get formattedContactNumber {
    final cleaned = contactNumber.replaceAll(RegExp(r'\D'), '');
    if (cleaned.isEmpty) {
      return 'Not provided';
    }
    // If standard 9 digits starting with 7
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

  /// Non-sensitive demonstration QR code payload.
  String toQrPayload() {
    final payload = <String, dynamic>{
      'DEMO_MODE': true,
      'ref': localReferenceId,
      'category': emergencyCategory,
      'location': location.trim(),
      'contact': formattedContactNumber,
      'status': 'NOT_SENT',
      'createdAt': createdAt.toIso8601String(),
      'backupCode': demoBackupReferenceCode,
    };
    return jsonEncode(payload);
  }

  RescueRequestModel copyWith({
    String? localReferenceId,
    String? serverRequestId,
    String? emergencyCategory,
    String? location,
    double? latitude,
    double? longitude,
    int? affectedPersonCount,
    String? urgency,
    String? description,
    String? contactNumber,
    Uint8List? photoBytes,
    String? photoReference,
    DateTime? createdAt,
    String? transmissionStatus,
    String? demoBackupReferenceCode,
  }) {
    return RescueRequestModel(
      localReferenceId: localReferenceId ?? this.localReferenceId,
      serverRequestId: serverRequestId ?? this.serverRequestId,
      emergencyCategory: emergencyCategory ?? this.emergencyCategory,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      affectedPersonCount: affectedPersonCount ?? this.affectedPersonCount,
      urgency: urgency ?? this.urgency,
      description: description ?? this.description,
      contactNumber: contactNumber ?? this.contactNumber,
      photoBytes: photoBytes ?? this.photoBytes,
      photoReference: photoReference ?? this.photoReference,
      createdAt: createdAt ?? this.createdAt,
      transmissionStatus: transmissionStatus ?? this.transmissionStatus,
      demoBackupReferenceCode: demoBackupReferenceCode ?? this.demoBackupReferenceCode,
    );
  }
}
