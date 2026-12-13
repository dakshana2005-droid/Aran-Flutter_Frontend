import '../../../rescuelink/volunteers/data/sri_lanka_ds_divisions.dart';

/// A typed customer location resolved to the district it is in.
class SriLankaPlace {
  const SriLankaPlace({
    required this.district,
    required this.latitude,
    required this.longitude,
  });

  final String district;
  final double latitude;
  final double longitude;
}

/// Resolves a manually typed location (a district, or a town that is a
/// Divisional Secretariat division) to its district's administrative centre.
///
/// The centres are exactly the ones the backend registers for a provider who
/// chose that district (`ProviderServiceAreaDefaults`), so a customer and a
/// provider in the same district meet at the same point. Text that names no
/// known place resolves to null: no location is ever invented.
class SriLankaPlaceResolver {
  const SriLankaPlaceResolver._();

  static const Map<String, ({double latitude, double longitude})>
  districtCentres = {
    'Ampara': (latitude: 7.2975, longitude: 81.6820),
    'Anuradhapura': (latitude: 8.3114, longitude: 80.4037),
    'Badulla': (latitude: 6.9934, longitude: 81.0550),
    'Batticaloa': (latitude: 7.7310, longitude: 81.6747),
    'Colombo': (latitude: 6.9271, longitude: 79.8612),
    'Galle': (latitude: 6.0535, longitude: 80.2210),
    'Gampaha': (latitude: 7.0873, longitude: 79.9990),
    'Hambantota': (latitude: 6.1241, longitude: 81.1185),
    'Jaffna': (latitude: 9.6615, longitude: 80.0255),
    'Kalutara': (latitude: 6.5854, longitude: 79.9607),
    'Kandy': (latitude: 7.2906, longitude: 80.6337),
    'Kegalle': (latitude: 7.2513, longitude: 80.3464),
    'Kilinochchi': (latitude: 9.3803, longitude: 80.3770),
    'Kurunegala': (latitude: 7.4863, longitude: 80.3647),
    'Mannar': (latitude: 8.9810, longitude: 79.9044),
    'Matale': (latitude: 7.4675, longitude: 80.6234),
    'Matara': (latitude: 5.9549, longitude: 80.5550),
    'Monaragala': (latitude: 6.8728, longitude: 81.3507),
    'Mullaitivu': (latitude: 9.2671, longitude: 80.8142),
    'Nuwara Eliya': (latitude: 6.9497, longitude: 80.7891),
    'Polonnaruwa': (latitude: 7.9403, longitude: 81.0188),
    'Puttalam': (latitude: 8.0362, longitude: 79.8283),
    'Ratnapura': (latitude: 6.6828, longitude: 80.3992),
    'Trincomalee': (latitude: 8.5874, longitude: 81.2152),
    'Vavuniya': (latitude: 8.7514, longitude: 80.4971),
  };

  /// Normalised place name -> district. District names come first so they win
  /// over a division of the same name elsewhere.
  static final Map<String, String> _places = _buildPlaces();

  static Map<String, String> _buildPlaces() {
    final places = <String, String>{};
    for (final district in districtCentres.keys) {
      places[_normalise(district)] = district;
    }
    kSriLankaDsDivisionsByDistrict.forEach((district, divisions) {
      if (!districtCentres.containsKey(district)) return;
      for (final division in divisions) {
        // "Seethawaka (Avissawella)" is known by either name.
        for (final name in division.split(RegExp(r'[()]'))) {
          final key = _normalise(name);
          if (key.isNotEmpty) places.putIfAbsent(key, () => district);
        }
        places.putIfAbsent(_normalise(division), () => district);
      }
    });
    return places;
  }

  static String _normalise(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  /// The place named last in [text] wins, as addresses run from the most
  /// specific part to the district ("Passara, Badulla"); "Colombo 03" is Colombo.
  static SriLankaPlace? resolve(String? text) {
    final normalised = _normalise(text ?? '');
    if (normalised.isEmpty) return null;
    final padded = ' $normalised ';
    String? best;
    var bestEnd = -1;
    var bestLength = 0;
    for (final entry in _places.entries) {
      final index = padded.lastIndexOf(' ${entry.key} ');
      if (index < 0) continue;
      final end = index + entry.key.length;
      if (end > bestEnd || (end == bestEnd && entry.key.length > bestLength)) {
        best = entry.value;
        bestEnd = end;
        bestLength = entry.key.length;
      }
    }
    if (best == null) return null;
    final centre = districtCentres[best]!;
    return SriLankaPlace(
      district: best,
      latitude: centre.latitude,
      longitude: centre.longitude,
    );
  }

  /// The address shown for typed text: the district is added when the text
  /// does not already end with it ("Bandarawela" -> "Bandarawela, Badulla").
  static String describe(String typed, SriLankaPlace place) {
    final trimmed = typed.trim();
    final parts = trimmed.split(',');
    if (_normalise(parts.last) == _normalise(place.district)) return trimmed;
    return '$trimmed, ${place.district}';
  }
}
