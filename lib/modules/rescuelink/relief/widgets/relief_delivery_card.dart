import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../home/screens/rescuelink_home_screen.dart' show RescueLinkColors;

/// Volunteer delivery status and the recipient's 6-digit delivery code for an
/// approved relief request. Shows nothing until a volunteer task exists.
class ReliefDeliveryCard extends ConsumerStatefulWidget {
  const ReliefDeliveryCard({super.key, required this.reliefRequestId});

  final String reliefRequestId;

  @override
  ConsumerState<ReliefDeliveryCard> createState() => _ReliefDeliveryCardState();
}

class _ReliefDeliveryCardState extends ConsumerState<ReliefDeliveryCard> {
  Timer? _poll;
  Map<String, dynamic>? _delivery;
  String? _code;
  DateTime? _codeExpires;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  String get _base => '/rescuelink/relief-requests/${widget.reliefRequestId}';

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final r = await ref
          .read(apiClientProvider)
          .get<Map<String, dynamic>?>(
            '$_base/delivery',
            requiresAuth: true,
            decoder: (json) =>
                json is Map ? Map<String, dynamic>.from(json) : null,
          );
      if (!mounted) return;
      setState(() => _delivery = r.data);
    } catch (_) {
      // Not available (guest, offline): keep whatever is shown.
    }
  }

  Future<void> _getCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(apiClientProvider)
          .post<Map<String, dynamic>>(
            '$_base/delivery-code',
            requiresAuth: true,
            decoder: (json) => Map<String, dynamic>.from(json as Map),
          );
      if (!mounted) return;
      setState(() {
        _code = r.data?['code']?.toString();
        _codeExpires = DateTime.tryParse(
          r.data?['expiresAtUtc']?.toString() ?? '',
        )?.toLocal();
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is AppException && error.message.isNotEmpty
            ? error.message
            : 'Could not get a delivery code. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _stageText(String stage, String? volunteer) {
    final who = (volunteer ?? '').isEmpty ? 'A volunteer' : volunteer!;
    return switch (stage) {
      'Open' => 'Waiting for a volunteer to accept',
      'Accepted' || 'ArrivedAtPickup' => '$who is collecting the supplies',
      'Collected' => '$who has collected the supplies',
      'OnTheWay' => '$who is on the way to you',
      'ArrivedAtDestination' => '$who has arrived',
      'Delivered' => 'Delivered',
      _ => stage,
    };
  }

  @override
  Widget build(BuildContext context) {
    final delivery = _delivery;
    if (delivery == null) return const SizedBox.shrink();
    final stage = delivery['stage']?.toString() ?? 'Open';
    final canShowCode = stage == 'OnTheWay' || stage == 'ArrivedAtDestination';

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E9F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Volunteer delivery',
              style: TextStyle(
                color: RescueLinkColors.navy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _stageText(stage, delivery['volunteerFirstName']?.toString()),
              style: const TextStyle(
                color: Color(0xFF334A64),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (canShowCode) ...[
              const SizedBox(height: 12),
              if (_code == null)
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _getCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: RescueLinkColors.darkTeal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Show my delivery code',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                )
              else ...[
                const Text(
                  'Give this code to the volunteer when they hand over the supplies.',
                  style: TextStyle(color: Color(0xFF526579), fontSize: 12),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _code!.split('').join(' '),
                    key: const Key('relief_delivery_code'),
                    style: const TextStyle(
                      color: RescueLinkColors.navy,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                if (_codeExpires != null)
                  Center(
                    child: Text(
                      'Valid until ${_clock(_codeExpires!)}',
                      style: const TextStyle(
                        color: Color(0xFF526579),
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFD92D20),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
  }
}
