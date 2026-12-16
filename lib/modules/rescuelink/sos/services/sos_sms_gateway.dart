import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import 'sos_auto_sms_service.dart';

/// The ARAN server SMS gateway, used by [SosSmsDispatcher] for numbers the
/// phone could not text from its SIM. Signed-in users and volunteers use their
/// account; anyone else uses the existing Guest session (same as the SOS report).
///
/// Returns null when the app has no backend wiring here (for example a preview).
SosSmsGatewaySender? sosSmsGatewayFromContext(BuildContext context) {
  final ProviderContainer container;
  try {
    container = ProviderScope.containerOf(context, listen: false);
  } catch (_) {
    return null;
  }
  return (clientSmsId, recipients, details) async {
    String? guestToken;
    if (!container.read(authSessionServiceProvider).state.isAuthenticated) {
      final guest = await container
          .read(guestSessionCoordinatorProvider)
          .ensureSession();
      guestToken = guest?.sessionToken;
      if (guestToken == null || guestToken.isEmpty) {
        throw StateError('No session for the SMS gateway.');
      }
    }
    final response = await container
        .read(rescueSosApiRepositoryProvider)
        .sendSmsFallback(
          guestToken: guestToken,
          body: <String, dynamic>{
            'clientSmsId': clientSmsId,
            'recipients': recipients,
            'emergencyType': details.emergencyType,
            if (details.details.trim().isNotEmpty) 'details': details.details,
            if (details.reporterName.trim().isNotEmpty)
              'reporterName': details.reporterName,
            if (details.reporterPhone.trim().isNotEmpty)
              'reporterPhone': details.reporterPhone,
            'latitude': ?details.latitude,
            'longitude': ?details.longitude,
            'locationAccuracyMeters': ?details.accuracyMeters,
            'locationCapturedAtUtc': ?details.locationTime
                ?.toUtc()
                .toIso8601String(),
            'isLastKnownLocation': details.isLastKnownLocation,
            'sentAtUtc': details.sentAt.toUtc().toIso8601String(),
          },
        );
    final statuses = <String, String?>{
      for (final item in (response['results'] as List? ?? const []))
        if (item is Map) '${item['recipient']}': item['status']?.toString(),
    };
    return [
      for (final recipient in recipients)
        SosSmsDispatcher.fromGatewayStatus(recipient, statuses[recipient]),
    ];
  };
}
