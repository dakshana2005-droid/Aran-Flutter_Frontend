import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import 'volunteer_registration_chrome.dart';

enum VolunteerSwitchModeSheetOutcome {
  switchedToUser,
  stayAsVolunteer,
  goToMyTasks,
  closed,
}

/// Screens 44 & 45: Bottom-sheet dialogs for Volunteer -> User mode switching.
///
/// Screen 44 confirms switching when no unresolved active tasks exist.
/// Screen 45 blocks switching when unresolved active tasks exist (or when the
/// authoritative task state check fails/is unavailable).
Future<VolunteerSwitchModeSheetOutcome?> showVolunteerSwitchModeBottomSheet({
  required BuildContext context,
  required VolunteerRegistrationL10n l10n,
  required VolunteerModeSwitchCheckResult checkResult,
  Future<bool> Function()? onConfirmSwitchToUser,
}) {
  return showModalBottomSheet<VolunteerSwitchModeSheetOutcome>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      var isSwitching = false;
      String? switchError;

      return StatefulBuilder(
        builder: (context, setSheetState) {
          final isBlocked =
              !checkResult.canSwitch || checkResult.blockingTaskRefs.isNotEmpty;

          return Container(
            key: Key(
              isBlocked
                  ? 'volunteer_switch_mode_blocked_sheet'
                  : 'volunteer_switch_mode_confirm_sheet',
            ),
            padding: EdgeInsets.fromLTRB(
              22,
              22,
              22,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isBlocked) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFD97706),
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.cantSwitchRightNowTitle,
                    key: const Key('volunteer_switch_mode_blocked_title'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    checkResult.blockingTaskRefs.isNotEmpty
                        ? l10n.cantSwitchActiveTasksBody(
                            checkResult.blockingTaskRefs.length,
                            checkResult.blockingTaskRefs.join(', '),
                          )
                        : (checkResult.errorMessage ??
                            l10n.modeSwitchServiceUnavailableError),
                    key: const Key('volunteer_switch_mode_blocked_body'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13.5,
                        color: VolunteerRegPalette.mutedSlate,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    key: const Key('volunteer_switch_mode_go_my_tasks_button'),
                    onPressed: () => Navigator.of(sheetContext).pop(
                      VolunteerSwitchModeSheetOutcome.goToMyTasks,
                    ),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: VolunteerRegPalette.accentTeal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      l10n.goToMyTasksButton,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('volunteer_switch_mode_close_button'),
                    onPressed: () => Navigator.of(sheetContext).pop(
                      VolunteerSwitchModeSheetOutcome.closed,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VolunteerRegPalette.accentTeal,
                      side: const BorderSide(
                        color: VolunteerRegPalette.cardBorder,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      l10n.closeTooltip,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    l10n.switchModeConfirmTitle,
                    key: const Key('volunteer_switch_mode_confirm_title'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.switchModeConfirmBody,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13.5,
                        color: VolunteerRegPalette.mutedSlate,
                        height: 1.45,
                      ),
                    ),
                  ),
                  if (switchError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      switchError!,
                      key: const Key('volunteer_switch_mode_error_text'),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.requiredRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    key: const Key('volunteer_switch_mode_confirm_button'),
                    onPressed: isSwitching
                        ? null
                        : () async {
                            if (onConfirmSwitchToUser == null) {
                              setSheetState(() {
                                switchError =
                                    l10n.modeSwitchServiceUnavailableError;
                              });
                              return;
                            }
                            setSheetState(() {
                              isSwitching = true;
                              switchError = null;
                            });
                            var ok = false;
                            try {
                              ok = await onConfirmSwitchToUser();
                            } catch (_) {
                              ok = false;
                            }
                            if (!sheetContext.mounted) return;
                            if (ok) {
                              Navigator.of(sheetContext).pop(
                                VolunteerSwitchModeSheetOutcome.switchedToUser,
                              );
                            } else {
                              setSheetState(() {
                                isSwitching = false;
                                switchError =
                                    l10n.modeSwitchServiceUnavailableError;
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: VolunteerRegPalette.accentTeal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: isSwitching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.switchToUserButton,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('volunteer_switch_mode_stay_button'),
                    onPressed: isSwitching
                        ? null
                        : () => Navigator.of(sheetContext).pop(
                              VolunteerSwitchModeSheetOutcome.stayAsVolunteer,
                            ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VolunteerRegPalette.accentTeal,
                      side: const BorderSide(
                        color: VolunteerRegPalette.cardBorder,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      l10n.stayAsVolunteerButton,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
