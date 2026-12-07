import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show
        VolunteerDeliveryConnectivityPill,
        VolunteerDeliveryProgressBar;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;

/// Screen 35: Hub Handover Completed.
///
/// Opened strictly after authorized hub handover verification and mandatory
/// photo evidence acceptance. Preserves the completed task record and removes
/// the task from active tasks on "Back to My Tasks".
class VolunteerHubHandoverCompletedScreen extends StatelessWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerHubHandoverConfirmation confirmation;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final ValueChanged<VolunteerTaskItem>? onBackToMyTasks;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;

  const VolunteerHubHandoverCompletedScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    required this.confirmation,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.onBackToMyTasks,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  bool get _isAuthorized =>
      applicationRecord.canAccessVolunteerDashboard &&
      task.isAssigned &&
      (applicationRecord.volunteerId?.trim().isNotEmpty ?? false);

  String _cleanTaskCode() {
    final raw = (task.referenceCode ?? '').trim();
    if (raw.isEmpty) return task.id;
    return raw.replaceFirst(RegExp(r'^Task\s+', caseSensitive: false), '').trim();
  }

  String _taskHeaderSubtitle(VolunteerRegistrationL10n l10n) {
    final ref = (task.referenceCode ?? '').trim();
    final code = ref.isNotEmpty ? ref : task.id;
    return '$code · ${l10n.hubTransferTaskLabel}';
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[(dt.month - 1).clamp(0, 11)];
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} $month ${dt.year}, $hour12:$minute $period';
  }

  void _handleBackToMyTasks(BuildContext context) {
    if (onBackToMyTasks != null) {
      onBackToMyTasks!(task);
      return;
    }
    Navigator.of(context).popUntil(
      (route) =>
          route.isFirst ||
          route.settings.name == '/volunteer-home-dashboard',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = VolunteerRegistrationL10n(initialLanguage);

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => _handleBackToMyTasks(context),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey:
                  const Key('volunteer_hub_completed_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_hub_completed_notification_button'),
                unreadCount: unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: onNotificationsPressed ?? () {},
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
                      ? _buildUnauthorizedView(context, l10n)
                      : _buildAuthorizedContent(context, l10n),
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
          if (onTabSelected != null) {
            onTabSelected!(tab);
            return;
          }
          if (tab == VolunteerNavTab.home || tab == VolunteerNavTab.myTasks) {
            _handleBackToMyTasks(context);
          }
        },
        onSosTriggered: onSosTriggered ?? () {},
        onSosShortTap: () {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.sosHoldHintMessage)));
        },
      ),
    );
  }

  Widget _buildUnauthorizedView(
    BuildContext context,
    VolunteerRegistrationL10n l10n,
  ) {
    return Center(
      key: const Key('volunteer_hub_completed_unauthorized_view'),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorizedContent(
    BuildContext context,
    VolunteerRegistrationL10n l10n,
  ) {
    final isServerVerified = !confirmation.isSimulated && confirmation.isSynced;
    final bodyMessage = isServerVerified
        ? l10n.handoverServerVerifiedBody
        : (confirmation.isSimulated
            ? l10n.handoverSimulatedVerifiedBody
            : l10n.thankYouVolunteerNotSynced(applicationRecord.applicantName));

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  l10n.handoverCompletedTitle,
                  key: const Key('volunteer_hub_completed_title'),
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
                isOnline: hasInternetConnection,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _taskHeaderSubtitle(l10n),
            key: const Key('volunteer_hub_completed_task_subtitle'),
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
            key: const Key('volunteer_hub_completed_success_card'),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7EE),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFC8EBD3)),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF15803D),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF15803D).withValues(alpha: 0.22),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.handoverCompletedHeading,
                  key: const Key('volunteer_hub_completed_heading'),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF14532D),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bodyMessage,
                  key: const Key('volunteer_hub_completed_message'),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF166534),
                      height: 1.4,
                    ),
                  ),
                ),
                if (confirmation.isSimulated) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('volunteer_hub_completed_simulated_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4EC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFFD8A8)),
                    ),
                    child: Text(
                      l10n.simulatedDeliveryCompleteBadge,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC05621),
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
            key: const Key('volunteer_hub_completed_summary_card'),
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
                  valueKey: const Key('volunteer_hub_completed_task_code'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(
                    height: 1,
                    color: VolunteerRegPalette.cardBorder,
                  ),
                ),
                _buildSummaryRow(
                  l10n,
                  label: l10n.hubFieldLabel,
                  value: confirmation.hubName,
                  valueKey: const Key('volunteer_hub_completed_hub_name'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(
                    height: 1,
                    color: VolunteerRegPalette.cardBorder,
                  ),
                ),
                _buildSummaryRow(
                  l10n,
                  label: l10n.coordinatorFieldLabel,
                  value: confirmation.coordinatorName,
                  valueKey:
                      const Key('volunteer_hub_completed_coordinator_name'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(
                    height: 1,
                    color: VolunteerRegPalette.cardBorder,
                  ),
                ),
                _buildSummaryRow(
                  l10n,
                  label: l10n.itemsFieldLabel,
                  value: confirmation.formattedDeliveredSummary,
                  valueKey: const Key('volunteer_hub_completed_items'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(
                    height: 1,
                    color: VolunteerRegPalette.cardBorder,
                  ),
                ),
                _buildSummaryRow(
                  l10n,
                  label: l10n.completedFieldLabel,
                  value: _formatDateTime(confirmation.confirmedAt),
                  valueKey: const Key('volunteer_hub_completed_time'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            key: const Key('volunteer_hub_completed_back_to_tasks_button'),
            onPressed: () => _handleBackToMyTasks(context),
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
              l10n.backToMyTasksButton,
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
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            key: valueKey,
            textAlign: TextAlign.end,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
