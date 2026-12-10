import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_collection_confirmed_screen.dart'
    show VolunteerStartDeliveryCallback;
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_donor_pickup_screen.dart'
    show
        VolunteerDonorPickupScreen,
        VolunteerIssuePickupQrTokenCallback,
        VolunteerNextEnterDonorCodeCallback,
        VolunteerPickupArrivedCallback,
        VolunteerPickupLocationDetector,
        VolunteerPickupNavigateCallback;
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_sos_sent_screen.dart' show VolunteerPhoneDialCallback;
import 'volunteer_verify_pickup_screen.dart'
    show
        VolunteerRequestDonorCodeRecoveryCallback,
        VolunteerVerifyPickupCodeCallback;

/// Async callback to report an issue with [task] back to coordinators.
/// Returns `true` only when the server acknowledges receipt of the report.
typedef VolunteerTaskProblemReportCallback = Future<bool> Function(
  VolunteerTaskItem task,
  String reason,
);

/// Async callback to request server-authorized assignment for [task].
/// Returns the server-updated [VolunteerTaskItem] (`isAssigned: true`) on success,
/// or `null` if unavailable / already taken by another volunteer.
typedef VolunteerTaskAcceptCallback = Future<VolunteerTaskItem?> Function(
  VolunteerTaskItem task,
);

/// Screen 17: Volunteer Task Details.
///
/// Displays dynamic task information, skill/vehicle matching, strict privacy
/// masking prior to server-confirmed acceptance, problem reporting, completion
/// deadline, and server-verified task acceptance.
class VolunteerTaskDetailsScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final bool isVolunteerAvailable;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final VolunteerTaskAcceptCallback? onAcceptTask;
  final ValueChanged<VolunteerTaskItem>? onTaskAcceptedNavigate;
  final bool openDonorPickupOnAccept;
  final VolunteerPickupLocationDetector? onDetectPickupLocation;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedPickupLocationListenable;
  final VolunteerPickupNavigateCallback? onNavigateToPickup;
  final VolunteerPickupArrivedCallback? onMarkArrived;
  final VolunteerPhoneDialCallback? onCallDonor;
  final VolunteerIssuePickupQrTokenCallback? onIssueQrToken;
  final VolunteerNextEnterDonorCodeCallback? onNextEnterDonorCode;
  final VolunteerVerifyPickupCodeCallback? onVerifyPickupCode;
  final VolunteerRequestDonorCodeRecoveryCallback? onRequestDonorCodeRecovery;
  final VolunteerStartDeliveryCallback? onStartDelivery;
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
  final bool hasInternetConnection;
  final bool hasDurableOfflineSync;
  final Uint8List? volunteerPhotoBytes;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerTaskDetailsScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    required this.isVolunteerAvailable,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.onAcceptTask,
    this.onTaskAcceptedNavigate,
    this.openDonorPickupOnAccept = true,
    this.onDetectPickupLocation,
    this.simulatedPickupLocationListenable,
    this.onNavigateToPickup,
    this.onMarkArrived,
    this.onCallDonor,
    this.onIssueQrToken,
    this.onNextEnterDonorCode,
    this.onVerifyPickupCode,
    this.onRequestDonorCodeRecovery,
    this.onStartDelivery,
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
    this.hasInternetConnection = true,
    this.hasDurableOfflineSync = false,
    this.volunteerPhotoBytes,
    this.onReportProblem,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerTaskDetailsScreen> createState() =>
      _VolunteerTaskDetailsScreenState();
}

class _VolunteerTaskDetailsScreenState
    extends State<VolunteerTaskDetailsScreen> {
  late VolunteerTaskItem _task;
  bool _isAccepting = false;
  bool _isReporting = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _canAcceptTask =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      widget.isVolunteerAvailable &&
      _task.isOpenForAcceptance &&
      _task.meetsAllRequirements(widget.applicationRecord) &&
      !_isAccepting;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
  }

  @override
  void didUpdateWidget(covariant VolunteerTaskDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task != widget.task) {
      _task = widget.task;
    }
  }

  void _handleBackOrNotNow() {
    if (_isAccepting) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop<VolunteerTaskItem?>(null);
    }
  }

  Future<void> _handleAcceptTask() async {
    if (!_canAcceptTask) return;
    final l10n = _l10n;
    final acceptCallback = widget.onAcceptTask;

    if (acceptCallback == null) {
      _showSnackBar(l10n.taskAlreadyTakenError, isError: true);
      return;
    }

    setState(() {
      _isAccepting = true;
    });

    VolunteerTaskItem? assigned;
    try {
      assigned = await acceptCallback(_task);
    } catch (_) {
      assigned = null;
    }

    if (!mounted) return;
    setState(() {
      _isAccepting = false;
    });

    if (assigned == null || !assigned.isAssigned) {
      _showSnackBar(l10n.taskAlreadyTakenError, isError: true);
      return;
    }

    setState(() {
      _task = assigned!;
    });

    if (widget.onTaskAcceptedNavigate != null) {
      widget.onTaskAcceptedNavigate!(assigned);
      Navigator.of(context).pop<VolunteerTaskItem>(assigned);
      return;
    }

    if (widget.openDonorPickupOnAccept &&
        assigned.category == VolunteerTaskCategory.donationPickup &&
        widget.applicationRecord.canAccessVolunteerDashboard) {
      await Navigator.of(context).pushReplacement<void, VolunteerTaskItem>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-donor-pickup'),
          builder: (_) => VolunteerDonorPickupScreen(
            applicationRecord: widget.applicationRecord,
            task: assigned!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            simulatedLocationListenable:
                widget.simulatedPickupLocationListenable,
            onDetectPickupLocation: widget.onDetectPickupLocation,
            onNavigateToPickup: widget.onNavigateToPickup,
            onMarkArrived: widget.onMarkArrived,
            onCallDonor: widget.onCallDonor,
            onReportProblem: widget.onReportProblem,
            onIssueQrToken: widget.onIssueQrToken,
            onNextEnterDonorCode: widget.onNextEnterDonorCode,
            onVerifyPickupCode: widget.onVerifyPickupCode,
            onRequestDonorCodeRecovery: widget.onRequestDonorCodeRecovery,
            onStartDelivery: widget.onStartDelivery,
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
            onDeliveryCompleted: widget.onDeliveryCompleted,
            onBackToHome: widget.onBackToHome,
            hasInternetConnection: widget.hasInternetConnection,
            hasDurableOfflineSync: widget.hasDurableOfflineSync,
            volunteerPhotoBytes: widget.volunteerPhotoBytes,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
            nowProvider: widget.nowProvider,
          ),
        ),
        result: assigned,
      );
      return;
    }

    Navigator.of(context).pop<VolunteerTaskItem>(assigned);
  }

  Future<void> _handleReportProblem() async {
    if (_isReporting) return;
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
      _isReporting = true;
    });

    var ok = false;
    try {
      ok = await widget.onReportProblem!(_task, reason);
    } catch (_) {
      ok = false;
    }

    if (!mounted) return;
    setState(() {
      _isReporting = false;
    });

    _showSnackBar(
      ok
          ? l10n.reportProblemSuccessMessage
          : l10n.reportProblemUnavailableError,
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
    final deadlineText =
        (_task.completionDeadlineLabel?.trim().isNotEmpty ?? false)
        ? _task.completionDeadlineLabel!.trim()
        : (_task.completionWindow != null
              ? l10n.completeWithinDurationText(_task.completionWindow!)
              : null);

    return PopScope(
      canPop: !_isAccepting,
      child: Scaffold(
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
                onLeadingPressed: _handleBackOrNotNow,
                leadingIcon: Icons.arrow_back_rounded,
                leadingTooltip: l10n.backTooltip,
                leadingButtonKey: const Key(
                  'volunteer_task_details_back_button',
                ),
                showLeadingButton: true,
                showLanguageSelector: false,
                trailingAction: _buildNotificationBell(l10n),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: Container(
                    color: VolunteerRegPalette.sheetBg,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.taskDetailsTitle,
                                  key: const Key(
                                    'volunteer_task_details_title',
                                  ),
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 23.5,
                                      fontWeight: FontWeight.w800,
                                      color: VolunteerRegPalette.navy,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              _buildStatusBadge(l10n),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildTaskInformationCard(l10n),
                          const SizedBox(height: 14),
                          _buildRequirementsCard(l10n),
                          const SizedBox(height: 14),
                          _buildPrivacyOrUnlockedSection(l10n),
                          const SizedBox(height: 14),
                          Center(
                            child: InkWell(
                              key: const Key(
                                'volunteer_task_report_problem_link',
                              ),
                              borderRadius: BorderRadius.circular(8),
                              onTap: _isReporting ? null : _handleReportProblem,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  l10n.reportProblemWithTaskLink,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: VolunteerRegPalette.mutedSlate,
                                      decoration: TextDecoration.underline,
                                      decorationColor:
                                          VolunteerRegPalette.mutedSlate,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (deadlineText != null) ...[
                            Text(
                              deadlineText,
                              key: const Key('volunteer_task_deadline_text'),
                              textAlign: TextAlign.center,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  color: VolunteerRegPalette.mutedSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (!widget.isVolunteerAvailable &&
                              _task.isOpenForAcceptance) ...[
                            Text(
                              l10n.taskOnlineRequiredToAcceptError,
                              textAlign: TextAlign.center,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  color:
                                      VolunteerRegPalette.stillNeededWarningInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          ElevatedButton.icon(
                            key: const Key('volunteer_task_accept_button'),
                            onPressed: _canAcceptTask
                                ? _handleAcceptTask
                                : null,
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: VolunteerRegPalette.accentTeal,
                              disabledBackgroundColor:
                                  VolunteerRegPalette.disabledButtonBg,
                              foregroundColor: Colors.white,
                              disabledForegroundColor:
                                  VolunteerRegPalette.disabledButtonFg,
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(26),
                              ),
                            ),
                            icon: _isAccepting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 20),
                            label: Text(
                              l10n.acceptTaskFullButton,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton(
                              key: const Key('volunteer_task_not_now_button'),
                              onPressed: _isAccepting
                                  ? null
                                  : _handleBackOrNotNow,
                              style: TextButton.styleFrom(
                                foregroundColor: VolunteerRegPalette.navy,
                              ),
                              child: Text(
                                l10n.notNowButton,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
              _handleBackOrNotNow();
            }
          },
          onSosTriggered: () {
            if (widget.onSosTriggered != null) {
              widget.onSosTriggered!();
            }
          },
          onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
        ),
      ),
    );
  }

  Widget _buildNotificationBell(VolunteerRegistrationL10n l10n) {
    final unread = widget.unreadNotificationCount;
    return Semantics(
      button: true,
      label: l10n.notificationsHeading,
      child: InkWell(
        key: const Key('volunteer_task_details_notification_button'),
        borderRadius: BorderRadius.circular(20),
        onTap: _handleNotificationsTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: VolunteerRegPalette.navy,
              ),
              if (unread > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: BoxDecoration(
                      color: VolunteerRegPalette.requiredRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(VolunteerRegistrationL10n l10n) {
    final effectiveStatus = _task.isAssigned
        ? VolunteerTaskStatus.assigned
        : _task.status;
    final isOpen = effectiveStatus == VolunteerTaskStatus.open;

    return Container(
      key: const Key('volunteer_task_status_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOpen ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOpen
                  ? const Color(0xFF16A34A)
                  : VolunteerRegPalette.stepMuted,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            l10n.taskStatusLabel(effectiveStatus),
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isOpen
                    ? const Color(0xFF15803D)
                    : VolunteerRegPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskInformationCard(VolunteerRegistrationL10n l10n) {
    final categoryIcon = switch (_task.category) {
      VolunteerTaskCategory.donationPickup => Icons.shopping_basket_outlined,
      VolunteerTaskCategory.reliefDelivery => Icons.local_shipping_outlined,
      VolunteerTaskCategory.shelterSupport => Icons.night_shelter_outlined,
      VolunteerTaskCategory.fieldAssistance => Icons.support_outlined,
    };
    final relativeTime =
        _task.timeAgoLabel ??
        (_task.createdAt != null
            ? l10n.formatRelativeTimeAgo(_task.createdAt!, _now())
            : null);

    return Container(
      key: const Key('volunteer_task_info_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: VolunteerRegPalette.sectionIconBadgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  categoryIcon,
                  size: 24,
                  color: VolunteerRegPalette.accentTeal,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _task.title,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    if (_task.quantityAndWeightLabel != null &&
                        _task.quantityAndWeightLabel!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        _task.quantityAndWeightLabel!.trim(),
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13.5,
                            color: VolunteerRegPalette.mutedSlate,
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_task.priority == VolunteerTaskPriority.urgent)
                Container(
                  key: const Key('volunteer_task_urgent_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 14,
                        color: Color(0xFFB91C1C),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        l10n.urgentPriorityLabel,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                key: const Key('volunteer_task_delivery_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: VolunteerRegPalette.headerTeal,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  l10n.deliveryMethodLabel(_task.deliveryMethod),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.accentTeal,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.deliveryMethodDescription(_task.deliveryMethod),
            key: const Key('volunteer_task_delivery_description'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.4,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    if (relativeTime != null)
                      l10n.postedTimeLabel(relativeTime),
                    if (_task.generalArea.trim().isNotEmpty)
                      l10n.areaOrLocationDisplayName(_task.generalArea.trim()),
                  ].join(' · '),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12.5,
                      color: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
              if (_task.referenceCode != null &&
                  _task.referenceCode!.trim().isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(
                  _task.referenceCode!.trim(),
                  key: const Key('volunteer_task_reference_code'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementsCard(VolunteerRegistrationL10n l10n) {
    final skillsMatched = _task.matchesVolunteerSkills(
      widget.applicationRecord,
    );
    final skillsDisplaySource = _task.requiredSkills.isNotEmpty
        ? _task.requiredSkills
        : widget.applicationRecord.selectedSkills;
    final skillsText = skillsDisplaySource.isEmpty
        ? l10n.volunteerNavProfile
        : skillsDisplaySource.map(l10n.skillDisplayLabel).join(', ');
    final vehicleNeeded = _task.requiresVehicle;
    final meetsVehicle = _task.meetsVehicleRequirement(
      widget.applicationRecord,
    );

    return Container(
      key: const Key('volunteer_task_requirements_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: skillsMatched
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFFEF3C7),
                ),
                child: Icon(
                  skillsMatched
                      ? Icons.check_rounded
                      : Icons.warning_amber_rounded,
                  size: 17,
                  color: skillsMatched ? Colors.white : const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  skillsMatched
                      ? l10n.matchesYourSkillsText(skillsText)
                      : l10n.missingRequiredSkillsText(skillsText),
                  key: const Key('volunteer_task_skill_match_text'),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (vehicleNeeded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: meetsVehicle
                        ? VolunteerRegPalette.headerTeal
                        : const Color(0xFFFEE2E2),
                  ),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    size: 16,
                    color: meetsVehicle
                        ? VolunteerRegPalette.accentTeal
                        : VolunteerRegPalette.requiredRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.vehicleNeededText(
                      l10n.vehicleDisplayLabel(
                        _task.requiredVehicleLabel!.trim(),
                      ),
                    ),
                    key: const Key('volunteer_task_vehicle_needed_text'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrivacyOrUnlockedSection(VolunteerRegistrationL10n l10n) {
    final canRevealProtected =
        _task.isAssigned &&
        widget.applicationRecord.canAccessVolunteerDashboard;

    if (!canRevealProtected) {
      return Padding(
        key: const Key('volunteer_task_privacy_locked_notice'),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 17,
              color: VolunteerRegPalette.accentTeal,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.exactAddressLockedMessage,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('volunteer_task_unlocked_details_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VolunteerRegPalette.uploadedCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VolunteerRegPalette.uploadedCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_task.protectedPickupAddress != null &&
              _task.protectedPickupAddress!.trim().isNotEmpty)
            Text(
              _task.protectedPickupAddress!.trim(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.navy,
              ),
            ),
          if (_task.protectedDropoffAddress != null &&
              _task.protectedDropoffAddress!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _task.protectedDropoffAddress!.trim(),
              style: const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.fieldLabel,
              ),
            ),
          ],
          if (_task.protectedContactPhone != null &&
              _task.protectedContactPhone!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _task.protectedContactPhone!.trim(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.accentTeal,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shared dialog prompting the volunteer to describe a task issue before
/// reporting via coordinator API.
Future<String?> showVolunteerTaskProblemDialog({
  required BuildContext context,
  required VolunteerRegistrationL10n l10n,
  String? initialReason,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TaskProblemReportDialog(
      l10n: l10n,
      initialReason: initialReason,
    ),
  );
}

class _TaskProblemReportDialog extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final String? initialReason;

  const _TaskProblemReportDialog({
    required this.l10n,
    this.initialReason,
  });

  @override
  State<_TaskProblemReportDialog> createState() =>
      _TaskProblemReportDialogState();
}

class _TaskProblemReportDialogState extends State<_TaskProblemReportDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialReason ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        l10n.reportProblemDialogTitle,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: VolunteerRegPalette.navy,
          ),
        ),
      ),
      content: TextField(
        key: const Key('volunteer_task_problem_reason_field'),
        controller: _controller,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: l10n.reportProblemHint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('volunteer_task_problem_cancel_button'),
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.availabilityCancelAction),
        ),
        ElevatedButton(
          key: const Key('volunteer_task_problem_submit_button'),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) return;
            Navigator.of(context).pop(text);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: VolunteerRegPalette.accentTeal,
            foregroundColor: Colors.white,
          ),
          child: Text(l10n.submitReportButton),
        ),
      ],
    );
  }
}
