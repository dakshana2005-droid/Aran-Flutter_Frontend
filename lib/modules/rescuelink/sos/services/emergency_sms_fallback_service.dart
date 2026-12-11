import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

enum EmergencySmsComposerStatus { opened, failedToOpen, unsupported }

class EmergencySmsFallbackService {
  const EmergencySmsFallbackService();

  static const MethodChannel _channel = MethodChannel('aran/sos_sms');

  /// Android only: sends the SMS directly from the SIM without opening the SMS app.
  /// Returns true when every recipient was handed to the carrier; false means the
  /// caller should fall back to [openComposer].
  Future<bool> sendDirect({
    required String recipient,
    required String message,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    final recipients = recipient
        .split(',')
        .map((part) => part.trim().replaceAll(RegExp(r'[^\d+]'), ''))
        .where((part) => part.isNotEmpty)
        .toSet()
        .toList();
    if (recipients.isEmpty) return false;
    try {
      final status = await Permission.sms.request();
      if (!status.isGranted) return false;
      final sent = await _channel.invokeMethod<int>('send', {
        'recipients': recipients,
        'message': message,
      });
      return sent == recipients.length;
    } catch (_) {
      return false;
    }
  }

  Uri buildSmsUri({required String recipient, required String message}) {
    // Several recipients may be given separated by commas (Android SMS apps accept this).
    final cleanRecipient = recipient
        .split(',')
        .map((part) => part.trim().replaceAll(RegExp(r'[^\d+]'), ''))
        .where((part) => part.isNotEmpty)
        .join(',');
    if (cleanRecipient.isEmpty) {
      throw ArgumentError('An SMS recipient is required.');
    }
    return Uri(
      scheme: 'sms',
      path: cleanRecipient,
      queryParameters: {'body': message},
    );
  }

  Future<bool> canOpenSmsComposer({
    required String recipient,
    required String message,
  }) async {
    if (kIsWeb) return false;
    return canLaunchUrl(buildSmsUri(recipient: recipient, message: message));
  }

  Future<EmergencySmsComposerStatus> openComposer({
    required String recipient,
    required String message,
  }) async {
    if (kIsWeb) return EmergencySmsComposerStatus.unsupported;
    final uri = buildSmsUri(recipient: recipient, message: message);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return opened
          ? EmergencySmsComposerStatus.opened
          : EmergencySmsComposerStatus.failedToOpen;
    } catch (_) {
      return EmergencySmsComposerStatus.failedToOpen;
    }
  }
}
