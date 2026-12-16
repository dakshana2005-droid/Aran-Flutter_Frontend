import 'package:flutter/material.dart';

import '../../home/widgets/nearfix_palette.dart';
import '../services/provider_job_payment.dart';

/// Rounded white card used by the provider payment screens.
class ProviderPaymentCard extends StatelessWidget {
  const ProviderPaymentCard({super.key, required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
    decoration: BoxDecoration(
      color: NearFixPalette.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: NearFixPalette.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: const TextStyle(
              color: NearFixPalette.navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...children,
      ],
    ),
  );
}

/// "Label ........ value" row.
class ProviderPaymentRow extends StatelessWidget {
  const ProviderPaymentRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: emphasize ? NearFixPalette.navy : NearFixPalette.slate,
              fontSize: emphasize ? 15 : 14,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? NearFixPalette.navy,
              fontSize: emphasize ? 16 : 14,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Back button + centred title, as on the other NearFix provider screens.
class ProviderPaymentTopBar extends StatelessWidget {
  const ProviderPaymentTopBar({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
    child: Row(
      children: [
        Material(
          color: NearFixPalette.white,
          shape: const CircleBorder(
            side: BorderSide(color: NearFixPalette.vividOrange, width: 1.2),
          ),
          child: InkWell(
            key: const ValueKey('provider_payment_back_button'),
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(Icons.arrow_back_rounded, color: NearFixPalette.navy),
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: NearFixPalette.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 46),
      ],
    ),
  );
}

/// Orange-to-gold primary button with an optional busy state.
class ProviderPaymentPrimaryButton extends StatelessWidget {
  const ProviderPaymentPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    return Opacity(
      opacity: enabled || busy ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [NearFixPalette.vividOrange, NearFixPalette.gold],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: NearFixPalette.vividOrange.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onTap : null,
            child: Center(
              child: busy
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          providerPaymentText(context, 'Confirming…'),
                          style: _labelStyle,
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 21),
                          const SizedBox(width: 8),
                        ],
                        Flexible(child: Text(label, style: _labelStyle)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  static const _labelStyle = TextStyle(
    color: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.3,
  );
}

/// White button with the orange border used for secondary actions.
class ProviderPaymentOutlinedButton extends StatelessWidget {
  const ProviderPaymentOutlinedButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: NearFixPalette.vividOrange, size: 20),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: NearFixPalette.navy,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: NearFixPalette.white,
        side: const BorderSide(color: NearFixPalette.vividOrange, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

/// Readable labels for a payment.
String paymentMethodLabel(BuildContext context, ProviderJobPayment payment) {
  final method = payment.method?.toLowerCase();
  if (method == null) return providerPaymentText(context, 'Not selected yet');
  if (method == 'cash') return providerPaymentText(context, 'Cash on Delivery');
  return providerPaymentText(context, 'Online payment (card)');
}

String paymentStatusLabel(BuildContext context, ProviderJobPayment payment) =>
    providerPaymentText(context, switch (payment.state) {
      ProviderPaymentState.awaitingCustomer => 'Awaiting Customer Payment',
      ProviderPaymentState.awaitingCash => 'Awaiting Cash Confirmation',
      ProviderPaymentState.onlinePending => 'Payment Processing',
      ProviderPaymentState.failed => 'Payment Failed',
      ProviderPaymentState.paid => 'Paid',
    });

Color paymentStatusColor(ProviderJobPayment payment) => switch (payment.state) {
  ProviderPaymentState.paid => NearFixPalette.verifiedGreen,
  ProviderPaymentState.failed => const Color(0xFFDC2626),
  _ => const Color(0xFFB45309),
};

/// "16 Dec 2026, 7:28 PM"
String formatPaymentDateTime(DateTime value) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour < 12 ? 'AM' : 'PM';
  return '${value.day} ${months[value.month - 1]} ${value.year}, '
      '$hour:$minute $period';
}

/// The amount rows shared by the details screen and the receipt.
List<Widget> paymentAmountRows(
  BuildContext context,
  ProviderJobPayment payment, {
  required String totalLabel,
}) {
  String money(double? value) => value == null ? '—' : formatPaymentLkr(value);
  return [
    ProviderPaymentRow(
      label: providerPaymentText(context, 'Service charge'),
      value: money(payment.serviceCharge),
    ),
    if (payment.materialsCharge > 0)
      ProviderPaymentRow(
        label: providerPaymentText(context, 'Materials & parts'),
        value: money(payment.materialsCharge),
      ),
    if (payment.inspectionCharge > 0)
      ProviderPaymentRow(
        label: providerPaymentText(context, 'Inspection fee'),
        value: money(payment.inspectionCharge),
      ),
    ProviderPaymentRow(
      label: providerPaymentText(context, 'Transport fee'),
      value: money(payment.transportFee),
    ),
    const Divider(height: 18, color: Color(0xFFE2E8F0)),
    ProviderPaymentRow(
      label: providerPaymentText(context, totalLabel),
      value: money(payment.total),
      emphasize: true,
    ),
  ];
}

/// Label shown on simulated (development) payments.
class SimulatedPaymentNote extends StatelessWidget {
  const SimulatedPaymentNote({super.key});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('provider_payment_simulated_note'),
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7ED),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFFED7AA)),
    ),
    child: Text(
      providerPaymentText(
        context,
        'Simulated payment — no real money moved.',
      ),
      style: const TextStyle(
        color: Color(0xFF9A3412),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
