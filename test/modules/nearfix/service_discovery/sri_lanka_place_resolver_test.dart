import 'package:aran/modules/aran/onboarding/models/provider_profile_draft.dart';
import 'package:aran/modules/nearfix/service_discovery/services/sri_lanka_place_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('covers exactly the districts a provider can register in', () {
    expect(
      SriLankaPlaceResolver.districtCentres.keys.toList(),
      ProviderServiceCatalog.sriLankaDistricts,
    );
  });

  test('a district resolves to the centre the backend registers for it', () {
    final badulla = SriLankaPlaceResolver.resolve('Badulla')!;
    expect(badulla.district, 'Badulla');
    expect(badulla.latitude, 6.9934);
    expect(badulla.longitude, 81.0550);
    expect(SriLankaPlaceResolver.resolve('  nuwara   ELIYA ')!.district,
        'Nuwara Eliya');
  });

  test('a town resolves to its district', () {
    expect(SriLankaPlaceResolver.resolve('Bandarawela')!.district, 'Badulla');
    expect(SriLankaPlaceResolver.resolve('Ella')!.district, 'Badulla');
    expect(SriLankaPlaceResolver.resolve('Avissawella')!.district, 'Colombo');
    expect(SriLankaPlaceResolver.resolve('Kandy Road, Colombo')!.district,
        'Colombo');
    expect(SriLankaPlaceResolver.resolve('Colombo 03')!.district, 'Colombo');
    expect(SriLankaPlaceResolver.resolve('Colombo 07, Sri Lanka')!.district,
        'Colombo');
  });

  test('unknown or empty text resolves to nothing', () {
    expect(SriLankaPlaceResolver.resolve('Atlantis'), isNull);
    expect(SriLankaPlaceResolver.resolve(''), isNull);
    expect(SriLankaPlaceResolver.resolve(null), isNull);
    expect(SriLankaPlaceResolver.resolve('Current GPS location'), isNull);
  });

  test('describe adds the district only when it is not already named', () {
    final badulla = SriLankaPlaceResolver.resolve('Badulla')!;
    expect(SriLankaPlaceResolver.describe('Badulla', badulla), 'Badulla');
    expect(SriLankaPlaceResolver.describe('Bandarawela', badulla),
        'Bandarawela, Badulla');
    expect(SriLankaPlaceResolver.describe('Passara, Badulla', badulla),
        'Passara, Badulla');
  });
}
