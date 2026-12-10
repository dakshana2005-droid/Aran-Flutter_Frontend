# ARAN Flutter Backend Integration Progress

## Overview
- **Flutter Repository**: `Aran-Flutter_Frontend` (branch: `integration`)
- **Backend Repository**: `Aran-Backend` (branch: `integration`, read-only to Flutter agent)
- **Live Backend Verification**: Pending (blocked by unapplied PostgreSQL migrations and live SMTP verification; Chrome CORS for `http://localhost:54321` and login rate limiting were added on backend `integration`). All Task 02 and Task 03 checks use isolated mock adapters, in-memory storage backends, and offline test doubles.

## Task Log

### ARAN-INT-001 — Read-Only Integration Analysis
- **Status**: Completed (2026-12-02)
- **Scope**: Read-only audit of Flutter auth/onboarding/home architecture, backend docs (`AranFlutterIntegrationGuide.md`, `AranFlutterApiReadiness.md`, `AranFlutter.postman_collection.json`), and 11 core backend endpoints.
- **Outcome**: Identified contract mismatches (password length policy, `customer` vs `normal_user`, email vs phone registration OTP, 60s resend cooldown, post-registration route to Login, blocked NIC upload, missing CORS, missing `/api/auth/login` rate limiting, missing `INTERNET` permission in main `AndroidManifest.xml`).

### ARAN-INT-002 — Flutter API Client, Configuration and Secure Storage Foundation
- **Status**: Implemented & Unit-Tested (2026-12-02)
- **Files Modified**:
  - `lib/app/config/app_config.dart` — Environment-configurable `API_BASE_URL`/`APP_ENV`, `/api` prefix normalization, dev HTTPS/HTTP & Android `10.0.2.2` defaults, production HTTPS/loopback validation, timeouts.
  - `lib/core/errors/app_exception.dart` — Typed `AppException` hierarchy parsing ASP.NET `ValidationProblemDetails`, `ProblemDetails`, JSON `message`, empty bodies, non-JSON responses, and `DioException` timeouts/connectivity/cancellation.
  - `lib/core/network/api_client.dart` — Shared `Dio` client (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`), Bearer auth injection, single-flight refresh hook, loop prevention, HTTP 204 handling, `CancelToken`, sanitized logging.
  - `lib/core/storage/secure_storage_service.dart` — `FlutterSecureStorage` wrapper for rotating refresh tokens and minimal `StoredSessionMetadata`, atomic replacement, session clear, and fail-closed Web behavior (never persists refresh tokens to browser `localStorage`/`sessionStorage`).
  - `android/app/src/main/AndroidManifest.xml` — Added `android.permission.INTERNET`.
- **Tests Added & Passed (Mocked / Isolated)**:
  - `test/unit/app_config_test.dart` (6 passed)
  - `test/unit/app_exception_test.dart` (5 passed)
  - `test/unit/api_client_test.dart` (7 passed)
  - `test/unit/secure_storage_service_test.dart` (3 passed)
  - Total new unit tests: **21 passed, 0 failed**.
- **Static Analysis**: `dart analyze` on all 8 Task 02 files passed with **0 issues**.

### ARAN-INT-003 — Authentication Session, JWT and Route Guards
- **Status**: Implemented & Tested (2026-12-02)
- **Files Created**:
  - `lib/modules/aran/authentication/models/auth_models.dart` — `AuthStatus`, `LoginRequest`, `RefreshTokenRequest`, `LoginResponse`, `UserProfile`, `AuthSessionState`.
  - `lib/modules/aran/authentication/repositories/auth_repository.dart` — `AuthRepository` (`login`, `refresh`, `logout`, `getMyProfile` reusing `ApiClient`).
  - `lib/core/security/auth_session_service.dart` — `AuthSessionService` (`ChangeNotifier`) with login, `restoreSession`, single-flight `refreshSession`, `30s` `proactiveRefreshSkew`, epoch-based race protection, `logout`, `enterGuestMode`, `exitGuestMode`, and fail-closed Web memory-only session storage.
  - `lib/core/security/role_permission_service.dart` — `AranRoles` (`normal_user`, `service_provider`, `donor`, `volunteer`, `admin`) and `RolePermissionService` (server-confirmed role checks, multi-role support, unknown-role rejection, unrestricted SOS & public RescueLink).
- **Files Modified**:
  - `lib/app/routes/app_router.dart` — Added Riverpod providers (`appConfigProvider`, `secureStorageServiceProvider`, `rolePermissionServiceProvider`, `authSessionServiceProvider`, `apiClientProvider`, `authRepositoryProvider`, `appRouterProvider`), `evaluateRouteGuard(...)`, and `createRouter(...)` with `refreshListenable` + `redirect` guards while preserving `RegistrationDraft` forwarding on `/aran-home`.
  - `lib/app/app.dart` — Converted `AranApp` to `ConsumerStatefulWidget` triggering `sessionService.restoreSession()` once on startup when `routerConfig == null && restoreSessionOnStart`.
- **Tests Added & Passed (Mocked / Isolated)**:
  - `test/unit/auth_models_test.dart` (5 passed)
  - `test/unit/auth_repository_test.dart` (5 passed)
  - `test/unit/auth_session_service_test.dart` (5 passed)
  - `test/unit/role_permission_service_test.dart` (3 passed)
  - `test/widget/route_guards_test.dart` (4 passed)
  - Existing widget tests updated for auth guard enforcement on protected routes (`test/widget/aran_home_screen_test.dart`, `test/widget_test.dart`, `test/rescuelink_home_responsive_test.dart`, and 7 `test/modules/nearfix/` test files).
- **Full Suite & Static Analysis**:
  - `flutter analyze --no-pub` — **0 issues** (`No issues found!`).
  - `flutter test --no-pub` — **1,152 passed, 0 failed, 0 skipped**.

### ARAN-INT-003.1 — Authentication Contract & Security Verification (Read-Only)
- **Status**: Completed (2026-12-02)
- **Outcome**: Verified 100% contract compatibility for `POST /api/auth/login`, `POST /api/auth/refresh`, `POST /api/auth/logout`, and `GET /api/profiles/me` (`UserProfile` matches backend `ProfileResponse`: `displayName`, `profileImageUrl`, `createdAt`, `updatedAt`). Identified 1 confirmed Flutter defect (`DEF-001` in `AranHomeScreen._handleNearFix`) and 2 low-severity hardening items (`absoluteExpiresAtUtc` check in `getValidAccessToken`, `/auth/logout` in `_nonRefreshableAuthPaths`).

### ARAN-INT-003.2 — Authentication Security Corrections
- **Status**: Implemented & Tested (2026-12-02)
- **Corrections Applied**:
  - `FIX-001` ([lib/modules/aran/home/screens/aran_home_screen.dart](lib/modules/aran/home/screens/aran_home_screen.dart)): Replaced `RegistrationDraft.role` routing and unguarded `Navigator.push(ProviderDashboardScreen)` fallback in `_handleNearFix()` with server-confirmed `AuthSessionState` + `RolePermissionService` checks; removed misleading provider-preview snackbar.
  - `FIX-002` ([lib/core/security/auth_session_service.dart](lib/core/security/auth_session_service.dart)): Enforced `absoluteExpiresAtUtc` (including exact equality) at the start of `getValidAccessToken()`, invalidating expired sessions without returning a cached token or triggering refresh.
  - `FIX-003` ([lib/core/network/api_client.dart](lib/core/network/api_client.dart)): Added `/auth/logout` to `_nonRefreshableAuthPaths` so HTTP 401 on logout never triggers `/auth/refresh`.
- **Tests Updated / Added**:
  - `test/widget/aran_home_screen_test.dart` (updated customer/provider tests for server-confirmed roles + added multi-role & unknown-role Navigator fallback tests)
  - `test/unit/auth_session_service_test.dart` (added absolute expiry boundary test in `getValidAccessToken` and expired-token logout test preserving unrelated storage)
  - `test/unit/api_client_test.dart` (added logout 401 non-refresh test)
- **Analyzer & Test Results**:
  - `flutter analyze --no-pub`: **0 issues** (`No issues found!`).
  - Focused suite (`auth_session_service_test.dart`, `api_client_test.dart`, `aran_home_screen_test.dart`, `route_guards_test.dart`): **43 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub test/unit/`: **109 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub`: **1,157 passed, 1 failed, 0 skipped** (pre-Task-04 `test/widget/account_success_screen_test.dart` — `genuine customer opens ARAN Home and enters NearFix only after explicit selection` — fails because `AccountSuccessScreen` pushes `AranHomeScreen` without `ProviderScope`/authenticated session and FIX-001 now blocks unauthenticated NearFix entry; left untouched outside approved Task 03.2 file list and superseded by Task 04 routing registration success to Login).
- **Live Backend Verification**: Pending (unapplied PostgreSQL migrations, live SMTP, and Task 04–06 UI wiring).
- **Task 04 Readiness**: **READY** (security & contract corrections verified via isolated tests).

### ARAN-INT-004 — Customer Registration and Email OTP Integration
- **Status**: Implemented & Tested (2026-12-03)
- **Task 03.2 Regression Resolution**: Resolved `test/widget/account_success_screen_test.dart` by implementing the approved registration-to-login workflow (`AccountSuccessScreen` → `LoginScreen`, no automatic login or NearFix access).
- **Contracts Integrated**:
  - `POST /api/auth/register` (`role: "normal_user"`, 8–128 char password, Sri Lankan mobile normalization, explicit `acceptTerms`/`acceptPrivacy` → `201 Created`).
  - `POST /api/auth/register/verify-otp` (`email`, 6-digit numeric `otp` → `200 OK` / `400`).
  - `POST /api/auth/register/resend-otp` (`email` → `202 Accepted` / `429`).
- **SOLID Responsibility Separation**:
  - Models/Context: `lib/modules/aran/authentication/models/registration_models.dart` (`RegisterRequest`, `RegisterResponse`, `RegistrationOtpVerifyRequest`, `RegistrationOtpResendRequest`, `RegistrationMessageResponse`, sanitized `RegistrationContext` without password/OTP).
  - Repository: `lib/modules/aran/authentication/repositories/auth_repository.dart` (`register`, `verifyRegistrationOtp`, `resendRegistrationOtp` reusing `ApiClient`).
  - Controllers & State: `lib/modules/aran/authentication/controllers/registration_state.dart`, `registration_controller.dart`, `registration_otp_state.dart`, `registration_otp_controller.dart` (single-flight submission, 60s cooldown, timer/CancelToken disposal).
  - Validators: `lib/core/utils/validators.dart` (`registrationPassword` 8–128 chars, 254-char email cap, 100-char name cap).
  - Screens & Router: `create_account_screen.dart`, `registration_otp_screen.dart`, `account_success_screen.dart`, `lib/app/routes/app_router.dart`.
- **Approved Visible UI Changes**: Replaced SMS OTP wording with email OTP + masked email display, changed resend countdown from `30s` to `60s`, updated `'Change Number'` to `'Change Email'`, updated `AccountSuccessScreen` CTA to `'Return to Login'`, added loading spinners, and aligned validation messages (layout/colors/typography preserved).
- **Analyzer & Test Results**:
  - `flutter analyze --no-pub`: **0 issues** (`No issues found!`).
  - Focused registration suite: **88 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub test/unit/`: **120 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub` (full repository suite): **1,168 passed, 0 failed, 0 skipped**.
- **Live Verification & Remaining Limitations**: All tests ran offline with mock `HttpClientAdapter`s; live SMTP, PostgreSQL migrations, Provider/NIC onboarding, and Guest APIs remain pending.

### ARAN-INT-005 — Login and ARAN Home Integration
- **Status**: Implemented & Tested (2026-12-03)
- **Contracts Integrated**:
  - `POST /api/auth/login` (`email`, exact `password` → `200 OK` `LoginResponse`, `400`, `401`, `429`, `500`, `503`).
  - `GET /api/profiles/me` (`200 OK` `UserProfile` attached non-fatally on temporary failures).
  - `POST /api/auth/refresh` & `POST /api/auth/logout` (`204 No Content`) reused via `AuthSessionService`.
- **SOLID Responsibility Separation**:
  - `lib/modules/aran/authentication/controllers/login_state.dart` — Immutable `LoginStatus` & `LoginState` (stores no passwords or tokens).
  - `lib/modules/aran/authentication/controllers/login_controller.dart` — `LoginController` & `loginControllerProvider` (`Provider.autoDispose`) orchestrating `AuthSessionService.login`, duplicate-submission guard, error mapping, and disposal safety.
  - `lib/modules/aran/authentication/screens/login_screen.dart` — Connected Log In button to `LoginController`, Guest button to `AuthSessionService.enterGuestMode()`, removed simulated pending SnackBar, removed 6-char login password minimum restriction, added loading indicator, and cleared password on authenticated navigation to `/home`.
  - `lib/modules/aran/home/screens/aran_home_screen.dart` — Already consumes `authSessionServiceProvider` & `RolePermissionService`; no logout button or profile display element exists in the current ARAN Home UI (reported as UI limitation without adding unapproved UI).
- **Approved Visible UI Changes**: Loading spinner & disabled Log In button during authentication, non-empty password validation, removal of simulated login SnackBar, real backend error SnackBars (layout/colors/typography preserved).
- **Analyzer & Test Results**:
  - `flutter analyze --no-pub`: **0 issues** (`No issues found!`).
  - Focused login/session/home/guard/repository suite: **65 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub test/unit/`: **124 passed, 0 failed, 0 skipped**.
  - `flutter test --no-pub` (full repository suite): **1,174 passed, 0 failed, 0 skipped**.
- **Live Verification & Remaining Limitations**: All tests ran offline with mock `HttpClientAdapter`s; live PostgreSQL migrations, live SMTP, Forgot Password, Guest backend APIs, Provider/NIC onboarding, and an ARAN Home logout UI control remain pending.

## Permanent Engineering Standards (Task 04+)
- Apply **SOLID**, **DRY**, **KISS**, **YAGNI**, and **Separation of Concerns** across all integration tasks (separate UI, state, controllers, repositories, DTOs, and validators; keep dependencies injected via Riverpod; never place HTTP/JSON logic in widgets).

## Upcoming Tasks (Pending Approval)
- **ARAN-INT-006**: Forgot Password & Reset Password Integration.
- **ARAN-INT-007**: Live End-to-End Integration Testing (once backend migrations, SMTP, and CORS are ready).
