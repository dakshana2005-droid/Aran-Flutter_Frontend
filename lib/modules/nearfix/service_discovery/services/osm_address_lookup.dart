import 'package:dio/dio.dart';

/// Reverse geocoding straight from the app through OpenStreetMap Nominatim.
///
/// Used only when the ARAN backend cannot resolve the address (for example a
/// deployed backend that does not have `/service-discovery/reverse-geocode`
/// yet). Builds the same "street, area, town, district" label as the backend.
class OsmAddressLookup {
  OsmAddressLookup({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://nominatim.openstreetmap.org',
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6),
            ),
          );

  final Dio _dio;

  Future<String?> lookup(double latitude, double longitude) async {
    final response = await _dio.get<dynamic>(
      '/reverse',
      queryParameters: {
        'format': 'jsonv2',
        'lat': latitude,
        'lon': longitude,
        'zoom': 18,
        'addressdetails': 1,
        'accept-language': 'en',
      },
    );
    final data = response.data;
    return data is Map ? labelFrom(Map<String, dynamic>.from(data)) : null;
  }

  /// Finds a typed place in Sri Lanka ("Nallur, Jaffna") so the map can show
  /// it. One request per search the customer submits (Nominatim does not
  /// allow search-as-you-type). Null when nothing matches.
  Future<OsmPlace?> search(String query) async {
    final text = query.trim();
    if (text.length < 2) return null;
    final response = await _dio.get<dynamic>(
      '/search',
      queryParameters: {
        'format': 'jsonv2',
        'q': text,
        'countrycodes': 'lk',
        'limit': 1,
        'addressdetails': 1,
        'accept-language': 'en',
      },
    );
    final data = response.data;
    if (data is! List || data.isEmpty || data.first is! Map) return null;
    final first = Map<String, dynamic>.from(data.first as Map);
    final lat = double.tryParse('${first['lat']}');
    final lon = double.tryParse('${first['lon']}');
    if (lat == null || lon == null) return null;
    return OsmPlace(lat, lon, labelFrom(first));
  }

  /// "Deanstone Place, Bambalapitiya, Colombo" from a Nominatim response.
  static String? labelFrom(Map<String, dynamic> json) {
    final address = json['address'];
    if (address is! Map) return null;

    String? part(List<String> names) {
      for (final name in names) {
        final value = address[name];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    var district = part(const ['state_district', 'county']);
    if (district != null && district.toLowerCase().endsWith(' district')) {
      district = district.substring(0, district.length - ' district'.length);
      district = district.trim();
    }

    final parts = <String>[];
    void add(String? value) {
      if (value == null) return;
      if (parts.any((p) => p.toLowerCase() == value.toLowerCase())) return;
      parts.add(value);
    }

    add(part(const ['road', 'pedestrian', 'footway', 'amenity', 'building']));
    add(part(const ['neighbourhood', 'suburb', 'quarter', 'hamlet']));
    add(
      part(const ['city', 'town', 'village', 'municipality', 'city_district']),
    );
    add(district);

    if (parts.isEmpty) {
      final display = json['display_name'];
      if (display is! String || display.trim().isEmpty) return null;
      parts.addAll(
        display
            .split(',')
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .take(3),
      );
    }
    return parts.join(', ');
  }
}

/// A place found by [OsmAddressLookup.search].
class OsmPlace {
  const OsmPlace(this.latitude, this.longitude, this.label);

  final double latitude;
  final double longitude;

  /// "Nallur, Jaffna" style label, when Nominatim gave address details.
  final String? label;
}
