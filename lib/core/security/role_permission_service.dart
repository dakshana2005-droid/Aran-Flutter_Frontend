import '../../modules/aran/authentication/models/auth_models.dart';

/// Canonical backend role codes returned in ARAN JWTs and login responses.
class AranRoles {
  AranRoles._();

  static const String normalUser = 'normal_user';
  static const String serviceProvider = 'service_provider';
  static const String donor = 'donor';
  static const String volunteer = 'volunteer';
  static const String admin = 'admin';

  static const Set<String> knownRoles = {
    normalUser,
    serviceProvider,
    donor,
    volunteer,
    admin,
  };
}

/// Evaluates client-side navigation and presentation permissions strictly from
/// server-confirmed [AuthSessionState] roles.
///
/// Never trusts registration form drafts, route query parameters, or local
/// application approval flags. Authoritative access control remains enforced
/// by the backend.
class RolePermissionService {
  const RolePermissionService();

  bool hasRole(AuthSessionState state, String roleCode) {
    if (!state.isAuthenticated) return false;
    return state.roles.contains(roleCode);
  }

  bool hasAnyRole(AuthSessionState state, Iterable<String> roleCodes) {
    if (!state.isAuthenticated) return false;
    for (final code in roleCodes) {
      if (state.roles.contains(code)) {
        return true;
      }
    }
    return false;
  }

  /// ARAN Home requires either a verified authenticated session or explicit
  /// Guest mode.
  bool canAccessAranHome(AuthSessionState state) =>
      state.isAuthenticated || state.isGuest;

  /// Public RescueLink disaster preparedness and humanitarian assistance remain
  /// accessible without authentication or guest quotas.
  bool canAccessRescueLinkPublic(AuthSessionState state) => true;

  /// Emergency SOS is never restricted by registration or guest quotas.
  bool canAccessEmergencySos(AuthSessionState state) => true;

  /// NearFix commercial customer workflows require an authenticated session
  /// with `normal_user` or `service_provider` role (never guest or unknown role).
  bool canAccessNearFixCustomer(AuthSessionState state) => hasAnyRole(
    state,
    const [AranRoles.normalUser, AranRoles.serviceProvider],
  );

  /// NearFix provider dashboard requires an authenticated session whose
  /// server-confirmed roles include `service_provider` (issued only when active
  /// and identity-verified on the backend).
  bool canAccessNearFixProvider(AuthSessionState state) =>
      hasRole(state, AranRoles.serviceProvider);

  /// RescueLink donor-specific operations require the `donor` role.
  bool canAccessRescueLinkDonor(AuthSessionState state) =>
      hasRole(state, AranRoles.donor);

  /// RescueLink volunteer-specific operations require the `volunteer` role.
  bool canAccessRescueLinkVolunteer(AuthSessionState state) =>
      hasRole(state, AranRoles.volunteer);

  /// Admin role check (kept separate from mobile customer/provider features).
  bool isAdmin(AuthSessionState state) => hasRole(state, AranRoles.admin);
}
