import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

enum EmergencySmsComposerStatus { opened, failedToOpen, unsupported }

class EmergencySmsFallbackService {
  const EmergencySmsFallbackService();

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
