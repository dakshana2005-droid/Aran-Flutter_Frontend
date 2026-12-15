import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/nearfix/service_discovery/services/osm_address_lookup.dart';

void main() {
  test('builds street, area, town label and drops repeated district', () {
    expect(
      OsmAddressLookup.labelFrom({
        'address': {
          'road': 'Deanstone Place',
          'suburb': 'Bambalapitiya',
          'city': 'Colombo',
          'state_district': 'Colombo District',
        },
      }),
      'Deanstone Place, Bambalapitiya, Colombo',
    );
  });

  test('adds the district when it differs from the town', () {
    expect(
      OsmAddressLookup.labelFrom({
        'address': {
          'hamlet': 'Dematagoda',
          'city': 'Kolonnawa',
          'state_district': 'Colombo District',
        },
      }),
      'Dematagoda, Kolonnawa, Colombo',
    );
  });

  test('returns null without an address', () {
    expect(OsmAddressLookup.labelFrom({}), isNull);
  });
}
