import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const permissions = RolePermissionService();

  group('RolePermissionService', () {
    test('denies commercial NearFix features for unauthenticated and guest states while preserving SOS and RescueLink public', () {
      const unauth = AuthSessionState.unauthenticated();
      const guest = AuthSessionState.guest();

      expect(permissions.canAccessAranHome(unauth), isFalse);
      expect(permissions.canAccessAranHome(guest), isTrue);

      expect(permissions.canAccessNearFixCustomer(unauth), isFalse);
      expect(permissions.canAccessNearFixCustomer(guest), isFalse);
      expect(permissions.canAccessNearFixProvider(unauth), isFalse);
      expect(permissions.canAccessNearFixProvider(guest), isFalse);

      expect(permissions.canAccessRescueLinkPublic(unauth), isTrue);
      expect(permissions.canAccessRescueLinkPublic(guest), isTrue);
      expect(permissions.canAccessEmergencySos(unauth), isTrue);
      expect(permissions.canAccessEmergencySos(guest), isTrue);
    });

    test('enforces normal_user, service_provider, donor, volunteer, and rejects unknown roles', () {
      const normalUser = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'u-1',
        roles: [AranRoles.normalUser],
      );
      expect(permissions.canAccessNearFixCustomer(normalUser), isTrue);
      expect(permissions.canAccessNearFixProvider(normalUser), isFalse);
      expect(permissions.canAccessRescueLinkDonor(normalUser), isFalse);

      const multiRole = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'u-2',
        roles: [AranRoles.normalUser, AranRoles.serviceProvider, AranRoles.volunteer],
      );
      expect(permissions.canAccessNearFixCustomer(multiRole), isTrue);
      expect(permissions.canAccessNearFixProvider(multiRole), isTrue);
      expect(permissions.canAccessRescueLinkVolunteer(multiRole), isTrue);
      expect(permissions.canAccessRescueLinkDonor(multiRole), isFalse);

      const unknownRole = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'u-3',
        roles: ['super_hacker'],
      );
      expect(permissions.canAccessNearFixCustomer(unknownRole), isFalse);
      expect(permissions.canAccessNearFixProvider(unknownRole), isFalse);
      expect(permissions.isAdmin(unknownRole), isFalse);
    });

    test('admin role does not automatically grant NearFix provider or customer mobile features', () {
      const adminOnly = AuthSessionState(
        status: AuthStatus.authenticated,
        userId: 'admin-1',
        roles: [AranRoles.admin],
      );

      expect(permissions.isAdmin(adminOnly), isTrue);
      expect(permissions.canAccessNearFixCustomer(adminOnly), isFalse);
      expect(permissions.canAccessNearFixProvider(adminOnly), isFalse);
      expect(permissions.canAccessRescueLinkDonor(adminOnly), isFalse);
    });
  });
}
