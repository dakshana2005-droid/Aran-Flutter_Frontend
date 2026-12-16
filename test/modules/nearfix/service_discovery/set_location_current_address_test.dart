import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/core/location/device_location_service.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/services/osm_address_lookup.dart';

DeviceLocationService _gpsAt(double lat, double lng) => DeviceLocationService(
  isLocationServiceEnabled: () async => true,
  checkPermission: () async => LocationPermission.whileInUse,
  getCurrentPosition: (_) async => Position(
    longitude: lng,
    latitude: lat,
    timestamp: DateTime(2026, 12, 15),
    accuracy: 5.0,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
  ),
);

Future<void> _tapArrow(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: screen));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.navigation_rounded));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Location arrow shows the address where the customer stands', (
    tester,
  ) async {
    double? askedLat;
    double? askedLng;
    await _tapArrow(
      tester,
      SetLocationScreen(
        selectedCategory: 'Electrical',
        locationService: _gpsAt(6.9064, 79.8530),
        addressLookup: (lat, lng) async {
          askedLat = lat;
          askedLng = lng;
          return 'Deanstone Place, Bambalapitiya, Colombo';
        },
      ),
    );

    expect(askedLat, 6.9064);
    expect(askedLng, 79.8530);
    expect(
      find.text('Deanstone Place, Bambalapitiya, Colombo'),
      findsNWidgets(2), // search field + CURRENT LOCATION card
    );
    expect(find.text('Current GPS location'), findsNothing);
  });

  testWidgets('Falls back to the nearest known area when lookup fails', (
    tester,
  ) async {
    await _tapArrow(
      tester,
      SetLocationScreen(
        selectedCategory: 'Electrical',
        locationService: _gpsAt(6.9064, 79.8530),
        addressLookup: (_, _) async => throw Exception('offline'),
      ),
    );

    expect(find.textContaining('Near Colombo 03'), findsNWidgets(2));
    expect(find.text('Current GPS location'), findsNothing);
  });

  testWidgets('Tapping the map sets that spot and its address', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    double? askedLat;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SetLocationScreen(
          selectedCategory: 'Electrical',
          addressLookup: (lat, lng) async {
            askedLat = lat;
            return 'Point Pedro Road, Nallur, Jaffna';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapAt(
      tester.getBottomLeft(find.byKey(const ValueKey('set_location_live_map'))) +
          const Offset(60, -60),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(askedLat, isNotNull);
    expect(
      find.text('Point Pedro Road, Nallur, Jaffna'),
      findsNWidgets(2),
    );
  });

  testWidgets('Typing a place moves the map there without pressing search', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final searched = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SetLocationScreen(
          selectedCategory: 'Electrical',
          placeSearch: (query) async {
            searched.add(query);
            return const OsmPlace(9.6744, 80.0294, 'Nallur, Jaffna');
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Nallur Kovil');
    await tester.pump(const Duration(milliseconds: 300));
    expect(searched, isEmpty); // still typing
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(searched, ['Nallur Kovil']);
    expect(find.text('Nallur, Jaffna'), findsOneWidget);
  });
}
