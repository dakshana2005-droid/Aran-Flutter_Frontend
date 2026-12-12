import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/home/screens/aran_sos_emergency_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopBackend implements SecureStorageBackend {
  @override
  Future<void> delete({required String key}) async {}

  @override
  Future<String?> read({required String key}) async => null;

  @override
  Future<void> write({required String key, required String value}) async {}
}

AuthSessionService _sessionWith(AuthSessionState state) {
  return AuthSessionService(
    secureStorage: SecureStorageService(
      backend: _NoopBackend(),
      isWebOverride: true,
    ),
    initialState: state,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('GoRouter Route Guards', () {
    test('evaluateRouteGuard protects NearFix, Provider, and authenticated Home routes without loops', () {
      const permissions = RolePermissionService();
      const unauth = AuthSessionState.unauthenticated();
      const restoring = AuthSessionState(status: AuthStatus.restoringSession);
      const guest = AuthSessionState.guest();
      const customer = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'u-1',
        roles: [AranRoles.normalUser],
      );
      const provider = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'u-2',
        roles: [AranRoles.normalUser, AranRoles.serviceProvider],
      );

      // Unauthenticated & restoring cannot access protected routes.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.aranHome,
          uri: Uri.parse(AppRoutes.aranHome),
          sessionState: unauth,
          permissions: permissions,
        ),
        AppRoutes.login,
      );
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.nearfixHome,
          uri: Uri.parse(AppRoutes.nearfixHome),
          sessionState: restoring,
          permissions: permissions,
        ),
        AppRoutes.login,
      );

      // Guests may view NearFix home (read-only) but not book or pay.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.nearfixHome,
          uri: Uri.parse('${AppRoutes.nearfixHome}?guest=true'),
          sessionState: guest,
          permissions: permissions,
        ),
        isNull,
      );
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.myBookings,
          uri: Uri.parse('${AppRoutes.myBookings}?guest=true'),
          sessionState: guest,
          permissions: permissions,
        ),
        AppRoutes.login,
      );
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.nearfixProviderDashboard,
          uri: Uri.parse('${AppRoutes.nearfixProviderDashboard}?guest=true'),
          sessionState: guest,
          permissions: permissions,
        ),
        AppRoutes.login,
      );

      // Authenticated normal_user cannot access provider dashboard -> /home.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.nearfixProviderDashboard,
          uri: Uri.parse(AppRoutes.nearfixProviderDashboard),
          sessionState: customer,
          permissions: permissions,
        ),
        AppRoutes.aranHome,
      );

      // Authenticated service_provider can access provider dashboard.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.nearfixProviderDashboard,
          uri: Uri.parse(AppRoutes.nearfixProviderDashboard),
          sessionState: provider,
          permissions: permissions,
        ),
        isNull,
      );

      // Login itself never redirects -> no loop.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.login,
          uri: Uri.parse(AppRoutes.login),
          sessionState: unauth,
          permissions: permissions,
        ),
        isNull,
      );

      // SOS and RescueLink public routes are never blocked, even while restoring.
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.aranSos,
          uri: Uri.parse(AppRoutes.aranSos),
          sessionState: restoring,
          permissions: permissions,
        ),
        isNull,
      );
      expect(
        evaluateRouteGuard(
          matchedPath: AppRoutes.rescueLinkHome,
          uri: Uri.parse(AppRoutes.rescueLinkHome),
          sessionState: unauth,
          permissions: permissions,
        ),
        isNull,
      );
    });

    testWidgets(
      'unauthenticated deep link to /nearfix/home redirects to LoginScreen',
      (tester) async {
        final session = _sessionWith(const AuthSessionState.unauthenticated());
        final router = createRouter(
          initialLocation: AppRoutes.nearfixHome,
          authSessionService: session,
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(NearfixHomeScreen), findsNothing);
      },
    );

    testWidgets(
      'authenticated normal_user accesses /nearfix/home but is redirected from provider dashboard',
      (tester) async {
        final session = _sessionWith(
          const AuthSessionState(
            status: AuthStatus.authenticated,
            userId: 'u-1',
            roles: [AranRoles.normalUser],
          ),
        );
        final router = createRouter(
          initialLocation: AppRoutes.nearfixHome,
          authSessionService: session,
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.byType(NearfixHomeScreen), findsOneWidget);

        router.go(AppRoutes.nearfixProviderDashboard);
        await tester.pumpAndSettle();
        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.byType(ProviderDashboardScreen), findsNothing);

        // Session expiry / logout redirects back to LoginScreen automatically.
        await session.logout();
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'guest access works on /home?guest=true, RescueLink, and Emergency SOS without login',
      (tester) async {
        final session = _sessionWith(const AuthSessionState.guest());
        final router = createRouter(
          initialLocation: '${AppRoutes.aranHome}?guest=true',
          authSessionService: session,
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.byType(AranHomeScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('rescuelink_card_button')));
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(
          router
              .routerDelegate
              .currentConfiguration
              .uri
              .queryParameters['guest'],
          'true',
        );

        router.go(AppRoutes.aranSos);
        await tester.pumpAndSettle();
        expect(find.byType(AranSosEmergencyScreen), findsOneWidget);
      },
    );
  });
}
