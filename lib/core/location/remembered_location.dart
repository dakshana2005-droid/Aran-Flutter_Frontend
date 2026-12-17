/// The point behind the last location the customer chose from the device
/// position, the map or a place search, kept for this app session.
///
/// Screens pass the chosen location on as address text; without this the
/// next screen would turn "Bambalapitiya, Colombo" back into the district
/// centre and lose the real point.
class RememberedLocation {
  RememberedLocation._();

  static String? _address;
  static double? _latitude;
  static double? _longitude;

  static void remember(String address, double latitude, double longitude) {
    final key = _key(address);
    if (key.isEmpty) return;
    _address = key;
    _latitude = latitude;
    _longitude = longitude;
  }

  /// The point for [address] when it is the location remembered last.
  static ({double latitude, double longitude})? pointFor(String? address) {
    final lat = _latitude;
    final lng = _longitude;
    if (address == null || lat == null || lng == null) return null;
    return _key(address) == _address ? (latitude: lat, longitude: lng) : null;
  }

  static void clear() {
    _address = null;
    _latitude = null;
    _longitude = null;
  }

  // "Nallur, Jaffna, Sri Lanka" and "Nallur, Jaffna" are the same place.
  static String _key(String address) {
    var text = address.trim().toLowerCase();
    if (text.endsWith(', sri lanka')) {
      text = text.substring(0, text.length - ', sri lanka'.length).trim();
    }
    return text;
  }
}
