import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/home/repositories/nearfix_provider_api_repository.dart';
import 'package:aran/modules/nearfix/home/screens/my_services_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/repositories/nearfix_discovery_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The signed-in provider's own endpoints: who they are, and the services
/// they register or remove (by service ID).
class _ProviderApi implements NearFixProviderApiRepository {
  _ProviderApi(this.discovery, {this.failRegister = false});

  final _Discovery discovery;
  final bool failRegister;
  final List<String> registered = [];
  final List<String> deleted = [];

  @override
  Future<Map<String, dynamic>> getMyServiceCoverage({
    CancelToken? cancelToken,
  }) async => {
    'providerId': 'p1',
    'serviceRadiusKm': 30,
    'serviceArea': 'Badulla',
  };

  @override
  Future<List<Map<String, dynamic>>> getMyServices({
    CancelToken? cancelToken,
  }) async {
    if (!discovery.offersDefaults) throw Exception('404 on an older backend');
    return discovery.chosenServices();
  }

  @override
  Future<void> registerMyService(
    String serviceId, {
    CancelToken? cancelToken,
  }) async {
    if (failRegister) throw Exception('backend unavailable');
    registered.add(serviceId);
    discovery.providerServiceIds.add(serviceId);
  }

  @override
  Future<void> deleteMyService(
    String serviceId, {
    CancelToken? cancelToken,
  }) async {
    deleted.add(serviceId);
    discovery.providerServiceIds.remove(serviceId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The public catalog: an approved provider of Vehicle Service, and the
/// catalog services of each category.
class _Discovery implements NearFixDiscoveryApiRepository {
  _Discovery({Set<String>? providerServiceIds, this.offersDefaults = true})
    : providerServiceIds = providerServiceIds ?? {};

  /// The services the provider chose in My Services.
  final Set<String> providerServiceIds;

  /// The current backend: a provider who has not chosen yet is offered every
  /// bookable service of their approved category, and GET me/services lists
  /// only their own choice. An older backend lists only chosen services.
  final bool offersDefaults;

  static const _bookableDefaults = {'svc-battery', 'svc-minor'};

  List<Map<String, dynamic>> _services(Set<String> ids) => [
    for (final services in _catalog.values)
      for (final service in services)
        if (ids.contains(service['serviceId']))
          Map<String, dynamic>.from(service),
  ];

  List<Map<String, dynamic>> chosenServices() => _services(providerServiceIds);
  final List<String> requestedCategories = [];

  static const _catalog = {
    'cat-vehicle': [
      {
        'serviceId': 'svc-battery',
        'name': 'Battery replacement',
        'isActive': true,
      },
      {
        'serviceId': 'svc-minor',
        'name': 'Minor vehicle repair',
        'isActive': true,
      },
      {
        'serviceId': 'svc-retired',
        'name': 'Retired vehicle service',
        'isActive': false,
      },
    ],
    'cat-plumbing': [
      {'serviceId': 'svc-pipe', 'name': 'Pipe leak repair', 'isActive': true},
    ],
  };

  @override
  Future<Map<String, dynamic>> getProviderById(
    String providerId, {
    CancelToken? cancelToken,
  }) async => {
    'providerId': providerId,
    'displayName': 'Rashini',
    'categories': [
      {'categoryId': 'cat-vehicle', 'name': 'Vehicle Service'},
    ],
    'experienceYears': 5,
    'description': 'Vehicle repairs in Badulla.',
  };

  @override
  Future<List<Map<String, dynamic>>> getProviderServices(
    String providerId, {
    CancelToken? cancelToken,
  }) async => _services(
    offersDefaults && providerServiceIds.isEmpty
        ? _bookableDefaults
        : providerServiceIds,
  );

  @override
  Future<List<Map<String, dynamic>>> getServicesInCategory(
    String categoryId, {
    CancelToken? cancelToken,
  }) async {
    requestedCategories.add(categoryId);
    return [
      for (final service in _catalog[categoryId] ?? const [])
        Map<String, dynamic>.from(service),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<List<bool?>> _open(
  WidgetTester tester,
  _Discovery discovery,
  _ProviderApi providerApi,
) async {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final results = <bool?>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nearFixDiscoveryApiRepositoryProvider.overrideWithValue(discovery),
        nearFixProviderApiRepositoryProvider.overrideWithValue(providerApi),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const MyServicesScreen(providerId: 'p1'),
                  ),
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
  return results;
}

Future<void> _save(WidgetTester tester) async {
  final save = find.byKey(const Key('btn_save_services'));
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'on an older backend lists only the active services of the approved category, none chosen',
    (tester) async {
      final discovery = _Discovery(offersDefaults: false);
      final api = _ProviderApi(discovery);
      await _open(tester, discovery, api);

      expect(discovery.requestedCategories, ['cat-vehicle']);
      expect(
        find.byKey(const ValueKey('my_service_svc-battery')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('my_service_svc-minor')),
        findsOneWidget,
      );
      expect(find.text('Battery replacement'), findsOneWidget);
      expect(find.text('Minor vehicle repair'), findsOneWidget);
      // Not the inactive service, another category's service or the demo rows.
      expect(find.text('Retired vehicle service'), findsNothing);
      expect(find.text('Pipe leak repair'), findsNothing);
      expect(find.text('Plumbing'), findsNothing);
      expect(find.byIcon(Icons.check_rounded), findsNothing);

      // Nothing is registered on the provider's behalf.
      await _save(tester);
      expect(find.text('Please select at least one service.'), findsOneWidget);
      expect(api.registered, isEmpty);
      expect(api.deleted, isEmpty);
    },
  );

  testWidgets(
    'saves the chosen services by service ID and removes the unchosen one',
    (tester) async {
      final discovery = _Discovery(providerServiceIds: {'svc-minor'});
      final api = _ProviderApi(discovery);
      final results = await _open(tester, discovery, api);

      // The service already registered on the backend is shown as chosen.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('my_service_svc-battery')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('my_service_svc-minor')));
      await tester.pump();
      expect(api.registered, isEmpty, reason: 'nothing is sent before Save');

      await _save(tester);
      expect(api.registered, ['svc-battery']);
      expect(api.deleted, ['svc-minor']);
      expect(discovery.providerServiceIds, {'svc-battery'});
      expect(results, [true]);
    },
  );

  testWidgets(
    'before choosing, the services customers can book are preselected and saving keeps them as the choice',
    (tester) async {
      final discovery = _Discovery();
      final api = _ProviderApi(discovery);
      final results = await _open(tester, discovery, api);

      // Customers already see both bookable services; nothing is registered.
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
      expect(discovery.providerServiceIds, isEmpty);

      // The provider drops one: only the kept one is registered as their choice.
      await tester.tap(find.byKey(const ValueKey('my_service_svc-minor')));
      await tester.pump();
      await _save(tester);
      expect(api.registered, ['svc-battery']);
      expect(api.deleted, isEmpty);
      expect(discovery.providerServiceIds, {'svc-battery'});
      expect(results, [true]);
    },
  );

  testWidgets('a failed save keeps the screen open and says so', (
    tester,
  ) async {
    final discovery = _Discovery();
    final api = _ProviderApi(discovery, failRegister: true);
    final results = await _open(tester, discovery, api);

    await _save(tester);

    expect(
      find.text('Unable to save your services. Please try again.'),
      findsOneWidget,
    );
    expect(results, isEmpty);
    expect(discovery.providerServiceIds, isEmpty);
  });
}
