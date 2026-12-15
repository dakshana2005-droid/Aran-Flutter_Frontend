import 'dart:math' as math;

/// Builds a readable label for a booking's customer location from the
/// coordinates the backend already shares with the assigned provider.
///
/// The lookup is offline (a fixed list of Sri Lankan areas), so the customer's
/// position is never sent to a third-party geocoding service.
class CustomerAreaLabel {
  CustomerAreaLabel._();

  static const String fallback = 'Customer location';

  /// Areas farther than this from every known place show only coordinates.
  static const double _maxNearKm = 15;

  static const List<(String, double, double)> _areas = [
    ('Colombo 01', 6.9344, 79.8428),
    ('Colombo 02', 6.9195, 79.8503),
    ('Colombo 03', 6.9064, 79.8530),
    ('Colombo 04', 6.8940, 79.8560),
    ('Colombo 05', 6.8868, 79.8660),
    ('Colombo 06', 6.8740, 79.8605),
    ('Colombo 07', 6.9106, 79.8648),
    ('Colombo 08', 6.9180, 79.8770),
    ('Colombo 09', 6.9360, 79.8780),
    ('Colombo 10', 6.9270, 79.8650),
    ('Colombo 11', 6.9390, 79.8520),
    ('Colombo 12', 6.9420, 79.8600),
    ('Colombo 13', 6.9480, 79.8640),
    ('Colombo 14', 6.9530, 79.8770),
    ('Colombo 15', 6.9650, 79.8680),
    ('Dehiwala', 6.8510, 79.8650),
    ('Mount Lavinia', 6.8390, 79.8630),
    ('Nugegoda', 6.8720, 79.8890),
    ('Kotte', 6.8900, 79.9020),
    ('Maharagama', 6.8480, 79.9260),
    ('Moratuwa', 6.7730, 79.8820),
    ('Kaduwela', 6.9330, 79.9840),
    ('Wattala', 6.9900, 79.8920),
    ('Negombo', 7.2083, 79.8358),
    ('Gampaha', 7.0917, 79.9997),
    ('Kalutara', 6.5854, 79.9607),
    ('Panadura', 6.7130, 79.9070),
    ('Kandy', 7.2906, 80.6337),
    ('Matale', 7.4675, 80.6234),
    ('Nuwara Eliya', 6.9497, 80.7891),
    ('Galle', 6.0535, 80.2210),
    ('Matara', 5.9549, 80.5550),
    ('Hambantota', 6.1241, 81.1185),
    ('Jaffna', 9.6615, 80.0255),
    ('Nallur', 9.6740, 80.0290),
    ('Chavakachcheri', 9.6560, 80.1600),
    ('Point Pedro', 9.8167, 80.2333),
    ('Kilinochchi', 9.3803, 80.3770),
    ('Mullaitivu', 9.2671, 80.8142),
    ('Mannar', 8.9810, 79.9044),
    ('Vavuniya', 8.7514, 80.4971),
    ('Trincomalee', 8.5874, 81.2152),
    ('Batticaloa', 7.7310, 81.6747),
    ('Ampara', 7.2975, 81.6820),
    ('Anuradhapura', 8.3114, 80.4037),
    ('Polonnaruwa', 7.9403, 81.0188),
    ('Kurunegala', 7.4818, 80.3609),
    ('Puttalam', 8.0362, 79.8283),
    ('Badulla', 6.9934, 81.0550),
    ('Monaragala', 6.8728, 81.3507),
    ('Ratnapura', 6.6828, 80.3992),
    ('Kegalle', 7.2513, 80.3464),
  ];

  /// "Near Colombo 07 (6.9106, 79.8648)", or [fallback] without coordinates.
  static String describe(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) return fallback;
    final coords =
        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    String? nearest;
    var best = double.infinity;
    for (final (name, lat, lng) in _areas) {
      final km = _distanceKm(latitude, longitude, lat, lng);
      if (km < best) {
        best = km;
        nearest = name;
      }
    }
    return nearest != null && best <= _maxNearKm
        ? 'Near $nearest ($coords)'
        : 'GPS location ($coords)';
  }

  static double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * earthKm * math.asin(math.sqrt(a));
  }
}
