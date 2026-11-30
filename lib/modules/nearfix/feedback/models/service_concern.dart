import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

enum ServiceConcernType {
  incomplete('Incomplete work'),
  quality('Poor service quality'),
  safety('Safety concern'),
  payment('Dispute over payment'),
  other('Other issue');

  const ServiceConcernType(this.label);
  final String label;
}

enum ServiceConcernStatus { savedLocally }

enum ConcernPhotoError implements Exception { tooLarge, invalid }

class ConcernPhoto {
  ConcernPhoto._(this.bytes);

  static const maximumCount = 5;
  static const maximumBytes = 5 * 1024 * 1024;

  /// Re-encoded thumbnail-sized image without original filenames or EXIF data.
  final Uint8List bytes;

  static Future<ConcernPhoto> fromFile(XFile file) async {
    if (await file.length() > maximumBytes) throw ConcernPhotoError.tooLarge;
    final bytes = await file.readAsBytes();
    if (bytes.length > maximumBytes) throw ConcernPhotoError.tooLarge;
    final name = file.name.toLowerCase();
    final jpg =
        (name.endsWith('.jpg') || name.endsWith('.jpeg')) &&
        bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
    const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    final png =
        name.endsWith('.png') &&
        bytes.length >= signature.length &&
        listEquals(bytes.sublist(0, signature.length), signature);
    if (!jpg && !png) throw ConcernPhotoError.invalid;

    try {
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(bytes),
        getTargetSize: (width, height) {
          final scale = math.min(1.0, 1024 / math.max(width, height));
          return ui.TargetImageSize(
            width: math.max(1, (width * scale).round()),
            height: math.max(1, (height * scale).round()),
          );
        },
      );
      try {
        final frame = await codec.getNextFrame();
        try {
          final data = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data != null && data.lengthInBytes <= maximumBytes) {
            return ConcernPhoto._(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
          }
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      throw ConcernPhotoError.invalid;
    }
    throw ConcernPhotoError.invalid;
  }
}

class ServiceConcern {
  ServiceConcern({
    required this.id,
    required this.bookingId,
    required this.customerId,
    required this.providerId,
    required this.type,
    required this.description,
    required Iterable<ConcernPhoto> photos,
    required this.createdAt,
  }) : photos = List.unmodifiable(photos);

  final String id;
  final String bookingId;
  final String customerId;
  final String providerId;
  final ServiceConcernType type;
  final String description;
  final List<ConcernPhoto> photos;
  final DateTime createdAt;
  final status = ServiceConcernStatus.savedLocally;
}
