import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/home/repositories/nearfix_provider_api_repository.dart';
import 'package:aran/modules/nearfix/home/screens/service_area_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The provider's coverage as the backend returns it: `serviceArea` is the
/// registered district (null when none is registered).
class _CoverageApi implements NearFixProviderApiRepository {
  _CoverageApi(this.serviceArea, {this.legacy = false, this.failGet = false});

  String? serviceArea;
  int radius = 30;

  /// A backend deployed before districts existed: no `serviceArea` field.
  final bool legacy;
  final bool failGet;
  final List<(int?, String?)> saved = [];

  @override
  Future<Map<String, dynamic>> getMyServiceCoverage({
    CancelToken? cancelToken,
  }) async {
    if (failGet) throw Exception('coverage unavailable');
    return {
      'providerId': 'p1',
      'serviceRadiusKm': radius,
      if (!legacy) 'serviceArea': serviceArea,
    };
  }

  @override
  Future<Map<String, dynamic>> setMyServiceCoverage(
    int? serviceRadiusKm, {
    String? serviceArea,
    CancelToken? cancelToken,
  }) async {
    saved.add((serviceRadiusKm, serviceArea));
    if (serviceArea != null) this.serviceArea = serviceArea;
    return {
      'providerId': 'p1',
      'serviceRadiusKm': serviceRadiusKm,
      'serviceArea': this.serviceArea,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _open(WidgetTester tester, _CoverageApi api) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [nearFixProviderApiRepositoryProvider.overrideWithValue(api)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => const ServiceAreaScreen(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the district registered on the backend, not Colombo', (
    tester,
  ) async {
    await _open(tester, _CoverageApi('Badulla'));
    expect(
      find.text('Registered Location: Badulla, Sri Lanka'),
      findsOneWidget,
    );
    expect(find.textContaining('Colombo'), findsNothing);
    expect(find.text('30 km'), findsOneWidget);
  });

  testWidgets('a provider corrects their district and saves it with the radius', (
    tester,
  ) async {
    final api = _CoverageApi('Colombo');
    await _open(tester, api);
    expect(
      find.text('Registered Location: Colombo, Sri Lanka'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('service_district_change')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('service_district_Badulla')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('service_district_Badulla')));
    await tester.pumpAndSettle();
    expect(
      find.text('Registered Location: Badulla, Sri Lanka'),
      findsOneWidget,
    );
    // Nothing is sent until the provider saves.
    expect(api.saved, isEmpty);

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(api.saved, [(30, 'Badulla')]);
    expect(find.byType(ServiceAreaScreen), findsNothing);
  });

  testWidgets('saving only the radius does not send a district', (
    tester,
  ) async {
    final api = _CoverageApi('Badulla');
    await _open(tester, api);
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(api.saved, [(30, null)]);
  });

  testWidgets('a provider without a registered district is asked to choose one', (
    tester,
  ) async {
    await _open(tester, _CoverageApi(null));
    expect(
      find.text('Registered service location is unavailable.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('service_district_change')), findsOneWidget);
    expect(find.textContaining('Colombo'), findsNothing);
  });

  testWidgets('an older backend without districts offers no district change', (
    tester,
  ) async {
    final api = _CoverageApi(null, legacy: true);
    await _open(tester, api);
    expect(
      find.text('Registered service location is unavailable.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('service_district_change')), findsNothing);
    expect(find.text('30 km'), findsOneWidget);
    expect(find.textContaining('Colombo'), findsNothing);
  });

  testWidgets('no district change is offered when coverage cannot be read', (
    tester,
  ) async {
    await _open(tester, _CoverageApi('Badulla', failGet: true));
    expect(find.byKey(const Key('service_district_change')), findsNothing);
    expect(find.textContaining('Colombo'), findsNothing);
  });
}
