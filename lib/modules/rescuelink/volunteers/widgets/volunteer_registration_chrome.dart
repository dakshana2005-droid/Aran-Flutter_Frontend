import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart' show RescueLinkAssets;
import '../l10n/volunteer_registration_l10n.dart';

/// Shared visual tokens matching the approved Volunteer_01..04 Figma screens.
class VolunteerRegPalette {
  VolunteerRegPalette._();

  static const Color headerTeal = Color(0xFFD5F2EE);
  static const Color navy = Color(0xFF0A2248);
  static const Color brandTeal = Color(0xFF00ACA5);
  static const Color accentTeal = Color(0xFF007671);
  static const Color completedStepBg = Color(0xFFD5F2EA);
  static const Color sheetBg = Color(0xFFF5F8FB);
  static const Color cardBorder = Color(0xFFE6ECF2);
  static const Color stepInactiveBorder = Color(0xFFD6DFE8);
  static const Color stepLine = Color(0xFFDFE6EE);
  static const Color mutedSlate = Color(0xFF5D6C7D);
  static const Color stepMuted = Color(0xFF7D8B9D);
  static const Color fieldLabel = Color(0xFF1E324B);
  static const Color disabledFill = Color(0xFFF1F4F7);
  static const Color placeholder = Color(0xFF94A1B0);
  static const Color requiredRed = Color(0xFFDC2626);
  static const Color disabledButtonBg = Color(0xFFE5EAEE);
  static const Color disabledButtonFg = Color(0xFF697888);
  static const Color verifiedPillBg = Color(0xFFBDF2E4);
  static const Color verifiedPillInk = Color(0xFF0A4D48);
  static const Color securityBannerBg = Color(0xFFEAF2FC);
  static const Color securityBannerInk = Color(0xFF1E4878);
  static const Color sectionIconBadgeBg = Color(0xFFD9F3F0);
  static const Color uploadedCardBg = Color(0xFFECF9F2);
  static const Color uploadedCardBorder = Color(0xFF22A06B);
  static const Color pendingUploadCardBg = Color(0xFFF9FBFD);
  static const Color pendingUploadDashedBorder = Color(0xFF97B8BE);
  static const Color stillNeededWarningInk = Color(0xFF92400E);
}

/// Shared bottom sheet for switching English / Tamil / Sinhala across VOL-01..06.
void showVolunteerLanguageMenu({
  required BuildContext context,
  required VolunteerRegistrationL10n l10n,
  required VolunteerLanguage activeLanguage,
  required ValueChanged<VolunteerLanguage> onLanguageChanged,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.selectLanguageTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...VolunteerLanguage.values.map((langOption) {
                final isSelected = activeLanguage == langOption;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    langOption.selectorDisplayLabel,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? VolunteerRegPalette.accentTeal
                          : VolunteerRegPalette.navy,
                      fontFamilyFallback: langOption == VolunteerLanguage.ta
                          ? const ['NearFixNotoTamil']
                          : null,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: VolunteerRegPalette.accentTeal,
                        )
                      : null,
                  onTap: () {
                    onLanguageChanged(langOption);
                    Navigator.of(sheetContext).pop();
                  },
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

/// Reusable RescueLink LK volunteer header bar with leading action (back arrow
/// or close X), centered RescueLink LK branding, and right language selector.
class VolunteerTopHeaderBar extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final VolunteerLanguage activeLanguage;
  final ValueChanged<VolunteerLanguage> onLanguageChanged;
  final VoidCallback onLeadingPressed;
  final IconData leadingIcon;
  final String leadingTooltip;
  final Key? leadingButtonKey;
  final EdgeInsetsGeometry padding;
  final bool showLanguageSelector;
  final bool showLeadingButton;
  final bool alignLeadingInTitleRow;
  final Widget? trailingAction;

  const VolunteerTopHeaderBar({
    super.key,
    required this.l10n,
    required this.activeLanguage,
    required this.onLanguageChanged,
    required this.onLeadingPressed,
    this.leadingIcon = Icons.arrow_back_rounded,
    required this.leadingTooltip,
    this.leadingButtonKey,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 16, 14),
    this.showLanguageSelector = false,
    this.showLeadingButton = true,
    this.alignLeadingInTitleRow = false,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VolunteerRegPalette.headerTeal,
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showLeadingButton && !alignLeadingInTitleRow) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: leadingTooltip,
                child: Tooltip(
                  message: leadingTooltip,
                  child: InkWell(
                    key: leadingButtonKey ??
                        const Key('volunteer_reg_back_button'),
                    borderRadius: BorderRadius.circular(20),
                    onTap: onLeadingPressed,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        leadingIcon,
                        size: 22,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ] else
            const SizedBox(height: 6),
          Stack(
            alignment: Alignment.center,
            children: [
              if (showLeadingButton && alignLeadingInTitleRow)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    button: true,
                    label: leadingTooltip,
                    child: Tooltip(
                      message: leadingTooltip,
                      child: InkWell(
                        key: leadingButtonKey ??
                            const Key('volunteer_reg_back_button'),
                        borderRadius: BorderRadius.circular(20),
                        onTap: onLeadingPressed,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            leadingIcon,
                            size: 22,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    RescueLinkAssets.logo,
                    width: 30,
                    height: 30,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.health_and_safety_rounded,
                        size: 28,
                        color: VolunteerRegPalette.brandTeal,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'RescueLink '),
                        TextSpan(
                          text: 'LK',
                          style: TextStyle(
                            color: VolunteerRegPalette.brandTeal,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 19.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ],
              ),
              if (trailingAction != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: trailingAction!,
                )
              else if (showLanguageSelector)
                Align(
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    button: true,
                    label: l10n.selectLanguageTitle,
                    child: InkWell(
                      key: const Key('volunteer_reg_language_button'),
                      onTap: () => showVolunteerLanguageMenu(
                        context: context,
                        l10n: l10n,
                        activeLanguage: activeLanguage,
                        onLanguageChanged: onLanguageChanged,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.language_rounded,
                              size: 17,
                              color: VolunteerRegPalette.navy,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              activeLanguage.code,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: VolunteerRegPalette.navy,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: VolunteerRegPalette.navy,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared shell providing the mint-teal header, rounded white content surface,
/// title section, 3-step indicator, and scrollable body across VOL-01..VOL-04.
class VolunteerRegistrationShell extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final VolunteerLanguage activeLanguage;
  final ValueChanged<VolunteerLanguage> onLanguageChanged;
  final VoidCallback onBackPressed;
  final String title;
  final String subtitle;
  final int currentStep;
  final List<Widget> children;
  final bool showLanguageSelector;

  const VolunteerRegistrationShell({
    super.key,
    required this.l10n,
    required this.activeLanguage,
    required this.onLanguageChanged,
    required this.onBackPressed,
    required this.title,
    required this.subtitle,
    required this.currentStep,
    required this.children,
    this.showLanguageSelector = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: activeLanguage,
              onLanguageChanged: onLanguageChanged,
              onLeadingPressed: onBackPressed,
              leadingTooltip: l10n.backTooltip,
              showLanguageSelector: showLanguageSelector,
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white,
                        Colors.white,
                        VolunteerRegPalette.sheetBg,
                      ],
                      stops: [0.0, 0.22, 0.34],
                    ),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      18,
                      16,
                      18 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTitleAndStepper(),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleAndStepper() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.volunteerRegistrationEyebrow,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: VolunteerRegPalette.accentTeal,
            ),
            englishLetterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.navy,
              height: 1.15,
            ),
            englishLetterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: VolunteerRegPalette.mutedSlate,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepNode(
              stepNumber: '1',
              label: l10n.stepPersonal,
              isCompleted: currentStep > 1,
              isActive: currentStep == 1,
            ),
            Expanded(
              child: Container(
                height: currentStep > 1 ? 2.0 : 1.5,
                margin: const EdgeInsets.only(top: 17, left: 6, right: 6),
                color: currentStep > 1
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.stepLine,
              ),
            ),
            _buildStepNode(
              stepNumber: '2',
              label: l10n.stepSkills,
              isCompleted: currentStep > 2,
              isActive: currentStep == 2,
            ),
            Expanded(
              child: Container(
                height: currentStep > 2 ? 2.0 : 1.5,
                margin: const EdgeInsets.only(top: 17, left: 6, right: 6),
                color: currentStep > 2
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.stepLine,
              ),
            ),
            _buildStepNode(
              stepNumber: '3',
              label: l10n.stepVerify,
              isCompleted: false,
              isActive: currentStep == 3,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepNode({
    required String stepNumber,
    required String label,
    required bool isCompleted,
    required bool isActive,
  }) {
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: Center(
              child: isCompleted
                  ? Container(
                      key: Key('volunteer_step_completed_$stepNumber'),
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: VolunteerRegPalette.completedStepBg,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: VolunteerRegPalette.accentTeal,
                        ),
                      ),
                    )
                  : isActive
                      ? Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: VolunteerRegPalette.accentTeal
                                .withValues(alpha: 0.16),
                          ),
                          child: Center(
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: VolunteerRegPalette.accentTeal,
                              ),
                              child: Center(
                                child: Text(
                                  stepNumber,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: VolunteerRegPalette.stepInactiveBorder,
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              stepNumber,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: VolunteerRegPalette.stepMuted,
                              ),
                            ),
                          ),
                        ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? VolunteerRegPalette.navy
                    : VolunteerRegPalette.stepMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared white form section card matching Volunteer_01..04.
Widget buildVolunteerSectionCard({
  required VolunteerRegistrationL10n l10n,
  required String title,
  required List<Widget> children,
}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: VolunteerRegPalette.cardBorder, width: 1),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: VolunteerRegPalette.accentTeal,
            ),
            englishLetterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

/// Shared full-width pill Continue button matching Volunteer_01..04.
Widget buildVolunteerContinueButton({
  required VolunteerRegistrationL10n l10n,
  required bool enabled,
  required VoidCallback? onTap,
}) {
  return SizedBox(
    height: 50,
    width: double.infinity,
    child: Material(
      color: enabled
          ? VolunteerRegPalette.accentTeal
          : VolunteerRegPalette.disabledButtonBg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: const Key('volunteer_continue_button'),
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(999),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                l10n.continueButtonLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: l10n.applyStyle(
                  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: enabled
                        ? Colors.white
                        : VolunteerRegPalette.disabledButtonFg,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: enabled
                  ? Colors.white
                  : VolunteerRegPalette.disabledButtonFg,
            ),
          ],
        ),
      ),
    ),
  );
}
