import 'package:aran/core/location/open_location_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('full global Plus Code encodes and round-trips', () {
    final code = OpenLocationCode.encode(
      latitude: 47.365590,
      longitude: 8.524997,
    );

    expect(code.length, 11);
    final area = OpenLocationCode.decode(code);
    expect(area.latitudeHi > area.latitudeLo, isTrue);
    expect(area.longitudeHi > area.longitudeLo, isTrue);
  });

  test('invalid coordinates are rejected', () {
    expect(
      () => OpenLocationCode.encode(latitude: double.nan, longitude: 79),
      throwsA(isA<OpenLocationCodeException>()),
    );
  });

  test('invalid full-code format is rejected', () {
    expect(
      () => OpenLocationCode.decode('not-a-code'),
      throwsA(isA<OpenLocationCodeException>()),
    );
  });
}
