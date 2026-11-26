import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/safety_guide_model.dart';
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

  // ==========================================================================
  // INSTRUCTION DETAILS BOTTOM SHEET
  // ==========================================================================

  void _showInstructionDetails(SafetyInstruction instruction) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
                    child: Icon(
                      instruction.icon,
                      color: const Color(0xFF007D83),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          instruction.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: RescueLinkColors.navy,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Flood Safety • ${instruction.stage.label}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: RescueLinkColors.darkTeal,
                          ),
                        ),
                      ],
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
                  instruction.detail,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF2D3748),
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Official Helpline Banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F5F4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      color: Color(0xFF007D83),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'For emergency assistance during floods, dial DMC Hotline 117.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF00666B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: RescueLinkColors.darkTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text(
                    'Got It',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _heroSection(),
                        const SizedBox(height: 22),
                        _disasterTypeSection(),
                        const SizedBox(height: 18),
                        if (_selectedDisaster == DisasterType.flood) ...[
                          _floodBanner(),
                          const SizedBox(height: 18),
                          _tabsRow(),
                          const SizedBox(height: 16),
                          _instructionsCard(),
                        ] else ...[
                          _comingSoonCard(),
                        ],
                        const SizedBox(height: 24),
                        _quickResourcesHeader(),
                        const SizedBox(height: 12),
                        _emergencyContactsCard(),
                        const SizedBox(height: 24),
                        _bottomWaveDecoration(),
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: SizedBox(
        height: 44,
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
                    width: 42,
                    height: 42,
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
                      size: 24,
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
                      width: 38,
                      height: 38,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.health_and_safety_rounded,
                          size: 34,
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
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 20,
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

        final titleSize = isCompact ? 24.5 : 28.0;
        final subtitleSize = isCompact ? 12.5 : 13.5;
        final illustrationSize = isCompact ? 88.0 : 104.0;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Safety Guide',
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: RescueLinkColors.navy,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Learn what to do before, during and after a disaster.',
                    style: TextStyle(
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF4C5E70),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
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
                        size: 44,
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
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: DisasterType.values.map((type) {
              final isSelected = type == _selectedDisaster;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        _selectedDisaster = type;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      constraints: const BoxConstraints(minWidth: 74),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF007D83)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF007D83)
                              : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? const Color(0xFF007D83)
                                      .withValues(alpha: 0.25)
                                : const Color(0xFF071B4D)
                                      .withValues(alpha: 0.04),
                            blurRadius: isSelected ? 8 : 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            type.icon,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF007D83),
                            size: 26,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            type.displayName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : RescueLinkColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // FLOOD SAFETY GUIDE BANNER
  // ==========================================================================

  Widget _floodBanner() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 340;
        final illustrationWidth = isCompact ? 82.0 : 94.0;
        final illustrationHeight = isCompact ? 64.0 : 72.0;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 14 : 18,
            vertical: isCompact ? 13 : 16,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFE2F4F7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFCCEBF0), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Flood Safety Guide',
                      style: TextStyle(
                        fontSize: isCompact ? 17.5 : 19.0,
                        fontWeight: FontWeight.w900,
                        color: RescueLinkColors.navy,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Stay safe and reduce risks during a flood.',
                      style: TextStyle(
                        fontSize: isCompact ? 12.0 : 13.0,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4C5E70),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Prominent professional floodwater & house illustration
              SizedBox(
                width: illustrationWidth,
                height: illustrationHeight,
                child: const CustomPaint(
                  painter: _FloodBannerIllustrationPainter(),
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
            Icons.hourglass_top_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _tabButton(SafetyStage.during, 'During', Icons.bolt_rounded),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _tabButton(
            SafetyStage.after,
            'After',
            Icons.check_circle_outline_rounded,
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
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _selectedStage = stage;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF009F9F), Color(0xFF007D83)],
                  )
                : null,
            color: isSelected ? null : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? Colors.transparent : const Color(0xFFDCE4EC),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF007D83).withValues(alpha: 0.28)
                    : const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: isSelected ? 8 : 4,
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
                  size: 16,
                  color: isSelected ? Colors.white : const Color(0xFF007D83),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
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
          for (int i = 0; i < instructions.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFF0F4F8),
                indent: 74,
                endIndent: 16,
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
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showInstructionDetails(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F5F3),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Center(
                  child: Icon(
                    item.icon,
                    color: const Color(0xFF007D83),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: RescueLinkColors.navy,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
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
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: RescueLinkColors.navy,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _emergencyContactsCard() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F5F3),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Center(
                  child: Icon(
                    Icons.phone_in_talk_rounded,
                    color: Color(0xFF007D83),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Emergency Contacts',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: RescueLinkColors.navy,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Disaster Management Centre, Police & Medical',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF5A6B82),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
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

  // ==========================================================================
  // BOTTOM TEAL WAVE DECORATION
  // ==========================================================================

  Widget _bottomWaveDecoration() {
    return const SizedBox(
      height: 40,
      width: double.infinity,
      child: CustomPaint(painter: _SafetyGuideWavePainter()),
    );
  }
}

// ============================================================================
// VECTOR ARTWORK PAINTERS
// ============================================================================

/// Paints a prominent professional flood banner illustration featuring a house,
/// turbulent water waves, rain clouds and stylized raindrops.
class _FloodBannerIllustrationPainter extends CustomPainter {
  const _FloodBannerIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Rain Cloud on top-left
    final cloudPaint = Paint()
      ..color = const Color(0xFF5A6B82).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(w * 0.28, h * 0.22), 10, cloudPaint);
    canvas.drawCircle(Offset(w * 0.40, h * 0.18), 13, cloudPaint);
    canvas.drawCircle(Offset(w * 0.52, h * 0.23), 10, cloudPaint);

    final cloudBase = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.20, h * 0.22, w * 0.38, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(cloudBase, cloudPaint);

    // Raindrops
    final dropPaint = Paint()
      ..color = const Color(0xFF009F9F)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.24, h * 0.36),
      Offset(w * 0.20, h * 0.46),
      dropPaint,
    );
    canvas.drawLine(
      Offset(w * 0.36, h * 0.34),
      Offset(w * 0.32, h * 0.44),
      dropPaint,
    );
    canvas.drawLine(
      Offset(w * 0.48, h * 0.36),
      Offset(w * 0.44, h * 0.46),
      dropPaint,
    );

    // 2. House Structure
    // Chimney
    canvas.drawRect(
      Rect.fromLTWH(w * 0.70, h * 0.22, w * 0.07, h * 0.15),
      Paint()..color = const Color(0xFF071B4D),
    );

    // Pitched Roof
    final roofPath = Path()
      ..moveTo(w * 0.62, h * 0.24)
      ..lineTo(w * 0.90, h * 0.46)
      ..lineTo(w * 0.34, h * 0.46)
      ..close();
    canvas.drawPath(roofPath, Paint()..color = const Color(0xFF071B4D));

    // House Walls
    final wallRect = Rect.fromLTWH(w * 0.40, h * 0.46, w * 0.44, h * 0.36);
    canvas.drawRRect(
      RRect.fromRectAndRadius(wallRect, const Radius.circular(3)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(wallRect, const Radius.circular(3)),
      Paint()
        ..color = const Color(0xFFCCEBF0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Attic circular window
    canvas.drawCircle(
      Offset(w * 0.62, h * 0.38),
      4.5,
      Paint()..color = const Color(0xFFB0F0E0),
    );

    // First Floor Windows
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.45, h * 0.52, w * 0.10, h * 0.11),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFB0F0E0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.69, h * 0.52, w * 0.10, h * 0.11),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFB0F0E0),
    );

    // Front Door
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.57, h * 0.58, w * 0.10, h * 0.24),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF007D83),
    );

    // 3. Multi-layered Floodwater Waves at the base
    // Back wave (Light mint)
    final backWavePaint = Paint()
      ..color = const Color(0xFFB0F0E0).withValues(alpha: 0.70)
      ..style = PaintingStyle.fill;
    final backWave = Path()
      ..moveTo(0, h * 0.68)
      ..cubicTo(w * 0.25, h * 0.60, w * 0.55, h * 0.74, w * 0.82, h * 0.64)
      ..cubicTo(w * 0.92, h * 0.60, w * 0.97, h * 0.65, w, h * 0.68)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backWave, backWavePaint);

    // Mid wave (Vibrant Teal)
    final midWavePaint = Paint()
      ..color = const Color(0xFF009F9F).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;
    final midWave = Path()
      ..moveTo(0, h * 0.76)
      ..cubicTo(w * 0.22, h * 0.70, w * 0.48, h * 0.84, w * 0.75, h * 0.72)
      ..cubicTo(w * 0.88, h * 0.66, w * 0.96, h * 0.74, w, h * 0.76)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midWave, midWavePaint);

    // Foreground wave (Deep Teal)
    final frontWavePaint = Paint()
      ..color = const Color(0xFF007D83)
      ..style = PaintingStyle.fill;
    final frontWave = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.28, h * 0.80, w * 0.58, h * 0.92, w * 0.85, h * 0.82)
      ..cubicTo(w * 0.92, h * 0.80, w * 0.97, h * 0.84, w, h * 0.85)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontWave, frontWavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints subtle curved teal waves at the bottom of the Safety Guide screen.
class _SafetyGuideWavePainter extends CustomPainter {
  const _SafetyGuideWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Layer 1: Mint background curve
    final wavePaint1 = Paint()
      ..color = const Color(0xFFD2F1E9).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, h * 0.40)
      ..cubicTo(w * 0.25, h * 0.12, w * 0.55, h * 0.68, w * 0.82, h * 0.32)
      ..cubicTo(w * 0.92, h * 0.20, w * 0.97, h * 0.28, w, h * 0.32)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path1, wavePaint1);

    // Layer 2: Deep Teal foreground curve
    final wavePaint2 = Paint()
      ..color = const Color(0xFF007D83).withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(0, h * 0.65)
      ..cubicTo(w * 0.28, h * 0.85, w * 0.62, h * 0.55, w * 0.86, h * 0.68)
      ..cubicTo(w * 0.93, h * 0.72, w * 0.97, h * 0.64, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path2, wavePaint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
