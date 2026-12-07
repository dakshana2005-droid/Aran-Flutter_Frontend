import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_donor_pickup_screen.dart' show VolunteerHeaderNotificationBell;

/// Shared connectivity pill displayed in Screen 24 headers.
class VolunteerDeliveryConnectivityPill extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final bool isOnline;

  const VolunteerDeliveryConnectivityPill({
    super.key,
    required this.l10n,
    required this.isOnline,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isOnline ? const Color(0xFFE3F5E9) : const Color(0xFFFFF4E5);
    final borderColor =
        isOnline ? const Color(0xFFBEE7CD) : const Color(0xFFFCD6A1);
    final fgColor =
        isOnline ? const Color(0xFF157347) : const Color(0xFF9A3412);

    return Container(
      key: const Key('volunteer_delivery_connectivity_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            size: 14,
            color: fgColor,
          ),
          const SizedBox(width: 5),
          Text(
            isOnline ? l10n.onlinePillLabel : l10n.offlinePillLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared 4-step delivery workflow progress bar:
/// Collected -> On the way -> Arrived -> Delivered.
class VolunteerDeliveryProgressBar extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final VolunteerDeliveryStage activeStage;
  final bool allCompleted;

  const VolunteerDeliveryProgressBar({
    super.key,
    required this.l10n,
    required this.activeStage,
    this.allCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    const stages = VolunteerDeliveryStage.values;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _DeliveryProgressSegment(
              label: l10n.deliveryStageLabel(stages[i]),
              l10n: l10n,
              isActive: !allCompleted && stages[i] == activeStage,
              isCompleted: allCompleted || stages[i].index < activeStage.index,
            ),
          ),
        ],
      ],
    );
  }
}

class _DeliveryProgressSegment extends StatelessWidget {
  final String label;
  final VolunteerRegistrationL10n l10n;
  final bool isActive;
  final bool isCompleted;

  const _DeliveryProgressSegment({
    required this.label,
    required this.l10n,
    required this.isActive,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final highlightedBar = isActive || isCompleted;
    final textColor = isActive
        ? VolunteerRegPalette.accentTeal
        : (isCompleted
            ? VolunteerRegPalette.navy
            : VolunteerRegPalette.stepMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: highlightedBar
                ? VolunteerRegPalette.accentTeal
                : const Color(0xFFDDE5EC),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12,
                fontWeight: highlightedBar ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Formats [DateTime] using 12-hour clock (`9:58 AM`, `10:21 AM`).
String formatDeliveryClockTime(DateTime timestamp) {
  final hour24 = timestamp.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = timestamp.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}

/// Formats task subtitle (`Task DN-4082 · Local delivery`).
String formatDeliveryTaskSubtitle(
  VolunteerTaskItem task,
  VolunteerRegistrationL10n l10n,
) {
  final ref = (task.referenceCode ?? '').trim();
  final taskLabel = ref.isNotEmpty ? ref : task.id;
  return '$taskLabel · ${l10n.deliveryMethodLabel(task.deliveryMethod)}';
}

/// Screen 24D: Delivered (Delivery Complete + Summary + Back to Home).
class VolunteerDeliveryCompletedScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerDeliveryConfirmation confirmation;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;

  const VolunteerDeliveryCompletedScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    required this.confirmation,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.onBackToHome,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  @override
  State<VolunteerDeliveryCompletedScreen> createState() =>
      _VolunteerDeliveryCompletedScreenState();
}

class _VolunteerDeliveryCompletedScreenState
    extends State<VolunteerDeliveryCompletedScreen> {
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

  String _cleanTaskCode() {
    final raw = (widget.task.referenceCode ?? '').trim();
    if (raw.isEmpty) return widget.task.id;
    return raw.replaceFirst(RegExp(r'^Task\s+', caseSensitive: false), '').trim();
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(widget.task);
    }
  }

  void _handleBackToHome() {
    if (widget.onBackToHome != null) {
      widget.onBackToHome!(widget.task);
      return;
    }
    Navigator.of(context).popUntil(
      (route) =>
          route.isFirst ||
          route.settings.name == '/volunteer-home-dashboard',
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
                  const Key('volunteer_delivered_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_delivered_notification_button'),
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
            _handleBackToHome();
          }
        },
        onSosTriggered: widget.onSosTriggered ?? () {},
        onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
      ),
    );
  }

  Widget _buildUnauthorizedView(VolunteerRegistrationL10n l10n) {
    return Center(
      key: const Key('volunteer_delivered_unauthorized_view'),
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
                l10n.deliveryUnauthorizedTitle,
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
                l10n.deliveryUnauthorizedBody,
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
    final formattedTime = formatDeliveryClockTime(widget.confirmation.confirmedAt);
    final summaryText = l10n.deliveryCompleteSummary(
      quantitySummary: widget.confirmation.formattedDeliveredSummary,
      destinationName: widget.confirmation.destinationName,
      formattedTime: formattedTime,
    );
    final volunteerName = widget.applicationRecord.applicantName.trim();
    final isSynced = widget.confirmation.isSynced;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  l10n.deliveredTitle,
                  key: const Key('volunteer_delivered_title'),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              VolunteerDeliveryConnectivityPill(
                l10n: l10n,
                isOnline: widget.hasInternetConnection,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatDeliveryTaskSubtitle(widget.task, l10n),
            key: const Key('volunteer_delivered_task_subtitle'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 14),
          VolunteerDeliveryProgressBar(
            l10n: l10n,
            activeStage: VolunteerDeliveryStage.delivered,
            allCompleted: true,
          ),
          const SizedBox(height: 16),
          Container(
            key: const Key('volunteer_delivered_success_card'),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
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
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFCDEFD9),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E8E4E),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.deliveryCompleteHeading,
                  key: const Key('volunteer_delivered_complete_heading'),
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
                const SizedBox(height: 6),
                Text(
                  summaryText,
                  key: const Key('volunteer_delivered_summary_text'),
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
                    key: const Key('volunteer_delivered_discrepancy_badge'),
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
                      l10n.originalCollectedQuantityLabel(
                        widget.confirmation.formattedCollectedSummary,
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
                    key: const Key('volunteer_delivered_simulated_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: VolunteerRegPalette.navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.simulatedDeliveryCompleteBadge,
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
          const SizedBox(height: 14),
          Container(
            key: const Key('volunteer_delivered_summary_card'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                _buildSummaryRow(
                  l10n,
                  label: l10n.taskFieldLabel,
                  value: _cleanTaskCode(),
                  valueKey: const Key('volunteer_delivered_task_code'),
                ),
                const Divider(height: 20, color: Color(0xFFEAF0F5)),
                _buildSummaryRow(
                  l10n,
                  label: l10n.receivedByFieldLabel,
                  value: widget.confirmation.recipientName,
                  valueKey: const Key('volunteer_delivered_recipient_name'),
                ),
                const Divider(height: 20, color: Color(0xFFEAF0F5)),
                _buildSummaryRow(
                  l10n,
                  label: l10n.syncFieldLabel,
                  value: isSynced
                      ? l10n.syncedStatusLabel
                      : l10n.notSyncedStatusLabel,
                  valueKey: const Key('volunteer_delivered_sync_status'),
                  valueColor: isSynced
                      ? const Color(0xFF157347)
                      : VolunteerRegPalette.stillNeededWarningInk,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isSynced
                ? l10n.thankYouVolunteerSynced(volunteerName)
                : l10n.thankYouVolunteerNotSynced(volunteerName),
            key: const Key('volunteer_delivered_thank_you_text'),
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            key: const Key('volunteer_delivered_back_to_home_button'),
            onPressed: _handleBackToHome,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: Text(
              l10n.backToHomeButton,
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
    );
  }

  Widget _buildSummaryRow(
    VolunteerRegistrationL10n l10n, {
    required String label,
    required String value,
    required Key valueKey,
    Color valueColor = VolunteerRegPalette.navy,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 13.5,
              color: VolunteerRegPalette.mutedSlate,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            key: valueKey,
            textAlign: TextAlign.right,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
