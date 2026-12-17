import '../../modules/nearfix/provider_application/provider_application_screen.dart';
import '../../modules/nearfix/bookings/screens/customer_booking_workflow_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/security/auth_session_service.dart';
import '../../core/security/role_permission_service.dart';
import '../../core/storage/secure_storage_service.dart';
import '../config/app_config.dart';
import '../../modules/aran/authentication/models/auth_models.dart';
import '../../modules/aran/authentication/repositories/auth_repository.dart';
import '../../modules/aran/authentication/repositories/guest_repository.dart';
import '../../modules/aran/role_management/repositories/role_application_api_repository.dart';
import '../../modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import '../../modules/nearfix/notifications/repositories/notification_api_repository.dart';
import '../../modules/nearfix/provider_application/provider_application_repository.dart';
import '../../modules/aran/authentication/models/registration_draft.dart';
import '../../modules/aran/authentication/models/registration_models.dart';
import '../../modules/aran/authentication/screens/create_account_screen.dart';
import '../../modules/aran/authentication/screens/forgot_password_otp_screen.dart';
import '../../modules/aran/authentication/screens/forgot_password_screen.dart';
import '../../modules/aran/authentication/screens/login_screen.dart';
import '../../modules/aran/authentication/screens/account_success_screen.dart';
import '../../modules/aran/authentication/screens/password_reset_success_screen.dart';
import '../../modules/aran/authentication/screens/provider_approval_success_screen.dart';
import '../../modules/aran/authentication/screens/registration_otp_screen.dart';
import '../../modules/aran/authentication/screens/reset_password_screen.dart';
import '../../modules/aran/authentication/screens/role_selection_screen.dart';
import '../../modules/aran/authentication/screens/terms_privacy_screen.dart';
import '../../modules/aran/authentication/screens/verification_pending_screen.dart';
import '../../modules/aran/authentication/services/password_recovery_service.dart';
import '../../modules/aran/authentication/services/provider_registration_flow.dart';
import '../../modules/aran/home/screens/aran_home_screen.dart';
import '../../modules/aran/home/screens/aran_sos_emergency_screen.dart';
import '../../modules/aran/onboarding/models/provider_profile_draft.dart';
import '../../modules/aran/onboarding/screens/service_provider_profile_screen.dart';
import '../../modules/aran/onboarding/screens/welcome_screen.dart';

import '../../modules/nearfix/bookings/models/booking_model.dart';
import '../../modules/nearfix/bookings/repositories/booking_repository.dart';
import '../../modules/nearfix/bookings/repositories/nearfix_booking_api_repository.dart';
import '../../modules/nearfix/bookings/screens/booking_confirmation_screen.dart';
import '../../modules/nearfix/bookings/screens/booking_summary_screen.dart';
import '../../modules/nearfix/bookings/screens/cancellation_details_screen.dart';
import '../../modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import '../../modules/nearfix/bookings/screens/customer_chats_screen.dart';
import '../../modules/nearfix/bookings/screens/my_bookings_screen.dart';
import '../../modules/nearfix/bookings/screens/service_completion_screen.dart';
import '../../modules/nearfix/bookings/models/customer_chat.dart';
import '../../modules/nearfix/feedback/screens/report_service_concern_screen.dart';
import '../../modules/nearfix/feedback/screens/booking_review_screens.dart';
import '../../modules/nearfix/feedback/screens/customer_reviews_screen.dart';
import '../../modules/nearfix/home/repositories/nearfix_provider_api_repository.dart';
import '../../modules/nearfix/home/screens/nearfix_home_screen.dart';
import '../../modules/nearfix/home/screens/provider_dashboard_screen.dart';
import '../../modules/nearfix/notifications/models/customer_notification.dart';
import '../../modules/nearfix/notifications/screens/customer_notifications_screen.dart';
import '../../modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart';
import '../../modules/nearfix/quotations/repositories/nearfix_quotation_api_repository.dart';
import '../../modules/nearfix/payments/screens/online_payment_screen.dart';
import '../../modules/nearfix/providers/screens/provider_profile_screen.dart';
import '../../modules/nearfix/providers/screens/service_details_screen.dart';
import '../../modules/nearfix/service_discovery/repositories/nearfix_discovery_api_repository.dart';
import '../../modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import '../../modules/nearfix/service_discovery/screens/set_location_screen.dart';
import '../../modules/nearfix/service_discovery/services/osm_address_lookup.dart';
import '../../modules/nearfix/service_discovery/screens/top_professionals_screen.dart';
import '../../modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import '../../modules/rescuelink/sos/screens/request_help_screen.dart';
import '../../modules/rescuelink/sos/repositories/rescue_sos_api_repository.dart';
import '../../modules/rescuelink/relief/repositories/relief_request_api_repository.dart';
import '../../modules/rescuelink/shelters/repositories/rescue_shelters_api_repository.dart';
import '../../modules/rescuelink/disaster_info/repositories/disaster_information_api_repository.dart';
import '../../modules/rescuelink/home/repositories/emergency_contact_api_repository.dart';
import '../../modules/rescuelink/donations/pickup_credential_api_repository.dart';

/// Central route paths for the application.
class AppRoutes {
  AppRoutes._();

  static const String welcome = '/';
  static const String login = '/login';
  static const String phoneLogin = '/phone-login';
  static const String otpVerification = '/otp-verification';
  static const String register = '/register';
  static const String registrationOtp = '/register/otp-verification';
  static const String roleSelection = '/register/role-selection';
  static const String accountSuccess = '/register/success';
  static const String verificationPending = '/register/verification-pending';
  static const String providerApprovalSuccess =
      '/register/verification-approved';
  static const String termsPrivacy = '/register/terms-privacy';
  static const String providerProfileOnboarding =
      '/onboarding/provider-profile';
  static const String nearfixHomePreview = '/debug/nearfix/home-preview';
  static const String aranHome = '/home';
  static const String aranSos = '/aran/sos';
  static const String rescueLinkHome = '/rescuelink/home';
  static const String rescueLinkSos = '/rescuelink/sos';
  static const String nearfixProviderDashboard = '/nearfix/provider/dashboard';
  static const String createAccount = '/create-account';
  static const String forgotPassword = '/forgot-password';
  static const String forgotPasswordVerify = '/forgot-password/verify';
  static const String forgotPasswordReset = '/forgot-password/reset';
  static const String forgotPasswordSuccess = '/forgot-password/success';

  // NearFix module routes
  static const String nearfixHome = '/nearfix/home';
  static const String notifications = '/nearfix/notifications';
  static const String chooseService = '/nearfix/services/choose';
  static const String setLocation = '/nearfix/location/set';
  static const String topProfessionals = '/nearfix/providers/top';
  static const String providerProfile = '/nearfix/providers/:id';
  static const String providerReviews = '/nearfix/providers/:id/reviews';
  static const String serviceDetails = '/nearfix/services/details';
  static const String bookingConfirmation = '/nearfix/bookings/confirmation';
  static const String bookingSummary = '/nearfix/bookings/summary';
  static const String bookingChat = '/nearfix/bookings/chat';
  static const String chats = '/nearfix/chats';
  static const String onlinePayment = '/nearfix/payments/online';
  static const String serviceCompletion = '/nearfix/bookings/completion';
  static const String cashOnDeliveryBill = '/nearfix/bookings/bill';
  static const String cancellationDetails =
      '/nearfix/bookings/cancellation-details';
  static const String myBookings = '/nearfix/bookings';
}

class _ProviderDashboardGate extends ConsumerStatefulWidget {
  const _ProviderDashboardGate();
  @override
  ConsumerState<_ProviderDashboardGate> createState() =>
      _ProviderDashboardGateState();
}

class _ProviderDashboardGateState
    extends ConsumerState<_ProviderDashboardGate> {
  late final Future<bool> _access = ref
      .read(roleApplicationApiRepositoryProvider)
      .getProviderStatus()
      .then((status) => status.providerAccessEnabled);

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _access,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.data == true) return const ProviderDashboardScreen();
      return const VerificationPendingScreen(
        isGenuineVerification: true,
        isEmailVerified: true,
      );
    },
  );
}

/// Application routing table using GoRouter.
class AppRouter {
  AppRouter._();

  static const String initialRoute = AppRoutes.welcome;

  static final GoRouter router = createRouter();
}

/// Application configuration provider.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

/// Secure credential storage provider.
final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

/// Role and permission evaluator provider.
final rolePermissionServiceProvider = Provider<RolePermissionService>((ref) {
  return const RolePermissionService();
});

/// Shared observable authentication session service provider.
///
/// Wires [ApiClient] and [AuthRepository] cleanly without circular
/// initialization dependencies and disposes listeners on teardown.
final authSessionServiceProvider = Provider<AuthSessionService>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  final service = AuthSessionService(secureStorage: storage);
  ref.onDispose(service.dispose);
  return service;
});

/// Shared Dio API client provider wired to [authSessionServiceProvider].
final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final sessionService = ref.watch(authSessionServiceProvider);
  return ApiClient(
    config: config,
    accessTokenProvider: sessionService.getValidAccessToken,
    onRefreshToken: sessionService.refreshSession,
    onSessionInvalidated: sessionService.handleSessionInvalidated,
  );
});

/// Authentication repository provider bound to [apiClientProvider] and attached
/// to [authSessionServiceProvider].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final sessionService = ref.watch(authSessionServiceProvider);
  final repository = AuthRepository(apiClient: apiClient);
  sessionService.attachRepository(repository);
  return repository;
});

/// Password recovery service provider bound to [apiClientProvider].
final passwordRecoveryServiceProvider = Provider<PasswordRecoveryService>((
  ref,
) {
  final apiClient = ref.watch(apiClientProvider);
  return ApiPasswordRecoveryService(apiClient: apiClient);
});

/// Guest repository provider bound to [apiClientProvider].
final guestRepositoryProvider = Provider<GuestRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return GuestRepository(apiClient: apiClient);
});

/// Guest session coordinator provider for optional backend guest tracking.
final guestSessionCoordinatorProvider = Provider<GuestSessionCoordinator>((
  ref,
) {
  final repo = ref.watch(guestRepositoryProvider);
  final coordinator = GuestSessionCoordinator(
    repository: repo,
    secureStorage: ref.watch(secureStorageServiceProvider),
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final rescueSosApiRepositoryProvider = Provider<RescueSosApiRepository>((ref) {
  return RescueSosApiRepository(ref.watch(apiClientProvider));
});

final reliefRequestApiRepositoryProvider = Provider<ReliefRequestApiRepository>(
  (ref) {
    return ReliefRequestApiRepository(ref.watch(apiClientProvider));
  },
);

final emergencyContactApiRepositoryProvider =
    Provider<EmergencyContactApiRepository>((ref) {
      return EmergencyContactApiRepository(ref.watch(apiClientProvider));
    });

final pickupCredentialApiRepositoryProvider =
    Provider<PickupCredentialApiRepository>((ref) {
      return PickupCredentialApiRepository(ref.watch(apiClientProvider));
    });

final rescueSheltersApiRepositoryProvider =
    Provider<RescueSheltersApiRepository>((ref) {
      return RescueSheltersApiRepository(ref.watch(apiClientProvider));
    });

final disasterInformationApiRepositoryProvider =
    Provider<DisasterInformationApiRepository>((ref) {
      return DisasterInformationApiRepository(ref.watch(apiClientProvider));
    });

/// Notification API repository provider bound to [apiClientProvider].
final notificationApiRepositoryProvider = Provider<NotificationApiRepository>((
  ref,
) {
  final apiClient = ref.watch(apiClientProvider);
  final repo = NotificationApiRepository(apiClient: apiClient);
  final notifications = CustomerNotificationRepository.instance;
  notifications.attachApiRepository(repo);
  final session = ref.watch(authSessionServiceProvider);
  var userId = session.state.isAuthenticated ? session.state.userId : null;
  void onSessionChanged() {
    final next = session.state.isAuthenticated ? session.state.userId : null;
    if (next != userId) {
      userId = next;
      notifications.clearBackendSession();
    }
  }

  session.addListener(onSessionChanged);
  ref.onDispose(() => session.removeListener(onSessionChanged));
  return repo;
});

/// Role application API repository provider bound to [apiClientProvider].
final roleApplicationApiRepositoryProvider =
    Provider<RoleApplicationApiRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      final repo = RoleApplicationApiRepository(apiClient: apiClient);
      ProviderApplicationRepository.instance.attachApiRepository(repo);
      return repo;
    });

final providerRegistrationFlowProvider = Provider<ProviderRegistrationFlow>((
  ref,
) {
  return ProviderRegistrationFlow();
});

/// NearFix service discovery & provider lookup API repository provider.
final nearFixDiscoveryApiRepositoryProvider =
    Provider<NearFixDiscoveryApiRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NearFixDiscoveryApiRepository(apiClient: apiClient);
    });

/// NearFix customer booking, job, payment & review API repository provider.
final nearFixBookingApiRepositoryProvider =
    Provider<NearFixBookingApiRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NearFixBookingApiRepository(apiClient: apiClient);
    });

/// NearFix provider operations API repository provider.
final nearFixProviderApiRepositoryProvider =
    Provider<NearFixProviderApiRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NearFixProviderApiRepository(apiClient: apiClient);
    });

/// NearFix itemized quotation API repository provider.
final nearFixQuotationApiRepositoryProvider =
    Provider<NearFixQuotationApiRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return NearFixQuotationApiRepository(apiClient: apiClient);
    });

/// Riverpod provider delivering the application's GoRouter configuration.
final appRouterProvider = Provider<GoRouter>((ref) {
  final sessionService = ref.watch(authSessionServiceProvider);
  final permissionService = ref.watch(rolePermissionServiceProvider);
  final passwordRecoveryService = ref.watch(passwordRecoveryServiceProvider);
  // Ensure repository & API client are initialized and attached to sessionService.
  ref.watch(authRepositoryProvider);
  ref.watch(notificationApiRepositoryProvider);
  ref.watch(roleApplicationApiRepositoryProvider);

  final router = createRouter(
    authSessionService: sessionService,
    rolePermissionService: permissionService,
    passwordRecoveryService: passwordRecoveryService,
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Evaluates route access against the current [AuthSessionState] and
/// [RolePermissionService], returning a redirect path or `null` if permitted.
String? evaluateRouteGuard({
  required String matchedPath,
  required Uri uri,
  required AuthSessionState sessionState,
  required RolePermissionService permissions,
}) {
  // Public, auth, onboarding, and humanitarian/SOS routes are always accessible.
  if (_isPublicOrAuthPath(matchedPath) ||
      _isHumanitarianOrSosPath(matchedPath)) {
    return null;
  }

  // Debug preview route remains strictly gated by kDebugMode in its builder.
  if (matchedPath == AppRoutes.nearfixHomePreview) {
    return null;
  }

  // ARAN Home: requires authenticated session OR explicit Guest mode (including
  // existing LoginScreen guest entry `?guest=true` when not authenticated).
  if (matchedPath == AppRoutes.aranHome) {
    final isGuestParam = uri.queryParameters['guest'] == 'true';
    if (permissions.canAccessAranHome(sessionState) ||
        (!sessionState.isAuthenticated && isGuestParam)) {
      return null;
    }
    return AppRoutes.login;
  }

  // Provider Dashboard: requires authenticated session with server-confirmed
  // `service_provider` role.
  if (matchedPath == AppRoutes.nearfixProviderDashboard) {
    if (!sessionState.isAuthenticated) {
      return AppRoutes.login;
    }
    if (!permissions.canAccessNearFixProvider(sessionState)) {
      return AppRoutes.aranHome;
    }
    return null;
  }

  // All NearFix commercial customer, booking, payment, and application routes
  // require an authenticated session with customer/provider role; `?guest=true`
  // cannot bypass this guard.
  if (_isNearFixProtectedPath(matchedPath)) {
    // Guests may view NearFix (home, services, providers) but not book, pay or chat.
    final isGuest = sessionState.isGuest ||
        (!sessionState.isAuthenticated && uri.queryParameters['guest'] == 'true');
    if (isGuest && _isNearFixGuestBrowsePath(matchedPath)) {
      return null;
    }
    if (!permissions.canAccessNearFixCustomer(sessionState)) {
      return AppRoutes.login;
    }
    return null;
  }

  return null;
}

bool _isPublicOrAuthPath(String path) {
  return path == AppRoutes.welcome ||
      path == AppRoutes.login ||
      path == AppRoutes.phoneLogin ||
      path == AppRoutes.otpVerification ||
      path == AppRoutes.register ||
      path == AppRoutes.registrationOtp ||
      path == AppRoutes.roleSelection ||
      path == AppRoutes.accountSuccess ||
      path == AppRoutes.verificationPending ||
      path == AppRoutes.providerApprovalSuccess ||
      path == AppRoutes.termsPrivacy ||
      path == AppRoutes.providerProfileOnboarding ||
      path == AppRoutes.createAccount ||
      path == AppRoutes.forgotPassword ||
      path == AppRoutes.forgotPasswordVerify ||
      path == AppRoutes.forgotPasswordReset ||
      path == AppRoutes.forgotPasswordSuccess;
}

/// Sign-in / sign-up pages a signed-in user reaches only by going back.
bool isSignInEntryPath(String path) {
  return path == AppRoutes.welcome ||
      path == AppRoutes.login ||
      path == AppRoutes.phoneLogin ||
      path == AppRoutes.otpVerification ||
      path == AppRoutes.register ||
      path == AppRoutes.registrationOtp ||
      path == AppRoutes.roleSelection ||
      path == AppRoutes.accountSuccess ||
      path == AppRoutes.createAccount;
}

bool _isHumanitarianOrSosPath(String path) {
  return path == AppRoutes.aranSos ||
      path == AppRoutes.rescueLinkHome ||
      path == AppRoutes.rescueLinkSos;
}

/// Read-only NearFix pages a guest may open.
bool _isNearFixGuestBrowsePath(String path) {
  return path == AppRoutes.nearfixHome ||
      path == AppRoutes.chooseService ||
      path == AppRoutes.setLocation ||
      path == AppRoutes.topProfessionals ||
      path == AppRoutes.serviceDetails ||
      path.startsWith('/nearfix/providers/');
}

bool _isNearFixProtectedPath(String path) {
  return path == providerApplicationPath || path.startsWith('/nearfix/');
}

/// Creates a GoRouter instance for ARAN with route guards bound to
/// [authSessionService] and [rolePermissionService].
GoRouter createRouter({
  String initialLocation = AppRoutes.welcome,
  AuthSessionService? authSessionService,
  RolePermissionService? rolePermissionService,
  PasswordRecoveryService? passwordRecoveryService,
}) {
  final effectiveSession =
      authSessionService ??
      AuthSessionService(
        secureStorage: SecureStorageService(),
        initialState: const AuthSessionState.unauthenticated(),
      );
  final effectivePermissions =
      rolePermissionService ?? const RolePermissionService();
  final effectiveRecoveryService =
      passwordRecoveryService ?? const PendingPasswordRecoveryService();

  GoRouter? router;
  // Page the user was on when the app started while a saved session was still
  // being restored (e.g. a browser refresh). They wait on the login page and
  // return to it once the session is restored.
  String? resumeAfterRestore;
  router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: effectiveSession,
    redirect: (context, state) {
      final current = effectiveSession.state;
      final guard = evaluateRouteGuard(
        matchedPath: state.uri.path,
        uri: state.uri,
        sessionState: current,
        permissions: effectivePermissions,
      );
      final restoring = current.isInitializing || current.isRestoring;
      if (guard == AppRoutes.login && restoring) {
        resumeAfterRestore = state.uri.toString();
      }
      if (guard != null) return guard;
      if (!restoring && resumeAfterRestore != null) {
        final resume = resumeAfterRestore!;
        resumeAfterRestore = null;
        if (current.isAuthenticated && state.uri.path == AppRoutes.login) {
          return resume;
        }
      }
      // Web: browser back from ARAN Home to a sign-in page keeps the user on
      // Home and asks whether to log out instead of silently leaving.
      final session = effectiveSession.state;
      final from = router?.routerDelegate.currentConfiguration.uri.path;
      if (kIsWeb &&
          session.isAuthenticated &&
          !session.isGuest &&
          from == AppRoutes.aranHome &&
          isSignInEntryPath(state.uri.path)) {
        AranHomeScreen.requestLogoutPrompt();
        return AppRoutes.aranHome;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.phoneLogin,
        name: 'phone-login',
        redirect: (context, state) => AppRoutes.login,
      ),
      GoRoute(
        path: AppRoutes.otpVerification,
        name: 'otp-verification',
        redirect: (context, state) => AppRoutes.login,
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) {
          final draft = state.extra is RegistrationDraft
              ? state.extra as RegistrationDraft
              : null;
          return CreateAccountScreen(initialDraft: draft);
        },
      ),
      GoRoute(
        path: AppRoutes.registrationOtp,
        name: 'registration-otp',
        builder: (context, state) {
          final regContext = state.extra is RegistrationContext
              ? state.extra as RegistrationContext
              : null;
          final draft = state.extra is RegistrationDraft
              ? state.extra as RegistrationDraft
              : null;
          return RegistrationOtpScreen(
            registrationContext: regContext,
            draft: draft,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roleSelection,
        name: 'role-selection',
        builder: (context, state) {
          final draft = state.extra is RegistrationDraft
              ? state.extra as RegistrationDraft
              : RegistrationDraft(
                  fullName: '',
                  phoneNumber:
                      state.uri.queryParameters['phone'] ?? '+94 77 123 4567',
                  password: '',
                  agreedToTerms: true,
                );
          final isVerified = state.uri.queryParameters['verified'] == 'true';
          return RoleSelectionScreen(draft: draft, isVerified: isVerified);
        },
      ),
      GoRoute(
        path: AppRoutes.accountSuccess,
        name: 'account-success',
        builder: (context, state) {
          final regContext = state.extra is RegistrationContext
              ? state.extra as RegistrationContext
              : null;
          final draft = state.extra is RegistrationDraft
              ? (state.extra as RegistrationDraft).sanitized()
              : null;
          return AccountSuccessScreen(
            registrationContext: regContext,
            draft: draft,
            isGenuineCreation: regContext != null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.verificationPending,
        name: 'verification-pending',
        builder: (context, state) {
          final draft = state.extra is RegistrationDraft
              ? state.extra as RegistrationDraft
              : null;
          return VerificationPendingScreen(
            draft: draft,
            isGenuineVerification: state.extra == true,
            isEmailVerified: state.extra == true,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.providerApprovalSuccess,
        name: 'provider-approval-success',
        redirect: (context, state) {
          final session = state.extra;
          if (session is! ProviderApprovalSession || !session.canAccess) {
            return AppRoutes.verificationPending;
          }
          return null;
        },
        builder: (context, state) => ProviderApprovalSuccessScreen(
          session: state.extra as ProviderApprovalSession,
        ),
      ),
      GoRoute(
        path: AppRoutes.termsPrivacy,
        name: 'terms-privacy',
        builder: (context, state) => const TermsPrivacyScreen(),
      ),
      GoRoute(
        path: AppRoutes.providerProfileOnboarding,
        name: 'provider-profile-onboarding',
        builder: (context, state) {
          RegistrationDraft? draft;
          ProviderProfileDraft? providerDraft;
          if (state.extra is RegistrationDraft) {
            draft = state.extra as RegistrationDraft;
          } else if (state.extra is ProviderProfileDraft) {
            providerDraft = state.extra as ProviderProfileDraft;
            draft = providerDraft.registrationDraft;
          }
          final isPreview =
              state.uri.queryParameters['preview'] == 'true' || draft == null;
          return ServiceProviderProfileScreen(
            registrationDraft: draft,
            initialDraft: providerDraft,
            isDebugPreview: isPreview,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        name: 'create-account',
        redirect: (context, state) => AppRoutes.register,
      ),
      GoRoute(
        path: AppRoutes.aranHome,
        name: 'aran-home',
        builder: (context, state) {
          final sessionState = effectiveSession.state;
          final isGuest =
              !sessionState.isAuthenticated &&
              (sessionState.isGuest ||
                  state.uri.queryParameters['guest'] == 'true');
          final draft = state.extra is RegistrationDraft
              ? state.extra as RegistrationDraft
              : null;
          return AranHomeScreen(draft: draft, isGuest: isGuest);
        },
      ),
      GoRoute(
        path: AppRoutes.aranSos,
        name: 'aran-sos',
        builder: (context, state) => const AranSosEmergencyScreen(),
      ),
      GoRoute(
        path: AppRoutes.rescueLinkHome,
        name: 'rescuelink-home',
        builder: (context, state) => const RescueLinkHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.rescueLinkSos,
        name: 'rescuelink-sos',
        builder: (context, state) => const RequestHelpScreen(),
      ),
      GoRoute(
        path: AppRoutes.nearfixProviderDashboard,
        name: 'nearfix-provider-dashboard',
        builder: (context, state) => const _ProviderDashboardGate(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => ForgotPasswordScreen(
          initialEmail: state.extra is String ? state.extra as String : null,
          service: effectiveRecoveryService,
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordVerify,
        name: 'forgot-password-verify',
        redirect: (context, state) {
          final session = state.extra;
          if (session is! PasswordRecoverySession ||
              session.email.trim().isEmpty) {
            return AppRoutes.forgotPassword;
          }
          return null;
        },
        builder: (context, state) => ForgotPasswordOtpScreen(
          session: state.extra as PasswordRecoverySession,
          service: effectiveRecoveryService,
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordReset,
        name: 'forgot-password-reset',
        redirect: (context, state) {
          final session = state.extra;
          if (session is! PasswordRecoverySession ||
              !session.canAccessResetStep) {
            return AppRoutes.forgotPassword;
          }
          return null;
        },
        builder: (context, state) => ResetPasswordScreen(
          session: state.extra as PasswordRecoverySession,
          service: effectiveRecoveryService,
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordSuccess,
        name: 'forgot-password-success',
        redirect: (context, state) {
          final session = state.extra;
          if (session is! PasswordRecoverySession ||
              !session.canAccessSuccessStep) {
            return AppRoutes.forgotPassword;
          }
          return null;
        },
        builder: (context, state) {
          final session = state.extra as PasswordRecoverySession;
          return PasswordResetSuccessScreen(
            session: session,
            isGenuineReset: session.isCompleted && !session.isDebugPreview,
          );
        },
      ),
      GoRoute(
        path: providerApplicationPath,
        builder: (context, state) => ProviderApplicationScreen(
          applicationId: state.uri.queryParameters['id'],
        ),
      ),
      GoRoute(
        path: '/nearfix/home',
        builder: (context, state) => const NearfixHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.nearfixHomePreview,
        name: 'nearfix-home-preview',
        builder: (context, state) => kDebugMode
            ? const NearfixHomeScreen(isDebugPreview: true)
            : const PendingScreen(
                title: 'Preview unavailable',
                message: 'The NearFix frontend preview is only available in debug builds.',
              ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => CustomerNotificationsScreen(
          initialFilter: state.extra is NotificationFilter
              ? state.extra as NotificationFilter
              : NotificationFilter.all,
        ),
      ),
      GoRoute(
        path: '/nearfix/services/choose',
        builder: (context, state) {
          String? category;
          String? location;
          if (state.extra is String) {
            category = state.extra as String;
          } else if (state.extra is Map<String, dynamic>) {
            final extra = state.extra as Map<String, dynamic>;
            category = extra['category'] as String?;
            location = extra['location'] as String?;
          }
          category ??= state.uri.queryParameters['category'];
          location ??= state.uri.queryParameters['location'];
          return ChooseServiceScreen(
            initialCategory: category,
            initialLocation: location,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/location/set',
        builder: (context, state) {
          String category = 'Electrical';
          String? initialLocation;
          bool isPicker = false;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            category = map['category'] as String? ?? category;
            initialLocation =
                map['location'] as String? ?? map['initialLocation'] as String?;
            isPicker = map['isPicker'] as bool? ?? isPicker;
          } else if (state.extra is String) {
            category = state.extra as String;
          }

          category = state.uri.queryParameters['category'] ?? category;
          initialLocation =
              state.uri.queryParameters['location'] ?? initialLocation;
          if (state.uri.queryParameters['isPicker'] == 'true') {
            isPicker = true;
          }

          return SetLocationScreen(
            selectedCategory: category,
            initialLocation: initialLocation,
            isPicker: isPicker,
            // Backend first; straight to OpenStreetMap when the backend
            // cannot resolve it (e.g. a deployment without the endpoint).
            addressLookup: (latitude, longitude) async {
              try {
                final address =
                    await ProviderScope.containerOf(context, listen: false)
                        .read(nearFixDiscoveryApiRepositoryProvider)
                        .reverseGeocode(latitude: latitude, longitude: longitude);
                if (address != null) return address;
              } catch (_) {
                // Fall through to the direct lookup.
              }
              return OsmAddressLookup().lookup(latitude, longitude);
            },
            placeSearch: (query) => OsmAddressLookup().search(query),
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/top',
        builder: (context, state) {
          String category = 'AC Repair';
          String location = 'Colombo 03, Colombo';
          bool isPicker = false;
          double? latitude;
          double? longitude;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            category = map['category'] as String? ?? category;
            location = map['location'] as String? ?? location;
            isPicker = map['isPicker'] as bool? ?? isPicker;
            latitude = (map['latitude'] as num?)?.toDouble();
            longitude = (map['longitude'] as num?)?.toDouble();
          } else if (state.extra is String) {
            category = state.extra as String;
          }

          category = state.uri.queryParameters['category'] ?? category;
          location = state.uri.queryParameters['location'] ?? location;
          if (state.uri.queryParameters['isPicker'] == 'true') {
            isPicker = true;
          }

          return TopProfessionalsScreen(
            selectedCategory: category,
            confirmedLocation: location,
            isPicker: isPicker,
            latitude: latitude,
            longitude: longitude,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'ravi_ac_01';
          String? location = state.uri.queryParameters['location'];
          String? category = state.uri.queryParameters['category'];
          List<String>? initialServices;
          String? otherDescription;
          double? latitude;
          double? longitude;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            location = map['location'] as String? ?? location;
            category = map['category'] as String? ?? category;
            latitude = (map['latitude'] as num?)?.toDouble();
            longitude = (map['longitude'] as num?)?.toDouble();
            if (map['services'] is List) {
              initialServices = (map['services'] as List)
                  .map((e) => e.toString())
                  .toList();
            } else if (map['selectedServices'] is List) {
              initialServices = (map['selectedServices'] as List)
                  .map((e) => e.toString())
                  .toList();
            }
            otherDescription =
                map['otherServiceDescription'] as String? ??
                map['other'] as String?;
          }

          final queryOther =
              state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'];
          if (queryOther != null && queryOther.isNotEmpty) {
            otherDescription = queryOther;
          }

          return ProviderProfileScreen(
            providerId: id,
            initialLocation: location,
            initialCategory: category,
            initialServices: initialServices,
            initialOtherServiceDescription: otherDescription,
            initialLatitude: latitude,
            initialLongitude: longitude,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/providers/:id/reviews',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'ravi_ac_01';
          return CustomerReviewsScreen(providerId: id);
        },
      ),
      GoRoute(
        path: '/nearfix/services/details',
        builder: (context, state) {
          String providerId = 'ravi_ac_01';
          List<String> serviceNames = [];
          String location = 'Colombo 03, Colombo';
          bool isReadOnly = false;
          bool openedFromBookingSummary = false;
          String? bookingId;
          num? approvedTotal;
          String? otherServiceDescription;
          double? latitude;
          double? longitude;

          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            latitude = (map['latitude'] as num?)?.toDouble();
            longitude = (map['longitude'] as num?)?.toDouble();
            providerId = map['providerId'] as String? ?? providerId;
            if (map['services'] is List) {
              serviceNames = (map['services'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceNames'] is List) {
              serviceNames = (map['serviceNames'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceName'] is String) {
              serviceNames = [map['serviceName'] as String];
            } else if (map['service'] is String) {
              serviceNames = [map['service'] as String];
            }
            location = map['location'] as String? ?? location;
            isReadOnly = map['isReadOnly'] as bool? ?? isReadOnly;
            openedFromBookingSummary =
                map['openedFromBookingSummary'] as bool? ??
                openedFromBookingSummary;
            bookingId = map['bookingId'] as String?;
            approvedTotal = map['approvedTotal'] as num?;
            otherServiceDescription =
                map['otherServiceDescription'] as String? ??
                map['other'] as String?;
          }

          providerId = state.uri.queryParameters['providerId'] ?? providerId;
          final queryServices = state.uri.queryParameters['services'];
          if (queryServices != null && queryServices.trim().isNotEmpty) {
            serviceNames = queryServices
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
          } else {
            final single =
                state.uri.queryParameters['service'] ??
                state.uri.queryParameters['serviceName'];
            if (single != null && single.isNotEmpty && serviceNames.isEmpty) {
              serviceNames = [single];
            }
          }

          otherServiceDescription =
              state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'] ??
              otherServiceDescription;

          if (serviceNames.isEmpty &&
              (otherServiceDescription == null ||
                  otherServiceDescription.trim().isEmpty)) {
            serviceNames = ['AC Repair'];
          }

          location = state.uri.queryParameters['location'] ?? location;
          if (state.uri.queryParameters['isReadOnly'] == 'true') {
            isReadOnly = true;
          }
          if (state.uri.queryParameters['openedFromBookingSummary'] == 'true') {
            openedFromBookingSummary = true;
          }
          bookingId = state.uri.queryParameters['bookingId'] ?? bookingId;

          return ServiceDetailsScreen(
            providerId: providerId,
            serviceNames: serviceNames,
            serviceName: serviceNames.isNotEmpty
                ? serviceNames.first
                : 'Other service request',
            location: location,
            isReadOnly: isReadOnly,
            openedFromBookingSummary: openedFromBookingSummary,
            bookingId: bookingId,
            approvedTotal: approvedTotal,
            otherServiceDescription: otherServiceDescription,
            latitude: latitude,
            longitude: longitude,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/confirmation',
        builder: (context, state) {
          String providerId = 'ravi_ac_01';
          List<String> serviceNames = [];
          String location = 'Colombo 03, Colombo';
          String? otherServiceDescription;
          double? latitude;
          double? longitude;

          num? estimatedTotal;
          if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            providerId = map['providerId'] as String? ?? providerId;
            if (map['services'] is List) {
              serviceNames = (map['services'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            } else if (map['serviceNames'] is List) {
              serviceNames = (map['serviceNames'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            location = map['location'] as String? ?? location;
            otherServiceDescription =
                map['otherServiceDescription'] as String? ??
                map['other'] as String?;
            if (map['estimatedTotal'] is num) {
              estimatedTotal = map['estimatedTotal'] as num;
            }
            latitude = (map['latitude'] as num?)?.toDouble();
            longitude = (map['longitude'] as num?)?.toDouble();
          }

          providerId = state.uri.queryParameters['providerId'] ?? providerId;
          final queryServices = state.uri.queryParameters['services'];
          if (queryServices != null && queryServices.trim().isNotEmpty) {
            serviceNames = queryServices
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
          }

          location = state.uri.queryParameters['location'] ?? location;
          otherServiceDescription =
              state.uri.queryParameters['other'] ??
              state.uri.queryParameters['otherServiceDescription'] ??
              otherServiceDescription;
          final queryEst = state.uri.queryParameters['estimatedTotal'];
          if (queryEst != null && estimatedTotal == null) {
            estimatedTotal = num.tryParse(queryEst);
          }

          if (serviceNames.isEmpty &&
              (otherServiceDescription == null ||
                  otherServiceDescription.trim().isEmpty)) {
            serviceNames = ['AC Repair'];
          }

          return BookingConfirmationScreen(
            initialProviderId: providerId,
            initialServices: serviceNames,
            initialLocation: location,
            initialOtherServiceDescription: otherServiceDescription,
            initialEstimatedTotal: estimatedTotal,
            initialLatitude: latitude,
            initialLongitude: longitude,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/workflow',
        builder: (context, state) => CustomerBookingWorkflowScreen(
          bookingId: state.uri.queryParameters['id'] ?? '',
          stage: state.uri.queryParameters['stage'] ?? 'track',
        ),
      ),
      GoRoute(
        path: '/nearfix/bookings/summary',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return BookingSummaryScreen(booking: booking, bookingId: bookingId);
        },
      ),
      GoRoute(
        path: AppRoutes.chats,
        builder: (context, state) => const CustomerChatsScreen(),
      ),
      GoRoute(
        path: AppRoutes.bookingChat,
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CustomerBookingChatScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/payments/online',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return OnlinePaymentScreen(
            booking: booking,
            bookingId: bookingId,
            cancellationMode:
                state.uri.queryParameters['mode'] == 'cancellation',
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/completed',
        builder: (context, state) => ServiceCompletedScreen(
          bookingId: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/nearfix/bookings/review',
        builder: (context, state) =>
            RateBookingScreen(bookingId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/nearfix/bookings/concern',
        builder: (context, state) {
          final id = state.uri.queryParameters['id'] ?? '';
          final booking = BookingRepository.getBookingById(id);
          final extra = state.extra;
          final data = extra is ({String customerId, String providerId})
              ? extra
              : null;
          return ReportServiceConcernScreen(
            bookingId: id,
            customerId: data?.customerId ?? CustomerChatSession.id,
            providerId: data?.providerId ?? booking?.providerId ?? '',
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/completion',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return ServiceCompletionScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/bill',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CashOnDeliveryBillScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings/cancellation-details',
        builder: (context, state) {
          BookingModel? booking;
          String? bookingId;

          if (state.extra is BookingModel) {
            booking = state.extra as BookingModel;
            bookingId = booking.id;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            bookingId = map['id'] as String? ?? map['bookingId'] as String?;
            if (bookingId != null) {
              booking = BookingRepository.getBookingById(bookingId);
            }
          }

          bookingId ??=
              state.uri.queryParameters['id'] ??
              state.uri.queryParameters['bookingId'];
          if (booking == null && bookingId != null) {
            booking = BookingRepository.getBookingById(bookingId);
          }

          return CancellationDetailsScreen(
            booking: booking,
            bookingId: bookingId,
          );
        },
      ),
      GoRoute(
        path: '/nearfix/bookings',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          BookingFilterTab tab = BookingFilterTab.active;
          if (tabStr == 'pending') tab = BookingFilterTab.pending;
          if (tabStr == 'completed') tab = BookingFilterTab.completed;
          if (tabStr == 'cancelled') tab = BookingFilterTab.cancelled;
          return MyBookingsScreen(
            initialTab: tab,
            highlightBookingId: state.uri.queryParameters['highlight'],
          );
        },
      ),
      GoRoute(
        path: '/nearfix/my-bookings',
        redirect: (context, state) => '/nearfix/bookings',
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Route not found: ${state.uri.toString()}')),
    ),
  );
  return router;
}

/// Fallback screen displaying a clear message for screens pending implementation.
class PendingScreen extends StatelessWidget {
  final String title;
  final String message;

  const PendingScreen({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.welcome);
            }
          },
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.construction_rounded,
                  size: 56,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
