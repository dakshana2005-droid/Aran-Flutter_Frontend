import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

/// Phone numbers that receive the automatic SOS SMS on the Android app.
///
/// Override at build time with
/// `--dart-define=SOS_AUTO_SMS_NUMBERS=07XXXXXXXX,07XXXXXXXX`.
class SosAutoSmsConfig {
  SosAutoSmsConfig._();

  static const String _configured = String.fromEnvironment(
    'SOS_AUTO_SMS_NUMBERS',
    defaultValue: '0741602266,0764780489',
  );

  static List<String> get recipients => parse(_configured);

  /// Splits a comma-separated list, drops blanks and duplicates, keeps order.
  static List<String> parse(String raw) {
    final seen = <String>{};
    return raw
        .split(',')
        .map((number) => number.trim())
        .where((number) => number.isNotEmpty && seen.add(number))
        .toList(growable: false);
  }

  /// Sri Lankan local mobile numbers (07XXXXXXXX) become +947XXXXXXXX so the
  /// SMS also goes out from a roaming or foreign SIM. Other formats keep their digits.
  static String toDialable(String number) {
    final cleaned = number.replaceAll(RegExp(r'[^\d+]'), '');
    return RegExp(r'^0\d{9}$').hasMatch(cleaned)
        ? '+94${cleaned.substring(1)}'
        : cleaned;
  }
}

/// [gatewayAccepted]: the phone could not send from its SIM, so the ARAN server
/// handed the SMS to its SMS gateway. Like [sent], it does not confirm delivery.
enum SosSmsRecipientState { sending, sent, gatewayAccepted, failed, notConfirmed }

/// What the phone reported for one SOS SMS recipient.
///
/// [SosSmsRecipientState.sent] means the phone handed every part of the SMS to
/// the mobile network. It does not confirm delivery to the recipient.
class SosSmsRecipientResult {
  final String recipient;
  final SosSmsRecipientState state;
  final String? reason;

  const SosSmsRecipientResult({
    required this.recipient,
    required this.state,
    this.reason,
  });

  const SosSmsRecipientResult.sending(this.recipient)
    : state = SosSmsRecipientState.sending,
      reason = null;

  const SosSmsRecipientResult.failed(this.recipient, this.reason)
    : state = SosSmsRecipientState.failed;

  /// Handed to the mobile network (SIM) or to the SMS gateway: never resend.
  bool get isSent =>
      state == SosSmsRecipientState.sent ||
      state == SosSmsRecipientState.gatewayAccepted;

  /// The SMS was not sent because Android has not granted the SMS permission.
  bool get needsSmsPermission =>
      state == SosSmsRecipientState.failed &&
      (reason?.toLowerCase().contains('permission') ?? false);
}

/// Sends one SMS to each recipient and reports the result for each of them.
typedef SosSmsBatchSender = Future<List<SosSmsRecipientResult>> Function(
  List<String> recipients,
  String message,
);

/// The facts in one SOS SMS. The phone and the server gateway build the same text
/// from them, so both channels send the same emergency type, location and time.
class SosSmsDetails {
  final String emergencyType;
  final String details;
  final String reporterName;
  final String reporterPhone;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final DateTime? locationTime;
  final bool isLastKnownLocation;
  final DateTime sentAt;

  /// No location yet, but the app is still looking and will text it separately.
  final bool locationPending;

  const SosSmsDetails({
    required this.emergencyType,
    this.details = '',
    this.reporterName = '',
    this.reporterPhone = '',
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.locationTime,
    this.isLastKnownLocation = false,
    required this.sentAt,
    this.locationPending = false,
  });

  String toMessage() => SosAutoSmsMessage.build(
    emergencyType: emergencyType,
    details: details,
    reporterName: reporterName,
    reporterPhone: reporterPhone,
    latitude: latitude,
    longitude: longitude,
    accuracyMeters: accuracyMeters,
    locationTime: locationTime,
    isLastKnownLocation: isLastKnownLocation,
    sentAt: sentAt,
    locationPending: locationPending,
  );
}

/// Asks the ARAN server to send the SOS SMS through its SMS gateway, one
/// result per recipient. [clientSmsId] is the same for every retry of one SOS,
/// so the server never texts a number twice for it.
typedef SosSmsGatewaySender = Future<List<SosSmsRecipientResult>> Function(
  String clientSmsId,
  List<String> recipients,
  SosSmsDetails details,
);

/// A random id (UUID v4) for one SOS, shared by its SIM and gateway attempts.
String newSosSmsId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// One shared delivery path for the User SOS and the Volunteer SOS:
///
/// 1. Sends from the phone's SIM.
/// 2. Only numbers the SIM clearly did NOT send (permission denied or blocked,
///    no SIM, web, carrier failure) go to the server SMS gateway. A number the
///    SIM sent, or might have sent (no result in time), never goes to the
///    gateway, so nobody receives the same SOS from both channels.
class SosSmsDispatcher {
  SosSmsDispatcher._();

  static Future<List<SosSmsRecipientResult>> deliver({
    required List<String> recipients,
    required String clientSmsId,
    required SosSmsDetails details,
    String? message,
    SosSmsBatchSender? sim,
    SosSmsGatewaySender? gateway,
  }) async {
    if (recipients.isEmpty) return const [];
    final text = message ?? details.toMessage();
    final simResults = await _viaSim(
      recipients,
      text,
      sim ?? const SosAutoSmsService().send,
    );
    final failed = [
      for (final result in simResults)
        if (result.state == SosSmsRecipientState.failed) result.recipient,
    ];
    if (gateway == null || failed.isEmpty) return simResults;

    Map<String, SosSmsRecipientResult> viaGateway;
    try {
      viaGateway = {
        for (final result in await gateway(clientSmsId, failed, details))
          result.recipient: result,
      };
    } catch (_) {
      viaGateway = {
        for (final recipient in failed)
          recipient: SosSmsRecipientResult.failed(
            recipient,
            'the ARAN server could not be reached',
          ),
      };
    }
    return [
      for (final result in simResults)
        if (result.state != SosSmsRecipientState.failed)
          result
        else
          _merge(result, viaGateway[result.recipient]),
    ];
  }

  static SosSmsRecipientResult _merge(
    SosSmsRecipientResult sim,
    SosSmsRecipientResult? gateway,
  ) {
    if (gateway != null && gateway.isSent) return gateway;
    return SosSmsRecipientResult.failed(
      sim.recipient,
      '${sim.reason ?? 'The phone could not send the SMS'}. '
      'SMS gateway: ${gateway?.reason ?? 'no result'}',
    );
  }

  static Future<List<SosSmsRecipientResult>> _viaSim(
    List<String> recipients,
    String message,
    SosSmsBatchSender send,
  ) async {
    try {
      final reported = {
        for (final result in await send(recipients, message))
          result.recipient: result,
      };
      return [
        for (final recipient in recipients)
          reported[recipient] ??
              SosSmsRecipientResult.failed(
                recipient,
                'The phone did not report a result',
              ),
      ];
    } catch (_) {
      return [
        for (final recipient in recipients)
          SosSmsRecipientResult.failed(
            recipient,
            'The phone could not send the SMS',
          ),
      ];
    }
  }

  /// Maps the server's per-number status to a result shown to the user.
  static SosSmsRecipientResult fromGatewayStatus(
    String recipient,
    String? status,
  ) => switch (status) {
    'SubmittedToGateway' || 'AlreadySubmitted' => SosSmsRecipientResult(
      recipient: recipient,
      state: SosSmsRecipientState.gatewayAccepted,
    ),
    'GatewayNotConfigured' => SosSmsRecipientResult.failed(
      recipient,
      'the server SMS gateway is not set up',
    ),
    'RateLimited' => SosSmsRecipientResult.failed(
      recipient,
      'too many SMS requests, try again in a few minutes',
    ),
    'RecipientNotAllowed' => SosSmsRecipientResult.failed(
      recipient,
      'this number is not an SOS number on the server',
    ),
    'GatewayFailed' => SosSmsRecipientResult.failed(
      recipient,
      'the SMS gateway could not send it',
    ),
    _ => SosSmsRecipientResult.failed(recipient, 'no result from the server'),
  };
}

/// Android only: sends the SOS SMS from the phone's SIM, one result per recipient.
class SosAutoSmsService {
  const SosAutoSmsService();

  static const MethodChannel _channel = MethodChannel('aran/sos_sms');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Shows the Android SMS permission prompt before an emergency, so a later SOS
  /// tap can send at once. Does nothing when already granted or blocked.
  static Future<void> warmUpPermission() async {
    if (!_isAndroid) return;
    try {
      final status = await Permission.sms.status;
      if (status.isGranted || status.isPermanentlyDenied) return;
      await Permission.sms.request();
    } catch (_) {}
  }

  /// Asks for the SMS permission again. When Android no longer shows the prompt
  /// (blocked), opens this app's settings page so the user can allow SMS there.
  /// Returns true when the permission is granted now.
  static Future<bool> requestPermissionOrOpenSettings() async {
    if (!_isAndroid) return false;
    try {
      var status = await Permission.sms.status;
      if (status.isGranted) return true;
      if (!status.isPermanentlyDenied) {
        status = await Permission.sms.request();
        if (status.isGranted) return true;
      }
      if (status.isPermanentlyDenied) await openAppSettings();
    } catch (_) {}
    return false;
  }

  /// Opens the phone's SMS app with the SOS text and numbers filled in, for when
  /// the app cannot send by itself. The user still has to tap Send.
  static Future<bool> openSmsApp(List<String> recipients, String message) async {
    final numbers = recipients.map(SosAutoSmsConfig.toDialable).toSet();
    if (numbers.isEmpty) return false;
    try {
      return await launchUrl(
        Uri(
          scheme: 'sms',
          path: numbers.join(','),
          query: 'body=${Uri.encodeComponent(message)}',
        ),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  Future<List<SosSmsRecipientResult>> send(
    List<String> recipients,
    String message,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return [
        for (final recipient in recipients)
          SosSmsRecipientResult.failed(
            recipient,
            'A web browser cannot send SMS - use the Android app',
          ),
      ];
    }
    final PermissionStatus permission;
    try {
      permission = await Permission.sms.request();
    } catch (_) {
      return _allFailed(recipients, 'SMS permission could not be requested');
    }
    if (!permission.isGranted) {
      return _allFailed(
        recipients,
        permission.isPermanentlyDenied
            ? 'SMS permission is blocked (allow it in Settings)'
            : 'SMS permission was denied',
      );
    }

    final dialable = {
      for (final recipient in recipients)
        recipient: SosAutoSmsConfig.toDialable(recipient),
    };
    final Map<Object?, Object?>? statuses;
    try {
      statuses = await _channel.invokeMapMethod<Object?, Object?>('sendEach', {
        'recipients': dialable.values.toSet().toList(),
        'message': message,
      });
    } on PlatformException catch (error) {
      return _allFailed(
        recipients,
        error.code == 'permission'
            ? 'SMS permission was denied'
            : 'The phone could not send the SMS',
      );
    } catch (_) {
      return _allFailed(recipients, 'The phone could not send the SMS');
    }

    return [
      for (final recipient in recipients)
        resultFromNative(recipient, statuses?[dialable[recipient]]?.toString()),
    ];
  }

  static List<SosSmsRecipientResult> _allFailed(
    List<String> recipients,
    String reason,
  ) => [
    for (final recipient in recipients)
      SosSmsRecipientResult.failed(recipient, reason),
  ];

  /// Maps the native status: `sent`, `timeout` or `failed:<SmsManager code>`.
  @visibleForTesting
  static SosSmsRecipientResult resultFromNative(
    String recipient,
    String? status,
  ) {
    if (status == 'sent') {
      return SosSmsRecipientResult(
        recipient: recipient,
        state: SosSmsRecipientState.sent,
      );
    }
    if (status == 'timeout') {
      return SosSmsRecipientResult(
        recipient: recipient,
        state: SosSmsRecipientState.notConfirmed,
        reason: 'The phone did not report a result within 30 seconds',
      );
    }
    if (status != null && status.startsWith('failed')) {
      final code = int.tryParse(status.split(':').last);
      return SosSmsRecipientResult.failed(recipient, _failureReason(code));
    }
    return SosSmsRecipientResult.failed(
      recipient,
      'The phone did not report a result',
    );
  }

  // SmsManager.RESULT_ERROR_* codes.
  static String _failureReason(int? code) => switch (code) {
    1 => 'The mobile network rejected the SMS (generic failure)',
    2 => 'Mobile radio is off (airplane mode?)',
    3 => 'The SMS could not be encoded',
    4 => 'No mobile service',
    5 => 'SMS sending limit reached',
    _ =>
      code == null
          ? 'The phone could not send the SMS'
          : 'SMS error code $code',
  };
}

/// Builds the emergency SMS text sent to the configured numbers.
class SosAutoSmsMessage {
  SosAutoSmsMessage._();

  static const int maxDetailsLength = 160;

  static String build({
    required String emergencyType,
    String details = '',
    String reporterName = '',
    String reporterPhone = '',
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    DateTime? locationTime,
    bool isLastKnownLocation = false,
    required DateTime sentAt,
    bool locationPending = false,
  }) {
    final lines = <String>[
      'ARAN SOS - EMERGENCY HELP NEEDED',
      'Type: $emergencyType',
    ];
    final trimmedDetails = details.trim();
    if (trimmedDetails.isNotEmpty) {
      lines.add(
        'Details: ${trimmedDetails.length <= maxDetailsLength ? trimmedDetails : '${trimmedDetails.substring(0, maxDetailsLength)}...'}',
      );
    }
    final name = reporterName.trim();
    final phone = reporterPhone.trim();
    if (name.isNotEmpty) lines.add('Name: $name');
    if (phone.isNotEmpty) lines.add('Phone: $phone');
    if (name.isEmpty && phone.isEmpty) {
      lines.add('Sender details: not available');
    }

    if (latitude != null && longitude != null) {
      final lat = latitude.toStringAsFixed(6);
      final lng = longitude.toStringAsFixed(6);
      lines.add('Location: https://maps.google.com/?q=$lat,$lng');
      if (accuracyMeters != null) {
        lines.add('Accuracy: about ${accuracyMeters.round()} m');
      }
      if (isLastKnownLocation) {
        lines.add(
          locationTime == null
              ? 'Last known location - may not be current.'
              : 'Last known location from ${formatTime(locationTime)} - may not be current.',
        );
      }
    } else if (locationPending) {
      lines.add('Location: being found - a location SMS will follow.');
    } else {
      lines.add('Location: UNAVAILABLE - GPS could not be captured.');
    }

    lines.add('Time: ${formatTime(sentAt)}');
    return lines.join('\n');
  }

  /// The follow-up SMS once the location of an SOS sent without one is found.
  static String buildLocationUpdate({
    required String emergencyType,
    required double latitude,
    required double longitude,
    double? accuracyMeters,
    bool isLastKnownLocation = false,
    required DateTime sentAt,
  }) {
    final lines = <String>[
      'ARAN SOS - LOCATION UPDATE',
      'Type: $emergencyType',
      'Location: https://maps.google.com/?q='
          '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}',
      if (accuracyMeters != null)
        'Accuracy: about ${accuracyMeters.round()} m',
      if (isLastKnownLocation) 'Last known location - may not be current.',
      'Time: ${formatTime(sentAt)}',
    ];
    return lines.join('\n');
  }

  /// Local date and time with the UTC offset, e.g. 2026-12-13 10:42 (UTC+05:30).
  static String formatTime(DateTime time) {
    final local = time.toLocal();
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    final hh = (minutes ~/ 60).toString().padLeft(2, '0');
    final mm = (minutes % 60).toString().padLeft(2, '0');
    return '${DateFormat('yyyy-MM-dd HH:mm').format(local)} (UTC$sign$hh:$mm)';
  }
}
