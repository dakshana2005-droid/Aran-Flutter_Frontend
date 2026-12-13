import 'package:aran/app/routes/app_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/repositories/nearfix_discovery_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _providerId = '562c3c67-3cfa-406c-ba1c-0fcc017fa3a5';

/// The public provider endpoints of the live backend for one approved
/// Vehicle Service provider.
class _Discovery implements NearFixDiscoveryApiRepository {
  _Discovery({
    this.serviceArea = 'Badulla',
    this.services = _services,
    this.status = 'Available',
  });

  /// The provider's live availability: Available, Busy or Offline.
  final String status;

  /// The registered district; null for a backend that does not return it.
  final String? serviceArea;
  final List<Map<String, dynamic>> services;

  static const _services = [
    {
      'serviceId': 'svc-battery',
      'name': 'Battery replacement',
      'fixedLabourChargeLkr': 2000,
      'labourPriceVersionId': 'v-battery',
    },
    {
      'serviceId': 'svc-minor',
      'name': 'Minor vehicle repair',
      'fixedLabourChargeLkr': 4000,
      'labourPriceVersionId': 'v-minor',
    },
  ];

  @override
  Future<Map<String, dynamic>> getProviderById(
    String providerId, {
    CancelToken? cancelToken,
  }) async => {
    'providerId': providerId,
    'displayName': 'Rashini',
    'verificationStatus': 'Verified',
    'categories': [
      {'categoryId': 'cat-vehicle', 'name': 'Vehicle Service'},
    ],
    'experienceYears': 5,
    'description': 'Vehicle repairs in Badulla.',
    'serviceArea': ?serviceArea,
  };

  @override
  Future<List<Map<String, dynamic>>> getProviderServices(
    String providerId, {
    CancelToken? cancelToken,
  }) async => [for (final s in services) Map<String, dynamic>.from(s)];

  @override
  Future<Map<String, dynamic>> getProviderAvailability(
    String providerId, {
    CancelToken? cancelToken,
  }) async => {'isAvailable': status == 'Available', 'status': status};

  @override
  Future<List<Map<String, dynamic>>> getProviderReviews(
    String providerId, {
    CancelToken? cancelToken,
  }) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<List<Object?>> _open(WidgetTester tester, _Discovery discovery) async {
  tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final requested = <Object?>[];
  final router = GoRouter(
    initialLocation: '/nearfix/providers/$_providerId',
    routes: [
      GoRoute(
        path: '/nearfix/providers/:id',
        builder: (context, state) =>
            ProviderProfileScreen(providerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/nearfix/services/details',
        builder: (context, state) {
          requested.add(state.extra);
          return const Scaffold(body: Text('Service Details'));
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nearFixDiscoveryApiRepositoryProvider.overrideWithValue(discovery),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return requested;
}

void main() {
  testWidgets(
    "shows the provider's registered district and registered services, never Colombo",
    (tester) async {
      await _open(tester, _Discovery());

      expect(find.text('Badulla, Sri Lanka'), findsOneWidget);
      expect(find.textContaining('Colombo'), findsNothing);
      expect(
        find.byKey(const ValueKey('service_tile_Battery replacement')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('service_tile_Minor vehicle repair')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a backend without the district shows it as unavailable, not Colombo',
    (tester) async {
      await _open(tester, _Discovery(serviceArea: null));

      expect(
        find.text('Registered service location is unavailable.'),
        findsOneWidget,
      );
      expect(find.textContaining('Colombo'), findsNothing);
    },
  );

  testWidgets('the customer books one of the provider services at a time', (
    tester,
  ) async {
    final requested = await _open(tester, _Discovery());
    final battery = find.byKey(
      const ValueKey('service_tile_Battery replacement'),
    );
    final minor = find.byKey(
      const ValueKey('service_tile_Minor vehicle repair'),
    );
    await tester.ensureVisible(minor);

    // Choosing another service replaces the first (one booking, one service).
    await tester.tap(minor);
    await tester.pumpAndSettle();
    await tester.tap(battery);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('request_service_button')));
    await tester.pumpAndSettle();

    expect(find.text('Service Details'), findsOneWidget);
    final extra = requested.single as Map;
    expect(extra['providerId'], _providerId);
    expect(extra['serviceNames'], ['Battery replacement']);
  });

  testWidgets('a provider without registered services cannot be booked', (
    tester,
  ) async {
    final requested = await _open(tester, _Discovery(services: const []));

    expect(
      find.text('This provider has not added any services yet.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('service_tile_others')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('request_service_button')));
    await tester.pump();
    expect(
      find.text('This provider has not added any services yet.'),
      findsNWidgets(2),
    );
    expect(requested, isEmpty);
  });

  testWidgets('an Offline provider is shown but cannot be booked', (
    tester,
  ) async {
    final requested = await _open(tester, _Discovery(status: 'Offline'));

    expect(find.text('Rashini'), findsWidgets);
    final battery = find.byKey(
      const ValueKey('service_tile_Battery replacement'),
    );
    await tester.ensureVisible(battery);
    await tester.tap(battery);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('request_service_button')));
    await tester.pump();

    expect(
      find.text(
        'This provider is not available right now. '
        'Please try again later or choose another provider.',
      ),
      findsOneWidget,
    );
    expect(requested, isEmpty);
  });
}
