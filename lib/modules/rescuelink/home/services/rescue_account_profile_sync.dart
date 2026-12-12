import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';

/// Result of saving RescueLink profile details to the signed-in account.
enum RescueAccountSaveResult {
  /// Saved to the account (PUT /api/profiles/me).
  saved,

  /// No signed-in account (guest or preview): details stay on this device.
  notSignedIn,

  /// The account could not be updated (offline or rejected).
  failed,
}

/// The app accepts a mobile typed without the leading 0 (7XXXXXXXX), but the
/// account API needs 07XXXXXXXX / 947XXXXXXXX / +947XXXXXXXX, so add the 0.
String accountMobileNumber(String mobile) =>
    RegExp(r'^7[0-9]{8}$').hasMatch(mobile) ? '0$mobile' : mobile;

/// Saves [name] and [mobile] to the signed-in user's ARAN account, so the
/// RescueLink, Donor and Volunteer profiles all show the account's details.
///
/// Reuses the existing profile API; [mobile] may be empty (left unchanged).
Future<RescueAccountSaveResult> saveRescueDetailsToAccount(
  BuildContext context, {
  required String name,
  required String mobile,
}) async {
  final ProviderContainer container;
  try {
    container = ProviderScope.containerOf(context, listen: false);
  } catch (_) {
    return RescueAccountSaveResult.notSignedIn;
  }
  final session = container.read(authSessionServiceProvider);
  if (!session.state.isAuthenticated) return RescueAccountSaveResult.notSignedIn;
  try {
    final trimmedMobile = mobile.trim();
    await container
        .read(authRepositoryProvider)
        .updateMyProfile(
          displayName: name,
          mobileNumber: trimmedMobile.isEmpty
              ? null
              : accountMobileNumber(trimmedMobile),
        );
    await session.refreshProfile();
    return RescueAccountSaveResult.saved;
  } catch (_) {
    return RescueAccountSaveResult.failed;
  }
}
