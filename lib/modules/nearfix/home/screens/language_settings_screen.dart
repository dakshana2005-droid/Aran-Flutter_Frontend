import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';

import '../widgets/nearfix_tap_spotlight.dart';
import 'account_settings_screen.dart';

/// Screen: Language Settings (Provider Preview)
///
/// Features trilingual localization for English and Tamil, with Sinhala marked Coming Soon:
/// - Circular back button returning to Account Settings screen
/// - Header title "Language" with decorative top-right corner wave
/// - Translation icon inside a rounded cream container with subtitle
/// - White rounded card with three language choices:
///   1. English (Enabled)
///   2. සිංහල (Sinhala) — Disabled (Coming Soon)
///   3. தமிழ் (Tamil) — Enabled
/// - Left-aligned circular radio button indicators (orange when selected, grey outline when unselected)
/// - Selected row highlighted with subtle cream background
/// - Full-width "Save Language" orange-to-gold gradient button shown only when selection changes
/// - Automatically updates NearFix Provider app-wide locale and returns to Account Settings
class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);

  static const List<String> _languages = [
    'English',
    'සිංහල (Sinhala)',
    'தமிழ் (Tamil)',
  ];

  late String _savedLanguage;
  late String _selectedLanguage;

  @override
  void initState() {
    super.initState();
    final current = DemoAccountSettingsStore.selectedLanguage;
    if (current.startsWith('தமிழ்')) {
      _savedLanguage = 'தமிழ் (Tamil)';
    } else {
      // Sinhala is not implemented yet; normalize safely to English
      _savedLanguage = 'English';
    }
    _selectedLanguage = _savedLanguage;
  }

  Future<void> _handleSave() async {
    try {
      DemoAccountSettingsStore.selectedLanguage = _selectedLanguage;
      NearFixLocaleNotifier.setLanguage(_selectedLanguage);

      if (!mounted) return;

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            'Language set to $_selectedLanguage',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );

      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: const Text(
            'Failed to save language preference. Please try again.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Decorative orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 170,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _LanguageCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(context, l10n),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildLanguageHero(l10n),
                              const SizedBox(height: 28),
                              _buildLanguageCard(),
                              if (_selectedLanguage != _savedLanguage) ...[
                                const SizedBox(height: 32),
                                _buildSaveButton(context, l10n),
                              ],
                            ],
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
    );
  }

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              borderRadius: 21,
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF5EB),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: _darkNavy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n.language,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _darkNavy,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageHero(NearFixLocalizations l10n) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5EB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(
            child: Icon(
              Icons.translate_rounded,
              color: _primaryOrange,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.chooseAppLanguage,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < _languages.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
            _buildLanguageRow(
              language: _languages[i],
              isSelected: _selectedLanguage == _languages[i],
              isDisabled: _languages[i].startsWith('සිංහල'),
              onTap: () {
                if (_languages[i].startsWith('සිංහල')) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: _darkNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      content: const Text(
                        'Sinhala language is not available yet.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                setState(() => _selectedLanguage = _languages[i]);
              },
              borderRadius: i == 0
                  ? const BorderRadius.vertical(top: Radius.circular(20))
                  : (i == _languages.length - 1
                      ? const BorderRadius.vertical(bottom: Radius.circular(20))
                      : BorderRadius.zero),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLanguageRow({
    required String language,
    required bool isSelected,
    required bool isDisabled,
    required VoidCallback onTap,
    BorderRadius? borderRadius,
  }) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF5EB) : Colors.transparent,
          borderRadius: borderRadius,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: Row(
          children: [
            // Custom circular radio indicator
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? _primaryOrange
                      : (isDisabled
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFFCBD5E1)),
                  width: isSelected ? 2.5 : 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _primaryOrange,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      language,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDisabled ? const Color(0xFF94A3B8) : _darkNavy,
                        letterSpacing: -0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isDisabled) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Coming Soon',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleSave,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_primaryOrange, _goldenYellow],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _primaryOrange.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            l10n.saveLanguage,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _LanguageCornerWavePainter extends CustomPainter {
  const _LanguageCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.15, 0)
      ..cubicTo(
        size.width * 0.40,
        size.height * 0.35,
        size.width * 0.55,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.50,
        size.height * 0.42,
        size.width * 0.65,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
