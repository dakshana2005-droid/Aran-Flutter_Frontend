import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_delivery_completed_screen.dart';
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell, VolunteerPickupProgressBar;
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Optional callback invoked when the volunteer taps "Start delivery" on
/// Screen 23 to enter the delivery workflow (Screen 24, when implemented).
typedef VolunteerStartDeliveryCallback = Future<void> Function(
  BuildContext context,
  VolunteerTaskItem task,
);

/// Screen 23: Collected (Pickup Confirmed + Next Delivery Destination).
///
/// Displayed strictly after authorized donor handover verification and
/// collection confirmation succeed. Keeps collection status (`Collected`)
/// distinct from delivery completion (`Delivered` / `Completed`).
class VolunteerCollectionConfirmedScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerPickupCollectionConfirmation confirmation;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final VolunteerStartDeliveryCallback? onStartDelivery;
  final bool hasInternetConnection;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedDeliveryLocationListenable;
  final VolunteerDetectDeliveryLocationCallback? onDetectDeliveryLocation;
  final VolunteerStartDeliveryNavigationCallback? onStartDeliveryNavigation;
  final VolunteerMarkDeliveryArrivedCallback? onMarkDeliveryArrived;
  final VolunteerVerifyDeliveryCodeCallback? onVerifyDeliveryCode;
  final VolunteerRequestRecipientRecoveryCallback? onRequestRecipientRecovery;
  final VolunteerPickDeliveryPhotoCallback? onPickDeliveryPhoto;
  final VolunteerVerifyHubHandoverCallback? onVerifyHubHandover;
  final VolunteerRequestCoordinatorRecoveryCallback?
      onRequestCoordinatorRecovery;
  final VolunteerDeliveryCompletedCallback? onDeliveryCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final DateTime Function()? nowProvider;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;

  const VolunteerCollectionConfirmedScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    required this.confirmation,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.onStartDelivery,
    this.hasInternetConnection = true,
    this.simulatedDeliveryLocationListenable,
    this.onDetectDeliveryLocation,
    this.onStartDeliveryNavigation,
    this.onMarkDeliveryArrived,
    this.onVerifyDeliveryCode,
    this.onRequestRecipientRecovery,
    this.onPickDeliveryPhoto,
    this.onVerifyHubHandover,
    this.onRequestCoordinatorRecovery,
    this.onDeliveryCompleted,
    this.onBackToHome,
    this.nowProvider,
    this.onReportProblem,
    this.onTaskUpdated,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  @override
  State<VolunteerCollectionConfirmedScreen> createState() =>
      _VolunteerCollectionConfirmedScreenState();
}

class _VolunteerCollectionConfirmedScreenState
    extends State<VolunteerCollectionConfirmedScreen> {
  bool _isStartingDelivery = false;
  bool _isReportingProblem = false;
  late VolunteerTaskItem _currentTask;

  @override
  void initState() {
    super.initState();
    _currentTask = widget.task;
  }

  @override
  void didUpdateWidget(covariant VolunteerCollectionConfirmedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.task != oldWidget.task) {
      _currentTask = widget.task;
    }
  }

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      widget.task.isAssigned &&
      (widget.applicationRecord.volunteerId?.trim().isNotEmpty ?? false);

  bool get _isSimulatedConfirmation =>
      widget.confirmation.isSimulated ||
      widget.applicationRecord.isSimulatedPreview ||
      widget.task.isSimulatedPreviewData;

  String _taskHeaderSubtitle() {
    final ref = (widget.task.referenceCode ?? '').trim();
    if (ref.isNotEmpty) {
      return '$ref · ${widget.task.title}';
    }
    return '${widget.task.id} · ${widget.task.title}';
  }

  String _formatConfirmedTime(DateTime timestamp) {
    final hour24 = timestamp.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  String _resolvedDestinationName(VolunteerRegistrationL10n l10n) {
    final explicitName = (widget.task.deliveryDestinationName ?? '').trim();
    if (explicitName.isNotEmpty) return explicitName;
    final dropoff = (widget.task.protectedDropoffAddress ?? '').trim();
    if (dropoff.isNotEmpty) return dropoff;
    return l10n.deliveryDestinationUnavailableLabel;
  }

  String? _resolvedDestinationAddress() {
    final explicitAddress =
        (widget.task.deliveryDestinationAddress ?? '').trim();
    if (explicitAddress.isNotEmpty) return explicitAddress;
    final dropoff = (widget.task.protectedDropoffAddress ?? '').trim();
    final destName = (widget.task.deliveryDestinationName ?? '').trim();
    if (destName.isNotEmpty && dropoff.isNotEmpty && dropoff != destName) {
      return dropoff;
    }
    return null;
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(widget.task);
    }
  }

  Future<void> _handleStartDelivery() async {
    if (_isStartingDelivery || !_isAuthorized) return;
    final l10n = _l10n;
    final hasCollectionRecord =
        _currentTask.pickupStage == VolunteerPickupStage.collected ||
            _currentTask.collectionConfirmation != null ||
            widget.confirmation.taskId == _currentTask.id;
    if (!hasCollectionRecord) {
      _showSnackBar(l10n.deliveryRequiresCollectedError, isError: true);
      return;
    }

    if (widget.onStartDelivery != null) {
      setState(() {
        _isStartingDelivery = true;
      });
      var started = false;
      try {
        await widget.onStartDelivery!(context, _currentTask);
        started = true;
      } catch (_) {
        // The live handler already showed the server's message.
      } finally {
        if (mounted) {
          setState(() {
            _isStartingDelivery = false;
          });
        }
      }
      // Demo flow: once the server has started the delivery, open the
      // Active Delivery screen below instead of staying on this screen.
      if (!started || !mounted) return;
    }

    if (_currentTask.isDeliveryCompleted) {
      final deliveryConfirmation = _currentTask.deliveryConfirmation;
      if (deliveryConfirmation == null) {
        _showSnackBar(l10n.alreadyDeliveredNotice);
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-delivery-completed'),
          builder: (_) => VolunteerDeliveryCompletedScreen(
            applicationRecord: widget.applicationRecord,
            task: _currentTask,
            confirmation: deliveryConfirmation,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onBackToHome: widget.onBackToHome,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
      );
      return;
    }

    final deliveryTask = _currentTask.collectionConfirmation != null
        ? _currentTask
        : _currentTask.copyWith(
            pickupStage: VolunteerPickupStage.collected,
            collectionConfirmation: widget.confirmation,
          );

    final returned = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-active-delivery'),
        builder: (_) => VolunteerActiveDeliveryScreen(
          applicationRecord: widget.applicationRecord,
          task: deliveryTask,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: widget.unreadNotificationCount,
          hasInternetConnection: widget.hasInternetConnection,
          simulatedDeliveryLocationListenable:
              widget.simulatedDeliveryLocationListenable,
          onDetectDeliveryLocation: widget.onDetectDeliveryLocation,
          onStartDeliveryNavigation: widget.onStartDeliveryNavigation,
          onMarkDeliveryArrived: widget.onMarkDeliveryArrived,
          onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
          onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
          onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
          onVerifyHubHandover: widget.onVerifyHubHandover,
          onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
          onReportProblem: widget.onReportProblem,
          onTaskUpdated: (updated) {
            if (mounted) {
              setState(() {
                _currentTask = updated;
              });
            }
            widget.onTaskUpdated?.call(updated);
          },
          onDeliveryCompleted: (completedTask, updatedCompletedToday) {
            if (mounted) {
              setState(() {
                _currentTask = completedTask;
              });
            }
            widget.onDeliveryCompleted?.call(
              completedTask,
              updatedCompletedToday,
            );
          },
          onBackToHome: widget.onBackToHome,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: widget.onSosTriggered,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
    if (!mounted || returned == null) return;
    setState(() {
      _currentTask = returned;
    });
    widget.onTaskUpdated?.call(returned);
  }

  Future<void> _handleReportProblem() async {
    if (_isReportingProblem) return;
    final l10n = _l10n;

    final reason = await showVolunteerTaskProblemDialog(
      context: context,
      l10n: l10n,
    );
    if (reason == null || !mounted) return;

    if (widget.onReportProblem == null) {
      _showSnackBar(l10n.reportProblemUnavailableError, isError: true);
      return;
    }

    setState(() {
      _isReportingProblem = true;
    });

    var ok = false;
    try {
      ok = await widget.onReportProblem!(widget.task, reason);
    } catch (_) {
      ok = false;
    }

    if (!mounted) return;
    setState(() {
      _isReportingProblem = false;
    });
    _showSnackBar(
      ok ? l10n.reportProblemSuccessMessage : l10n.reportProblemUnavailableError,
      isError: !ok,
    );
  }

  void _handleNotificationsTap() {
    if (widget.onNotificationsPressed != null) {
      widget.onNotificationsPressed!();
      return;
    }
    final l10n = _l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.notificationsHeading),
        content: Text(l10n.noNotificationsMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.closeTooltip),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? VolunteerRegPalette.requiredRed : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: _handleBack,
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey:
                  const Key('volunteer_collected_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_collected_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: _handleNotificationsTap,
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: !_isAuthorized
                      ? _buildUnauthorizedView(l10n)
                      : _buildAuthorizedContent(l10n),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: VolunteerBottomNavBar(
        activeTab: VolunteerNavTab.myTasks,
        isSosActive: false,
        l10n: l10n,
        onTabSelected: (tab) {
          if (widget.onTabSelected != null) {
            widget.onTabSelected!(tab);
            return;
          }
          if (tab == VolunteerNavTab.home) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        onSosTriggered: widget.onSosTriggered ?? () {},
        onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
      ),
    );
  }

  Widget _buildUnauthorizedView(VolunteerRegistrationL10n l10n) {
    return Center(
      key: const Key('volunteer_collected_unauthorized_view'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 40,
                color: VolunteerRegPalette.accentTeal,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.donorPickupUnauthorizedTitle,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.donorPickupUnauthorizedBody,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.backTooltip),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorizedContent(VolunteerRegistrationL10n l10n) {
    final formattedTime = _formatConfirmedTime(widget.confirmation.confirmedAt);
    final summaryText = l10n.pickupConfirmedSummary(
      quantitySummary: widget.confirmation.formattedCollectedSummary,
      donorName: widget.confirmation.donorName,
      formattedTime: formattedTime,
    );

    final destinationName = _resolvedDestinationName(l10n);
    final destinationAddress = _resolvedDestinationAddress();
    final routeSummary = widget.task.formattedDeliveryRouteSummary;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.collectedTitle,
            key: const Key('volunteer_collected_title'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _taskHeaderSubtitle(),
            key: const Key('volunteer_collected_task_subtitle'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 14),
          VolunteerPickupProgressBar(
            l10n: l10n,
            activeStage: VolunteerPickupStage.collected,
            allCompleted: true,
          ),
          const SizedBox(height: 18),
          Container(
            key: const Key('volunteer_collected_confirmation_card'),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F6EC),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFC8EBD7),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0A2248),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: const BoxDecoration(
                    color: Color(0xFFCDEFD9),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E8E4E),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.pickupConfirmedHeading,
                  key: const Key('volunteer_collected_confirmed_heading'),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0A4B2E),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  summaryText,
                  key: const Key('volunteer_collected_summary_text'),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF285941),
                      height: 1.45,
                    ),
                  ),
                ),
                if (widget.confirmation.hasAnyDiscrepancy) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('volunteer_collected_discrepancy_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFB4DFC5)),
                    ),
                    child: Text(
                      l10n.originalExpectedQuantityLabel(
                        widget.confirmation.formattedExpectedSummary,
                      ),
                      textAlign: TextAlign.center,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E563B),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_isSimulatedConfirmation) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('volunteer_collected_simulated_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: VolunteerRegPalette.navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.simulatedCollectionConfirmedBadge,
                      textAlign: TextAlign.center,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            key: const Key('volunteer_collected_next_deliver_card'),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: VolunteerRegPalette.cardBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x090A2248),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.nextDeliverEyebrow,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F6F4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_outlined,
                        color: VolunteerRegPalette.accentTeal,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            destinationName,
                            key: const Key(
                              'volunteer_collected_destination_name',
                            ),
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: VolunteerRegPalette.navy,
                              ),
                            ),
                          ),
                          if (destinationAddress != null &&
                              destinationAddress.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              destinationAddress,
                              key: const Key(
                                'volunteer_collected_destination_address',
                              ),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 13.5,
                                  color: VolunteerRegPalette.mutedSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        l10n.distanceFieldLabel,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13,
                            color: VolunteerRegPalette.mutedSlate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          routeSummary ?? l10n.routingDistanceUnavailableLabel,
                          key: const Key('volunteer_collected_route_distance'),
                          textAlign: TextAlign.right,
                          style: l10n.applyStyle(
                            TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: routeSummary != null
                                  ? VolunteerRegPalette.navy
                                  : VolunteerRegPalette.mutedSlate,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.task.isDeliveryRoutingSimulated ||
                    (widget.task.isSimulatedPreviewData &&
                        routeSummary != null)) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      key: const Key(
                        'volunteer_collected_simulated_route_badge',
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: VolunteerRegPalette.headerTeal,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.simulatedRoutingBadge,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            key: const Key('volunteer_collected_start_delivery_button'),
            onPressed: _isStartingDelivery ? null : _handleStartDelivery,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: _isStartingDelivery
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.near_me_outlined, size: 19),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.startDeliveryButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              key: const Key('volunteer_collected_report_problem_link'),
              borderRadius: BorderRadius.circular(8),
              onTap: _isReportingProblem ? null : _handleReportProblem,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Text(
                  l10n.reportProblemSimpleLink,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: VolunteerRegPalette.mutedSlate,
                      decoration: TextDecoration.underline,
                      decorationColor: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
