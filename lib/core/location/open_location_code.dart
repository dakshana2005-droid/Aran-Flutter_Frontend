class OpenLocationCodeException implements Exception {
  final String message;

  const OpenLocationCodeException(this.message);

  @override
  String toString() => message;
}

class OpenLocationCodeArea {
  final double latitudeLo;
  final double longitudeLo;
  final double latitudeHi;
  final double longitudeHi;

  const OpenLocationCodeArea({
    required this.latitudeLo,
    required this.longitudeLo,
    required this.latitudeHi,
    required this.longitudeHi,
  });

  bool contains(double latitude, double longitude) =>
      latitude >= latitudeLo &&
      latitude < latitudeHi &&
      longitude >= longitudeLo &&
      longitude < longitudeHi;
}

class OpenLocationCode {
  static const String alphabet = '23456789CFGHJMPQRVWX';
  static const int codeLength = 10;
  static const double latitudeMax = 90.0;
  static const double longitudeMax = 180.0;
  static const double initialResolution = 20.0;
  static const double gridRows = 5.0;
  static const double gridColumns = 4.0;

  static bool isValidCoordinate({
    required double latitude,
    required double longitude,
  }) =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -latitudeMax &&
      latitude <= latitudeMax &&
      longitude >= -longitudeMax &&
      longitude <= longitudeMax;

  static String encode({required double latitude, required double longitude}) {
    if (!isValidCoordinate(latitude: latitude, longitude: longitude)) {
      throw const OpenLocationCodeException(
        'Latitude and longitude must be valid finite coordinates.',
      );
    }

    var lat = latitude;
    var lon = longitude;
    if (lat == latitudeMax) lat = 89.999999;

    lat += latitudeMax;
    lon += longitudeMax;

    final code = StringBuffer();
    const resolutions = [20.0, 1.0, 0.05, 0.0025];

    for (var pair = 0; pair < 4; pair++) {
      final resolution = resolutions[pair];
      final latDigit = (lat / resolution).floor();
      final lonDigit = (lon / resolution).floor();
      code.write(alphabet[latDigit]);
      code.write(alphabet[lonDigit]);

      lat -= latDigit * resolution;
      lon -= lonDigit * resolution;
    }

    if (code.length == 8) code.write('+');

    var latResolution = 0.000125;
    var lonResolution = 0.000125;

    for (var grid = 0; grid < 2; grid++) {
      final latDigit = (lat / latResolution).floor().clamp(0, 4).toInt();
      final lonDigit = (lon / lonResolution).floor().clamp(0, 3).toInt();
      code.write(alphabet[latDigit * gridColumns.toInt() + lonDigit]);
      lat -= latDigit * latResolution;
      lon -= lonDigit * lonResolution;
      latResolution /= gridRows;
      lonResolution /= gridColumns;
    }

    return code.toString();
  }

  static OpenLocationCodeArea decode(String code) {
    final normalized = code
        .toUpperCase()
        .replaceAll('+', '+')
        .replaceAll(' ', '');
    if (normalized.length != codeLength + 1 || normalized[8] != '+') {
      throw const OpenLocationCodeException(
        'A full 10-character Open Location Code is required.',
      );
    }

    var latLo = -latitudeMax;
    var lonLo = -longitudeMax;
    const resolutions = [20.0, 1.0, 0.05, 0.0025];

    for (var pair = 0; pair < 4; pair++) {
      final pairResolution = resolutions[pair];
      final latIndex = alphabet.indexOf(normalized[pair * 2]);
      final lonIndex = alphabet.indexOf(normalized[pair * 2 + 1]);
      if (latIndex < 0 || lonIndex < 0) {
        throw const OpenLocationCodeException(
          'The Plus Code contains an invalid character.',
        );
      }
      latLo += latIndex * pairResolution;
      lonLo += lonIndex * pairResolution;
    }

    var latResolution = 0.0025 / gridRows;
    var lonResolution = 0.0025 / gridColumns;
    for (var grid = 0; grid < 2; grid++) {
      final gridIndex = alphabet.indexOf(normalized[9 + grid]);
      if (gridIndex < 0) {
        throw const OpenLocationCodeException(
          'The Plus Code contains an invalid grid character.',
        );
      }
      final latDigit = gridIndex ~/ gridColumns.toInt();
      final lonDigit = gridIndex % gridColumns.toInt();
      latLo += latDigit * latResolution;
      lonLo += lonDigit * lonResolution;
      latResolution /= gridRows;
      lonResolution /= gridColumns;
    }
    return OpenLocationCodeArea(
      latitudeLo: latLo,
      longitudeLo: lonLo,
      latitudeHi: latLo + latResolution,
      longitudeHi: lonLo + lonResolution,
    );
  }
}
