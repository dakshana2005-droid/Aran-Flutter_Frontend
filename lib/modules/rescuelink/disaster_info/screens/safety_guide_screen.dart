import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../models/safety_guide_model.dart';
import '../models/safety_instruction_translations.dart';
import '../services/rescue_tts_service.dart';
import 'disaster_updates_screen.dart';

/// RescueLink LK Safety Guide Screen.
///
/// Provides temporal disaster readiness guidance (Before, During, After)
/// matching approved professional UI design specifications.
class SafetyGuideScreen extends StatefulWidget {
  const SafetyGuideScreen({super.key});

  @override
  State<SafetyGuideScreen> createState() => _SafetyGuideScreenState();
}

class _SafetyGuideScreenState extends State<SafetyGuideScreen> {
  DisasterType _selectedDisaster = DisasterType.flood;
  SafetyStage _selectedStage = SafetyStage.before;
  late final RescueTtsService _ttsService;

  @override
  void initState() {
    super.initState();
    _ttsService = RescueTtsService();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    super.dispose();
  }

  // ==========================================================================
  // INSTRUCTION DETAILS BOTTOM SHEET
  // ==========================================================================

  void _showInstructionDetails(SafetyInstruction instruction) {
    final currentLang =
        RescueProfileRepository.instance.currentProfile.preferredLanguage;
    final displayTitle = RescueSafetyTranslations.getTitle(
      instruction.id,
      currentLang,
      instruction.title,
    );
    final displayDetail = RescueSafetyTranslations.getDetail(
      instruction.id,
      currentLang,
      instruction.detail,
    );
    final l10n = RescueLinkLocalizations.fromLanguage(currentLang);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return ValueListenableBuilder<bool>(
          valueListenable: _ttsService.isSpeakingNotifier,
          builder: (sheetBuilderContext, isSpeaking, _) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5E9),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2F5F3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: _buildInstructionIcon(instruction, size: 26),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayTitle,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: RescueLinkColors.navy,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_selectedDisaster.displayName} Safety • ${instruction.stage.label}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: RescueLinkColors.darkTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Teal Speaker / Stop button
                      Material(
                        color: isSpeaking
                            ? RescueLinkColors.teal.withValues(alpha: 0.12)
                            : Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () async {
                            if (isSpeaking) {
                              await _ttsService.stop();
                            } else {
                              final textToRead = '$displayTitle. $displayDetail';
                              final success = await _ttsService.speak(
                                text: textToRead,
                                preferredLanguage: currentLang,
                                instructionId: instruction.id,
                              );
                              if (!success && sheetBuilderContext.mounted) {
                                ScaffoldMessenger.of(sheetBuilderContext).showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.voiceUnavailableMessage),
                                    backgroundColor: RescueLinkColors.navy,
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                              }
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Icon(
                              isSpeaking
                                  ? Icons.stop_rounded
                                  : Icons.volume_up_rounded,
                              color: RescueLinkColors.teal,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      displayDetail,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Color(0xFF2D3748),
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        _ttsService.stop();
                        Navigator.of(context).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: RescueLinkColors.darkTeal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: Text(
                        l10n.gotItButton,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _ttsService.stop();
    });
  }

  // ==========================================================================
  // BUILD METHOD
  // ==========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RescueLinkColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                _topHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _heroSection(),
                        const SizedBox(height: 12),
                        _disasterTypeSection(),
                        const SizedBox(height: 10),
                        if (_selectedDisaster.hasGuidance) ...[
                          _disasterBanner(),
                          const SizedBox(height: 10),
                          _tabsRow(),
                          const SizedBox(height: 10),
                          _instructionsCard(),
                        ] else ...[
                          _comingSoonCard(),
                        ],
                        const SizedBox(height: 12),
                        _quickResourcesHeader(),
                        const SizedBox(height: 8),
                        _emergencyContactsCard(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // TOP NAVIGATION HEADER
  // ==========================================================================

  Widget _topHeader() {
    return Container(
      color: RescueLinkColors.background,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: SizedBox(
        height: 42,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // White rounded back button with teal arrow
            Align(
              alignment: Alignment.centerLeft,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E9F0)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF071B4D)
                              .withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: RescueLinkColors.teal,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),

            // Centered RescueLink LK branding
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      RescueLinkAssets.logo,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.health_and_safety_rounded,
                          size: 32,
                          color: RescueLinkColors.teal,
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'RescueLink ',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.teal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // SAFETY GUIDE HERO SECTION
  // ==========================================================================

  Widget _heroSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final isCompact = availableWidth <= 370;

        final titleSize = isCompact ? 27.0 : 31.0;
        final subtitleSize = isCompact ? 12.0 : 13.0;
        final illustrationSize = isCompact ? 104.0 : 124.0;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Safety ',
                          style: TextStyle(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            color: RescueLinkColors.navy,
                            height: 1.12,
                          ),
                        ),
                        TextSpan(
                          text: 'Guide',
                          style: TextStyle(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            color: const Color(0xFF007D83),
                            height: 1.12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Learn what to do before, during and after a disaster.',
                    style: TextStyle(
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF4C5E70),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Prominent Medical safety illustration (Checklist, Shield, First-Aid Kit)
            SizedBox(
              width: illustrationSize,
              height: illustrationSize,
              child: Image.asset(
                RescueLinkAssets.safetyGuide,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFD2F1E9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.health_and_safety_rounded,
                        size: 48,
                        color: Color(0xFF007D83),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================================
  // CHOOSE A DISASTER TYPE
  // ==========================================================================

  Widget _disasterTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose a Disaster Type',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            if (availableWidth >= 340) {
              return Row(
                children: DisasterType.values.map((type) {
                  final isSelected = type == _selectedDisaster;
                  final isLast = type == DisasterType.values.last;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: isLast ? 0 : 7),
                      child: _disasterCard(type, isSelected),
                    ),
                  );
                }).toList(),
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: DisasterType.values.map((type) {
                  final isSelected = type == _selectedDisaster;
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: SizedBox(
                      width: 66,
                      child: _disasterCard(type, isSelected),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _disasterCard(DisasterType type, bool isSelected) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _selectedDisaster = type;
            _selectedStage = SafetyStage.before;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF007D83) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF007D83)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF007D83).withValues(alpha: 0.22)
                    : const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: isSelected ? 6 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                type.icon,
                color: isSelected
                    ? Colors.white
                    : (type == DisasterType.fire
                          ? const Color(0xFFF4511E)
                          : const Color(0xFF007D83)),
                size: 24,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  type.displayName,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : RescueLinkColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // DISASTER SAFETY GUIDE BANNER (ALL 5 DISASTERS)
  // ==========================================================================

  Widget _disasterBanner() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 340;
        final photoWidth = isCompact ? 86.0 : 100.0;
        final photoHeight = isCompact ? 65.0 : 75.0;

        final String title;
        final String subtitle;
        final String assetPath;
        final IconData fallbackIcon;

        switch (_selectedDisaster) {
          case DisasterType.flood:
            title = 'Flood Safety Guide';
            subtitle = 'Stay safe and reduce risks during a flood.';
            assetPath = 'assets/images/rescuelink/flood_safety_photo.png';
            fallbackIcon = Icons.flood_rounded;
            break;
          case DisasterType.cyclone:
            title = 'Cyclone Safety Guide';
            subtitle = 'Stay safe before, during and after a cyclone.';
            assetPath = 'assets/images/rescuelink/cyclone_safety_photo.png';
            fallbackIcon = Icons.cyclone_rounded;
            break;
          case DisasterType.earthquake:
            title = 'Earthquake Safety Guide';
            subtitle =
                'Stay prepared and protect yourself during an earthquake.';
            assetPath = 'assets/images/rescuelink/earthquake_safety_photo.png';
            fallbackIcon = Icons.show_chart_rounded;
            break;
          case DisasterType.fire:
            title = 'Fire Safety Guide';
            subtitle = 'Know how to prevent fires and escape safely.';
            assetPath = 'assets/images/rescuelink/fire_safety_photo.png';
            fallbackIcon = Icons.local_fire_department_rounded;
            break;
          case DisasterType.landslide:
            title = 'Landslide Safety Guide';
            subtitle = 'Recognize warning signs and move to safety.';
            assetPath = 'assets/images/rescuelink/landslide_safety_photo.png';
            fallbackIcon = Icons.landslide_rounded;
            break;
        }

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 10 : 12,
            vertical: isCompact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFE2F4F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFCCEBF0), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Realistic disaster photograph in rounded rectangle (100x75)
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: photoWidth,
                  height: photoHeight,
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFB2EBF2),
                        child: Center(
                          child: Icon(
                            fallbackIcon,
                            color: const Color(0xFF007D83),
                            size: 32,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // 2. Vertical teal divider bar
              Container(
                width: 1.5,
                height: isCompact ? 48 : 56,
                color: const Color(0xFF80CBC4).withValues(alpha: 0.7),
              ),
              const SizedBox(width: 10),
              // 3. Title & Subtitle on the RIGHT
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: isCompact ? 15.0 : 16.5,
                        fontWeight: FontWeight.w900,
                        color: RescueLinkColors.navy,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: isCompact ? 10.5 : 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4C5E70),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // BEFORE / DURING / AFTER TABS
  // ==========================================================================

  Widget _tabsRow() {
    return Row(
      children: [
        Expanded(
          child: _tabButton(
            SafetyStage.before,
            'Before',
            Icons.event_available_rounded,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _tabButton(
            SafetyStage.during,
            'During',
            Icons.directions_run_rounded,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _tabButton(
            SafetyStage.after,
            'After',
            Icons.verified_user_outlined,
          ),
        ),
      ],
    );
  }

  Widget _tabButton(SafetyStage stage, String label, IconData icon) {
    final isSelected = _selectedStage == stage;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () {
          setState(() {
            _selectedStage = stage;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF009F9F), Color(0xFF007D83)],
                  )
                : null,
            color: isSelected ? null : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected ? Colors.transparent : const Color(0xFFDCE4EC),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF007D83).withValues(alpha: 0.25)
                    : const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: isSelected ? 6 : 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isSelected ? Colors.white : const Color(0xFF007D83),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                    color: isSelected ? Colors.white : RescueLinkColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // INSTRUCTIONS CARD
  // ==========================================================================

  Widget _instructionsCard() {
    final instructions = SafetyInstruction.getInstructions(
      _selectedDisaster,
      _selectedStage,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071B4D).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < instructions.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 0.8,
                color: Color(0xFFF1F5F9),
                indent: 62,
                endIndent: 14,
              ),
            _instructionRow(instructions[i]),
          ],
        ],
      ),
    );
  }

  Widget _instructionRow(SafetyInstruction item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showInstructionDetails(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F5F3),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(child: _buildInstructionIcon(item, size: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: RescueLinkColors.navy,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: RescueLinkColors.teal,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // COMING SOON CARD FOR OTHER DISASTERS
  // ==========================================================================

  Widget _comingSoonCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071B4D).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFE2F5F3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _selectedDisaster.icon,
              color: const Color(0xFF007D83),
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${_selectedDisaster.displayName} Safety Guidance',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFEDD5)),
            ),
            child: const Text(
              'Guidance coming soon',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFC2410C),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Official verified guidance for ${_selectedDisaster.displayName.toLowerCase()} disasters in Sri Lanka is currently being reviewed with disaster authorities and will be available soon.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // QUICK RESOURCES
  // ==========================================================================

  Widget _quickResourcesHeader() {
    return const Text(
      'Quick Resources',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: RescueLinkColors.navy,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _emergencyContactsCard() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const DisasterUpdatesScreen(),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9.5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Solid dark teal container with white phone handset (matching G.png, H.png, I.png)
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF007D83),
                  borderRadius: BorderRadius.all(Radius.circular(11)),
                ),
                child: const Center(
                  child: Icon(
                    Icons.phone_in_talk_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Emergency Contacts',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: RescueLinkColors.teal,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CUSTOM INSTRUCTION ICONS (MATCHING G.png, H.png, I.png)
// ============================================================================

/// Resolves the specific icon for each instruction, using dedicated custom
/// vector painters for icons matching the final approved designs in G, H, I.
Widget _buildInstructionIcon(
  SafetyInstruction item, {
  Color color = const Color(0xFF007D83),
  double size = 24,
}) {
  switch (item.id) {
    case 'flood_before_4':
      return _RouteLocationIcon(color: color, size: size);
    case 'flood_during_1':
      return _WaterRisingIcon(color: color, size: size);
    case 'flood_during_3':
      return _NoFloodwaterIcon(color: color, size: size);
    case 'flood_after_3':
      return _WaterBottleIcon(color: color, size: size);
    default:
      return Icon(item.icon, color: color, size: size);
  }
}

/// Upward arrow rising from water wave ripples (H.png during #1).
class _WaterRisingIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _WaterRisingIcon({
    this.color = const Color(0xFF007D83),
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _WaterRisingPainter(color: color)),
    );
  }
}

class _WaterRisingPainter extends CustomPainter {
  final Color color;
  const _WaterRisingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Upward arrow stem
    canvas.drawLine(
      Offset(w * 0.5, h * 0.56),
      Offset(w * 0.5, h * 0.12),
      paint,
    );
    // Arrowhead left barb
    canvas.drawLine(
      Offset(w * 0.5, h * 0.12),
      Offset(w * 0.30, h * 0.30),
      paint,
    );
    // Arrowhead right barb
    canvas.drawLine(
      Offset(w * 0.5, h * 0.12),
      Offset(w * 0.70, h * 0.30),
      paint,
    );

    // Wave ripple 1
    final wave1 = Path()
      ..moveTo(w * 0.16, h * 0.72)
      ..quadraticBezierTo(w * 0.33, h * 0.65, w * 0.50, h * 0.72)
      ..quadraticBezierTo(w * 0.67, h * 0.79, w * 0.84, h * 0.72);
    canvas.drawPath(wave1, paint);

    // Wave ripple 2
    final wave2 = Path()
      ..moveTo(w * 0.16, h * 0.88)
      ..quadraticBezierTo(w * 0.33, h * 0.81, w * 0.50, h * 0.88)
      ..quadraticBezierTo(w * 0.67, h * 0.95, w * 0.84, h * 0.88);
    canvas.drawPath(wave2, paint);
  }

  @override
  bool shouldRepaint(covariant _WaterRisingPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Prohibited swimming / floodwater wading (H.png during #3).
class _NoFloodwaterIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _NoFloodwaterIcon({
    this.color = const Color(0xFF007D83),
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _NoFloodwaterPainter(color: color)),
    );
  }
}

class _NoFloodwaterPainter extends CustomPainter {
  final Color color;
  const _NoFloodwaterPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    final radius = w * 0.44;

    // Outer circular boundary
    canvas.drawCircle(center, radius, strokePaint);

    // Diagonal slash
    final offset = radius * 0.707;
    canvas.drawLine(
      Offset(center.dx - offset, center.dy - offset),
      Offset(center.dx + offset, center.dy + offset),
      strokePaint,
    );

    // Person head in water
    canvas.drawCircle(Offset(w * 0.48, h * 0.38), w * 0.08, fillPaint);

    // Water wave inside circle
    final wave = Path()
      ..moveTo(w * 0.22, h * 0.64)
      ..quadraticBezierTo(w * 0.36, h * 0.58, w * 0.50, h * 0.64)
      ..quadraticBezierTo(w * 0.64, h * 0.70, w * 0.78, h * 0.64);
    canvas.drawPath(wave, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _NoFloodwaterPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bottle of clean drinking water (I.png after #3).
class _WaterBottleIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _WaterBottleIcon({
    this.color = const Color(0xFF007D83),
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _WaterBottlePainter(color: color)),
    );
  }
}

class _WaterBottlePainter extends CustomPainter {
  final Color color;
  const _WaterBottlePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Cap
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.38, h * 0.10, w * 0.24, h * 0.10),
      const Radius.circular(2),
    );
    canvas.drawRRect(capRect, paint);

    // Bottle outline
    final body = Path()
      ..moveTo(w * 0.40, h * 0.20)
      ..lineTo(w * 0.40, h * 0.28)
      ..quadraticBezierTo(w * 0.26, h * 0.36, w * 0.26, h * 0.46)
      ..lineTo(w * 0.26, h * 0.82)
      ..quadraticBezierTo(w * 0.26, h * 0.90, w * 0.36, h * 0.90)
      ..lineTo(w * 0.64, h * 0.90)
      ..quadraticBezierTo(w * 0.74, h * 0.90, w * 0.74, h * 0.82)
      ..lineTo(w * 0.74, h * 0.46)
      ..quadraticBezierTo(w * 0.74, h * 0.36, w * 0.60, h * 0.28)
      ..lineTo(w * 0.60, h * 0.20)
      ..close();
    canvas.drawPath(body, paint);

    // Water level wavy line
    final waterLine = Path()
      ..moveTo(w * 0.32, h * 0.62)
      ..quadraticBezierTo(w * 0.42, h * 0.58, w * 0.50, h * 0.62)
      ..quadraticBezierTo(w * 0.58, h * 0.66, w * 0.68, h * 0.62);
    canvas.drawPath(waterLine, paint..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(covariant _WaterBottlePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Route map pins with curved dashed path (G.png before #4).
class _RouteLocationIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _RouteLocationIcon({
    this.color = const Color(0xFF007D83),
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _RouteLocationPainter(color: color)),
    );
  }
}

class _RouteLocationPainter extends CustomPainter {
  final Color color;
  const _RouteLocationPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Start location pin (lower-left)
    canvas.drawCircle(Offset(w * 0.28, h * 0.72), w * 0.11, fillPaint);
    canvas.drawCircle(
      Offset(w * 0.28, h * 0.72),
      w * 0.04,
      Paint()..color = Colors.white,
    );

    // Destination pin (upper-right)
    final pinPath = Path()
      ..moveTo(w * 0.74, h * 0.56)
      ..quadraticBezierTo(w * 0.60, h * 0.38, w * 0.60, h * 0.28)
      ..arcToPoint(
        Offset(w * 0.88, h * 0.28),
        radius: Radius.circular(w * 0.14),
        clockwise: true,
      )
      ..quadraticBezierTo(w * 0.88, h * 0.38, w * 0.74, h * 0.56)
      ..close();
    canvas.drawPath(pinPath, fillPaint);
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.28),
      w * 0.045,
      Paint()..color = Colors.white,
    );

    // Route path dots connecting pins
    canvas.drawCircle(Offset(w * 0.40, h * 0.64), 1.3, fillPaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.55), 1.3, fillPaint);
    canvas.drawCircle(Offset(w * 0.59, h * 0.45), 1.3, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _RouteLocationPainter oldDelegate) =>
      oldDelegate.color != color;
}
