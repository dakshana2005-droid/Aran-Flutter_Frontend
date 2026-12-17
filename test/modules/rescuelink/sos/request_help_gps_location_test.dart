import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:aran/core/location/device_location_service.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_help_screen.dart';

Position _position(double lat, double lng) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: DateTime(2026, 12, 17),
  accuracy: 12,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

DeviceLocationService _service({
  bool enabled = true,
  LocationPermission permission = LocationPermission.whileInUse,
  Position? position,
}) => DeviceLocationService(
  isLocationServiceEnabled: () async => enabled,
  checkPermission: () async => permission,
  requestPermission: () async => permission,
  getCurrentPosition: (_) async => position ?? _position(9.6615, 80.0255),
  getLastKnownPosition: () async => null,
);

Future<void> _pump(
  WidgetTester tester,
  DeviceLocationService service,
  Future<String?> Function(double, double) lookup,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: RequestHelpScreen(locationService: service, addressLookup: lookup),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapGps(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('request-help-gps-button'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

TextField _locationField(WidgetTester tester) => tester.widget<TextField>(
  find.ancestor(
    of: find.byKey(const ValueKey('request-help-gps-button')),
    matching: find.byType(TextField),
  ),
);

void main() {
  testWidgets('GPS button fills the location with the looked-up address', (
    tester,
  ) async {
    double? lookedUpLat;
    await _pump(tester, _service(), (lat, lng) async {
      lookedUpLat = lat;
      return 'Nallur, Jaffna';
    });

    await _tapGps(tester);

    expect(lookedUpLat, 9.6615);
    expect(_locationField(tester).controller!.text, 'Nallur, Jaffna');
    expect(find.textContaining('GPS is not connected'), findsNothing);
    expect(find.text('GPS Location detected'), findsOneWidget);
  });

  testWidgets('GPS button falls back to coordinates when lookup fails', (
    tester,
  ) async {
    await _pump(
      tester,
      _service(position: _position(6.9271, 79.8612)),
      (_, _) async => throw Exception('offline'),
    );

    await _tapGps(tester);

    expect(_locationField(tester).controller!.text, '6.92710, 79.86120');
  });

  testWidgets('GPS button explains when location services are off', (
    tester,
  ) async {
    await _pump(tester, _service(enabled: false), (_, _) async => 'unused');

    await _tapGps(tester);

    expect(_locationField(tester).controller!.text, isEmpty);
    expect(
      find.textContaining('Location services are turned off'),
      findsOneWidget,
    );
  });

  testWidgets('GPS button explains when permission is denied', (tester) async {
    await _pump(
      tester,
      _service(permission: LocationPermission.denied),
      (_, _) async => 'unused',
    );

    await _tapGps(tester);

    expect(_locationField(tester).controller!.text, isEmpty);
    expect(
      find.textContaining('Location permission is needed'),
      findsOneWidget,
    );
  });
}
