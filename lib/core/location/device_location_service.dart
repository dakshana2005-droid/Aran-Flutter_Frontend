import 'dart:async';

import 'package:geolocator/geolocator.dart';

enum LocationCaptureFailure {
  servicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unavailable,
}

class LocationCaptureException implements Exception {
  final LocationCaptureFailure failure;

  const LocationCaptureException(this.failure);
}

enum DeviceLocationSource { gps, lastKnown, manual, search }

class DeviceLocationSnapshot {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime capturedAt;
  final DeviceLocationSource source;
  final String? address;

  const DeviceLocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
    required this.source,
    this.address,
  });

  static bool isValidCoordinate({
    required double latitude,
    required double longitude,
  }) =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

class DeviceLocationService {
  final Future<bool> Function() _isLocationServiceEnabled;
  final Future<LocationPermission> Function() _checkPermission;
  final Future<LocationPermission> Function() _requestPermission;
  final Future<Position> Function(LocationSettings settings)
  _getCurrentPosition;
  final Future<Position?> Function() _getLastKnownPosition;

  DeviceLocationService({
    Future<bool> Function()? isLocationServiceEnabled,
    Future<LocationPermission> Function()? checkPermission,
    Future<LocationPermission> Function()? requestPermission,
    Future<Position> Function(LocationSettings settings)? getCurrentPosition,
    Future<Position?> Function()? getLastKnownPosition,
  }) : _isLocationServiceEnabled =
           isLocationServiceEnabled ?? Geolocator.isLocationServiceEnabled,
       _checkPermission = checkPermission ?? Geolocator.checkPermission,
       _requestPermission = requestPermission ?? Geolocator.requestPermission,
       _getCurrentPosition =
           getCurrentPosition ??
           ((settings) =>
               Geolocator.getCurrentPosition(locationSettings: settings)),
       _getLastKnownPosition =
           getLastKnownPosition ?? Geolocator.getLastKnownPosition;

  static bool isValidCoordinate({
    required double latitude,
    required double longitude,
  }) => DeviceLocationSnapshot.isValidCoordinate(
    latitude: latitude,
    longitude: longitude,
  );

  /// [accuracy] below high lets the phone answer from Wi-Fi / mobile
  /// networks when GPS cannot get a fix in time (indoors).
  Future<DeviceLocationSnapshot> getCurrent({
    Duration timeout = const Duration(seconds: 8),
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    if (!await _isLocationServiceEnabled()) {
      throw const LocationCaptureException(
        LocationCaptureFailure.servicesDisabled,
      );
    }

    var permission = await _checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationCaptureException(
        LocationCaptureFailure.permissionDeniedForever,
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const LocationCaptureException(
        LocationCaptureFailure.permissionDenied,
      );
    }

    try {
      // The web plugin hands the browser the limit in the wrong unit (1000x
      // too long), so the limit is also enforced here.
      final position = await _getCurrentPosition(
        LocationSettings(accuracy: accuracy, timeLimit: timeout),
      ).timeout(timeout);
      if (!isValidCoordinate(
        latitude: position.latitude,
        longitude: position.longitude,
      )) {
        throw const LocationCaptureException(
          LocationCaptureFailure.unavailable,
        );
      }
      return DeviceLocationSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy.isFinite && position.accuracy >= 0
            ? position.accuracy
            : null,
        capturedAt: position.timestamp,
        source: DeviceLocationSource.gps,
      );
    } on TimeoutException {
      throw const LocationCaptureException(LocationCaptureFailure.timeout);
    } on LocationCaptureException {
      rethrow;
    } catch (_) {
      throw const LocationCaptureException(LocationCaptureFailure.unavailable);
    }
  }

  /// GPS first; indoors GPS often cannot get a fix in time, so a timeout
  /// falls back to the network-based position and then the phone's last
  /// known one. Permission and disabled-service errors are reported as is.
  Future<DeviceLocationSnapshot> getBestEffort({
    Duration gpsTimeout = const Duration(seconds: 15),
    Duration networkTimeout = const Duration(seconds: 10),
  }) async {
    try {
      return await getCurrent(timeout: gpsTimeout);
    } on LocationCaptureException catch (error) {
      if (error.failure != LocationCaptureFailure.timeout &&
          error.failure != LocationCaptureFailure.unavailable) {
        rethrow;
      }
      try {
        return await getCurrent(
          timeout: networkTimeout,
          accuracy: LocationAccuracy.medium,
        );
      } catch (_) {
        DeviceLocationSnapshot? last;
        try {
          last = await getLastKnown();
        } catch (_) {
          last = null; // Not available on this platform.
        }
        if (last == null) rethrow;
        return last;
      }
    }
  }

  Future<DeviceLocationSnapshot?> getLastKnown() async {
    final position = await _getLastKnownPosition();
    if (position == null ||
        !isValidCoordinate(
          latitude: position.latitude,
          longitude: position.longitude,
        )) {
      return null;
    }
    return DeviceLocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy.isFinite && position.accuracy >= 0
          ? position.accuracy
          : null,
      capturedAt: position.timestamp,
      source: DeviceLocationSource.lastKnown,
    );
  }
}
