import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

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

enum SosSmsRecipientState { sending, sent, failed, notConfirmed }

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

  bool get isSent => state == SosSmsRecipientState.sent;
}

/// Sends one SMS to each recipient and reports the result for each of them.
typedef SosSmsBatchSender = Future<List<SosSmsRecipientResult>> Function(
  List<String> recipients,
  String message,
);

/// Android only: sends the SOS SMS from the phone's SIM, one result per recipient.
class SosAutoSmsService {
  const SosAutoSmsService();

  static const MethodChannel _channel = MethodChannel('aran/sos_sms');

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
    } else {
      lines.add('Location: UNAVAILABLE - GPS could not be captured.');
    }

    lines.add('Time: ${formatTime(sentAt)}');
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
