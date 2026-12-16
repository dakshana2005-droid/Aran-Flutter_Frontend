import 'package:flutter/material.dart';

import '../services/sos_auto_sms_service.dart';

/// Shown under the SOS SMS results when a number was not sent: because Android
/// has not granted the SMS permission, or because the phone or mobile network
/// rejected it (e.g. "generic failure"). Shared by the user and volunteer SOS.
/// Numbers whose result is unknown (timeout) are not included, so a resend
/// never texts a number that may already have the SOS.
///
/// "Allow SMS & resend" asks for the permission again (or opens the app's
/// settings when Android no longer shows the prompt) and then resends to the
/// numbers that failed. "Open SMS app" fills in the SOS text so the user can
/// send it with one tap.
class SosSmsPermissionActions extends StatefulWidget {
  final List<SosSmsRecipientResult> results;
  final String message;

  /// Resends the SOS to the numbers that did not send. Called after the
  /// permission is granted.
  final Future<void> Function() onResend;

  /// Asks for the permission. Defaults to the Android prompt or app settings.
  final Future<bool> Function()? requestPermission;

  /// Opens the SMS app. Defaults to [SosAutoSmsService.openSmsApp].
  final Future<bool> Function(List<String> recipients, String message)?
  openSmsApp;

  const SosSmsPermissionActions({
    super.key,
    required this.results,
    required this.message,
    required this.onResend,
    this.requestPermission,
    this.openSmsApp,
  });

  static bool isNeeded(List<SosSmsRecipientResult> results) =>
      results.any((result) => result.state == SosSmsRecipientState.failed);

  @override
  State<SosSmsPermissionActions> createState() =>
      _SosSmsPermissionActionsState();
}

class _SosSmsPermissionActionsState extends State<SosSmsPermissionActions> {
  static const _red = Color(0xFFB91C1C);
  bool _busy = false;
  String? _note;

  List<String> get _unsent => [
    for (final result in widget.results)
      if (!result.isSent) result.recipient,
  ];

  bool get _permissionIssue =>
      widget.results.any((result) => result.needsSmsPermission);

  /// Network/phone failure: the permission is fine, so just send again.
  Future<void> _resend() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _note = null;
    });
    await widget.onResend();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _allowAndResend() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _note = null;
    });
    final granted =
        await (widget.requestPermission?.call() ??
            SosAutoSmsService.requestPermissionOrOpenSettings());
    if (!mounted) return;
    if (granted) {
      await widget.onResend();
      if (!mounted) return;
      setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = false;
      _note =
          'SMS is still not allowed. In Settings, open Permissions > SMS and '
          'choose Allow, then tap "Allow SMS & resend" again. You can also '
          'use "Open SMS app".';
    });
  }

  Future<void> _openSmsApp() async {
    final opened =
        await (widget.openSmsApp?.call(_unsent, widget.message) ??
            SosAutoSmsService.openSmsApp(_unsent, widget.message));
    if (!mounted || opened) return;
    setState(() => _note = 'No SMS app could be opened on this device.');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('sos_sms_permission_actions'),
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _permissionIssue
                ? 'This app needs the SMS permission to send the SOS by itself.'
                : 'The phone could not send the SMS. Check the SIM has signal '
                      'and SMS balance, then resend, or use "Open SMS app".',
            style: const TextStyle(color: _red, fontSize: 12.5, height: 1.35),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            key: const Key('sos_sms_allow_resend_button'),
            onPressed: _busy
                ? null
                : _permissionIssue
                ? _allowAndResend
                : _resend,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: _red,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.sms_rounded, size: 18),
            label: Text(_permissionIssue ? 'Allow SMS & resend' : 'Resend SMS'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('sos_sms_open_app_button'),
            onPressed: _busy ? null : _openSmsApp,
            style: OutlinedButton.styleFrom(
              foregroundColor: _red,
              side: const BorderSide(color: _red),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Open SMS app'),
          ),
          if (_note != null) ...[
            const SizedBox(height: 8),
            Text(
              _note!,
              key: const Key('sos_sms_permission_note'),
              style: const TextStyle(
                color: _red,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
