import 'package:aran/core/location/device_location_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeviceLocationService coordinate validation', () {
    test('accepts valid Sri Lankan and zero coordinates', () {
      expect(
        DeviceLocationService.isValidCoordinate(
          latitude: 6.9271,
          longitude: 79.8612,
        ),
        isTrue,
      );
      expect(
        DeviceLocationService.isValidCoordinate(latitude: 0, longitude: 0),
        isTrue,
      );
    });

    test('rejects invalid, missing and non-finite coordinates', () {
      expect(
        DeviceLocationService.isValidCoordinate(latitude: 91, longitude: 80),
        isFalse,
      );
      expect(
        DeviceLocationService.isValidCoordinate(latitude: 9, longitude: -181),
        isFalse,
      );
      expect(
        DeviceLocationService.isValidCoordinate(
          latitude: double.nan,
          longitude: 80,
        ),
        isFalse,
      );
    });
  });
}
