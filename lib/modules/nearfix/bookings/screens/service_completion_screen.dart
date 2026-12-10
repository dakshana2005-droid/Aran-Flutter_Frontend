import '../widgets/customer_lifecycle_ui.dart';
import '../../payments/screens/customer_payment_method_sheet.dart';
import 'customer_booking_workflow_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../earnings/services/demo_earnings_store.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../../feedback/repositories/service_concern_repository.dart';
import '../../feedback/screens/booking_review_screens.dart';
import '../../feedback/screens/report_service_concern_screen.dart';

class ServiceCompletionScreen extends StatefulWidget {
  const ServiceCompletionScreen({super.key, this.booking, this.bookingId});

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<ServiceCompletionScreen> createState() =>
      _ServiceCompletionScreenState();
}

class _ServiceCompletionScreenState extends State<ServiceCompletionScreen> {
  final _notes = TextEditingController();
  BookingModel? _booking;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final id = widget.bookingId ?? widget.booking?.id;
    _booking = id == null ? null : BookingRepository.getBookingById(id);
    _booking ??= widget.booking;
    _notes.text = _booking?.customerCompletionNotes ?? '';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _back() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      final booking = _booking;
      if (booking == null) {
        context.go('/nearfix/bookings');
      } else {
        context.go(
          booking.customerLifecycle == null
              ? '/nearfix/bookings/bill?id=${Uri.encodeComponent(booking.id)}'
              : '/nearfix/bookings/summary?id=${Uri.encodeComponent(booking.id)}',
          extra: booking,
        );
      }
    }
  }

  Future<void> _confirm(BookingModel booking) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final api = container.read(nearFixBookingApiRepositoryProvider);
      final jobs = await api.getJobs();
      final job = jobs
          .where((item) => item['bookingId']?.toString() == booking.id)
          .firstOrNull;
      if (job == null) throw StateError('Live job not found.');
      await api.confirmJobCompletion(job['jobId']?.toString() ?? '');
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Completion could not be confirmed by the backend.',
          ),
        ),
      );
      return;
    }
    final completed = BookingRepository.confirmCustomerCompletion(
      booking.id,
      _notes.text,
      expectedRequestAt: booking.customerLifecycle?.completionRequestedAt,
    );
    if (completed == null) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _booking = BookingRepository.getBookingById(booking.id) ?? booking;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Completion could not be confirmed. Check the booking status and try again.',
          ),
        ),
      );
      return;
    }

    if (completed.customerLifecycle != null) {
      if (!mounted) return;
      setState(() => _booking = completed);
      await resumeCustomerPayment(context, completed.id);
      if (mounted) setState(() => _submitting = false);
      return;
    }

    DemoEarningsStore.recordCompletedService(completed);
    if (completed.hasActualPayment) {
      DemoEarningsStore.recordCustomerPayment(
        completed.id,
        method: completed.selectedPaymentMethod,
      );
    }
    if (!mounted) return;
    openCompletedBooking(context, completed.id, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ColoredBox(
            color: AppTheme.scaffoldBg,
            child: SafeArea(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      const SizedBox(width: double.infinity, height: 48),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 48),
                        child: NearFixCustomerText(
                          'Service Completion',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          key: const ValueKey('service_completion_back_button'),
                          onPressed: _back,
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                      children: [
                        if (booking?.customerLifecycle != null)
                          const LifecycleHero(
                            icon: Icons.assignment_turned_in_outlined,
                            title: 'Confirm Service Completion',
                            description: 'Please review the completed work before confirming your service.',
                          )
                        else
                          const NearFixCustomerText(
                            'Verify the service and confirm completion.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        const SizedBox(height: 16),
                        if (booking == null)
                          const NearFixCustomerText('Booking unavailable.')
                        else ...[
                          if (booking.isSimulated &&
                              booking.hasActualPayment &&
                              booking.usesOnlinePayment)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _paymentCard(booking),
                            ),
                          _providerCard(booking),
                          const SizedBox(height: 12),
                          _serviceCard(booking),
                          if (booking.customerLifecycle
                              case final lifecycle?) ...[
                            const SizedBox(height: 12),
                            if (lifecycle.completionRequestedAt
                                case final requestedAt?)
                              LifecyclePanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const NearFixCustomerText(
                                      'Service Completion Requested',
                                    ),
                                    Text(
                                      DateFormat.yMMMd().add_jm().format(
                                        requestedAt.toLocal(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 12),
                            LifecyclePanel(
                              tint: const Color(0xFFFFFBEB),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const NearFixCustomerText('Final Amount'),
                                  Text(
                                    _amount(booking),
                                    style: const TextStyle(
                                      color: AppTheme.primaryOrange,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  NearFixCustomerText(
                                    booking.displayPaymentStatus,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            const LifecyclePanel(
                              tint: Color(0xFFFFF7ED),
                              child: NearFixCustomerText(
                                'Confirm completion only if the agreed service has been completed satisfactorily.',
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),
                          _card(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const NearFixCustomerText(
                                  'Notes (Optional)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.darkNavy,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  key: const ValueKey('completion_notes_field'),
                                  controller: _notes,
                                  minLines: 3,
                                  maxLines: 5,
                                  maxLength: 500,
                                  style: const TextStyle(
                                    fontFamilyFallback: ['NearFixNotoTamil'],
                                  ),
                                  readOnly:
                                      booking.status == BookingStatus.completed,
                                  decoration: InputDecoration(
                                    hintText: context.customerLabel(
                                      'Add any notes about the service (e.g., work completed, parts replaced, etc.).',
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!booking.canConfirmCustomerCompletion) ...[
                            const SizedBox(height: 12),
                            NearFixCustomerText(
                              booking.status == BookingStatus.completed
                                  ? 'Service Completed'
                                  : booking.usesOnlinePayment &&
                                        !booking.hasActualPayment
                                  ? 'Confirm your demo payment before confirming completion.'
                                  : 'Service completion is locked until the quote is approved and work is marked finished.',
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  if (booking != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              key: ValueKey(
                                booking.canConfirmCustomerCompletion
                                    ? 'confirm_completion_button'
                                    : 'confirm_completion_disabled_button',
                              ),
                              onPressed:
                                  booking.canConfirmCustomerCompletion &&
                                      !_submitting
                                  ? () => _confirm(booking)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                elevation: 0,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Ink(
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: booking.canConfirmCustomerCompletion
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFFFE5800),
                                            Color(0xFFF59E0B),
                                          ],
                                        )
                                      : null,
                                  color: booking.canConfirmCustomerCompletion
                                      ? null
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: NearFixCustomerText(
                                    'Confirm Completion',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (booking.customerLifecycle != null)
                            LifecycleAction(
                              label: 'Reject Completion',
                              outlined: true,
                              destructive: true,
                              onPressed: booking.canConfirmCustomerCompletion
                                  ? () => openBookingWorkflow(
                                      context,
                                      booking.id,
                                      'reject',
                                    )
                                  : null,
                            ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 54,
                            child: OutlinedButton.icon(
                              key: const ValueKey('report_service_concern'),
                              onPressed:
                                  ServiceConcernRepository.canReport(booking) &&
                                      !_submitting
                                  ? () => openServiceConcern(
                                      context,
                                      booking.id,
                                      booking.providerId,
                                    )
                                  : null,
                              icon: const ServiceConcernShield(),
                              label: const NearFixCustomerText(
                                'Report a Concern',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFFB93800),
                                fixedSize: const Size.fromHeight(42),
                                tapTargetSize: MaterialTapTargetSize.padded,
                                side: const BorderSide(
                                  color: AppTheme.primaryOrange,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _amount(BookingModel booking) =>
      'LKR ${NumberFormat.decimalPatternDigits(locale: 'en', decimalDigits: booking.effectiveAmount % 1 == 0 ? 0 : 2).format(booking.effectiveAmount)}';

  Widget _card(Widget child, {Color color = Colors.white, Key? key}) =>
      Container(
        key: key,
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      );

  Widget _paymentCard(BookingModel booking) => _card(
    Row(
      children: [
        const Icon(Icons.check_circle, color: Color(0xFF16A34A)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NearFixCustomerText(
                'Payment Successful (Demo)',
                style: TextStyle(
                  color: Color(0xFF166534),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _amount(booking),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const NearFixCustomerText('Online Payment'),
              const NearFixCustomerText(
                'Your simulated payment is complete. No real money was charged.',
              ),
            ],
          ),
        ),
      ],
    ),
    color: const Color(0xFFF0FDF4),
    key: const ValueKey('completion_payment_success'),
  );

  Widget _providerCard(BookingModel booking) {
    final provider = ProviderRepository.allProviders
        .where((item) => item.id == booking.providerId)
        .firstOrNull;
    final canOpen = provider != null && GoRouter.maybeOf(context) != null;
    return _card(
      InkWell(
        onTap: canOpen
            ? () => context.push(
                '/nearfix/providers/${Uri.encodeComponent(booking.providerId)}',
              )
            : null,
        child: Row(
          children: [
            NearFixProviderAvatar(
              providerId: booking.providerId,
              providerName: booking.providerName,
              avatarAsset: booking.providerAvatar,
              size: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.providerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  NearFixCustomerText(booking.category),
                  if (provider != null && provider.reviewCount > 0)
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppTheme.primaryOrange,
                        ),
                        Text(
                          '${provider.rating.toStringAsFixed(1)} (${provider.reviewCount})',
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (canOpen) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  Widget _serviceCard(BookingModel booking) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '#${booking.id}',
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 4),
        Text(
          booking.serviceNames.isEmpty
              ? booking.category
              : booking.serviceNames.join(' / '),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppTheme.darkNavy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${DateFormat.yMMMd().format(booking.scheduledDate)} / ${booking.timeSlot}',
        ),
        const SizedBox(height: 8),
        if (booking.customerLifecycle == null)
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 18,
                color: AppTheme.primaryOrange,
              ),
              const SizedBox(width: 6),
              const Expanded(child: NearFixCustomerText('Total Amount')),
              Text(
                _amount(booking),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryOrange,
                ),
              ),
            ],
          ),
        if (booking.customerLifecycle != null)
          NearFixCustomerText(booking.progressTitle),
        if (booking.customerLifecycle == null && !booking.usesOnlinePayment)
          const NearFixCustomerText('Cash Payment'),
        if (booking.customerLifecycle == null && !booking.hasActualPayment)
          NearFixCustomerText(booking.displayPaymentStatus),
      ],
    ),
    key: const ValueKey('completion_booking_card'),
  );
}
