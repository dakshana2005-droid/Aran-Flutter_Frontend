import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// In-memory store for provider services preview state.
///
/// Keeps selected services, years of experience, and bio local to the current
/// session, persisting changes across screen transitions and reopenings.
class DemoServicesStore {
  static Set<String> selectedServices = {
    'Plumbing',
    'Electrical Work',
    'Carpentry',
  };

  static String experience = '5 - 10 years';

  static String bio =
      'Skilled and reliable home service professional with 8+ years of experience in plumbing, electrical and general repairs.';

  /// Update the session state with new services, experience, and bio.
  static void update({
    required Set<String> newServices,
    required String newExperience,
    required String newBio,
  }) {
    selectedServices = Set<String>.from(newServices);
    experience = newExperience;
    bio = newBio.trim();
  }

  /// Reset the services state to initial preview defaults.
  static void reset() {
    selectedServices = {
      'Plumbing',
      'Electrical Work',
      'Carpentry',
    };
    experience = '5 - 10 years';
    bio =
        'Skilled and reliable home service professional with 8+ years of experience in plumbing, electrical and general repairs.';
  }
}

/// Metadata model for a selectable service row.
class _ServiceOption {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;

  const _ServiceOption({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });
}

/// Screen: My Services (Provider Preview)
///
/// Closely matches the reference design:
/// - Circular back button returning to Profile screen
/// - Centered "My Services" title with active "Services" tab indicator
/// - Select Your Services section with 6 selectable rows:
///   Plumbing, Electrical Work, AC Service & Repair, Home Appliances, Carpentry, Painting
/// - Years of Experience rounded dropdown selector
/// - About You multiline bio input with 500-char limit and live character counter
/// - Full-width orange-to-gold gradient Save button with validation
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({super.key});

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);
  static const Color _unselectedGrey = Color(0xFFE2E8F0);

  static const List<_ServiceOption> _serviceOptions = [
    _ServiceOption(
      title: 'Plumbing',
      icon: Icons.build_rounded,
      iconColor: Color(0xFFEA900B),
      iconBgColor: Color(0xFFFFF4EA),
    ),
    _ServiceOption(
      title: 'Electrical Work',
      icon: Icons.bolt_rounded,
      iconColor: Color(0xFFF59E0B),
      iconBgColor: Color(0xFFFEF9E7),
    ),
    _ServiceOption(
      title: 'AC Service & Repair',
      icon: Icons.ac_unit_rounded,
      iconColor: Color(0xFF0284C7),
      iconBgColor: Color(0xFFE0F2FE),
    ),
    _ServiceOption(
      title: 'Home Appliances',
      icon: Icons.local_laundry_service_outlined,
      iconColor: Color(0xFF475569),
      iconBgColor: Color(0xFFF1F5F9),
    ),
    _ServiceOption(
      title: 'Carpentry',
      icon: Icons.edit_outlined,
      iconColor: Color(0xFFEA580C),
      iconBgColor: Color(0xFFFFF4EA),
    ),
    _ServiceOption(
      title: 'Painting',
      icon: Icons.format_paint_rounded,
      iconColor: Color(0xFFEA580C),
      iconBgColor: Color(0xFFFFF1EE),
    ),
  ];

  static const List<String> _experienceChoices = [
    'Less than 1 year',
    '1 - 2 years',
    '3 - 5 years',
    '5 - 10 years',
    'More than 10 years',
  ];

  late Set<String> _selectedServices;
  late String _selectedExperience;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    _selectedServices = Set<String>.from(DemoServicesStore.selectedServices);
    _selectedExperience = _experienceChoices.contains(DemoServicesStore.experience)
        ? DemoServicesStore.experience
        : '5 - 10 years';
    _bioController = TextEditingController(text: DemoServicesStore.bio);
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  void _toggleService(String title) {
    setState(() {
      if (_selectedServices.contains(title)) {
        _selectedServices.remove(title);
      } else {
        _selectedServices.add(title);
      }
    });
  }

  void _handleSave() {
    final l10n = NearFixLocalizations.of(context);
    if (_selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            l10n.errSelectAtLeastOneService,
            style: const TextStyle(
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

    // Save entered selections, experience, and bio to session state
    DemoServicesStore.update(
      newServices: _selectedServices,
      newExperience: _selectedExperience,
      newBio: _bioController.text,
    );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.msgServicesSavedSuccess,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(context, l10n),
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSelectServicesSection(l10n),
                      const SizedBox(height: 22),
                      _buildExperienceSection(l10n),
                      const SizedBox(height: 22),
                      _buildAboutYouSection(l10n),
                      const SizedBox(height: 28),
                      _buildSaveButton(context, l10n),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: l10n.back,
                  button: true,
                  child: NearFixTapSpotlightTarget(
                    borderRadius: 22,
                    isCircle: true,
                    isNavigation: true,
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF5EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: _darkNavy,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                l10n.myServices,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _darkNavy,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Active Services Tab Indicator
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.services,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _primaryOrange,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 140,
              height: 3.5,
              decoration: BoxDecoration(
                color: _primaryOrange,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(
          height: 1,
          thickness: 1,
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
        ),
      ],
    );
  }

  Widget _buildSelectServicesSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.selectServicesHero,
          style: const TextStyle(
            fontSize: 18.5,
            fontWeight: FontWeight.w900,
            color: _darkNavy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          l10n.chooseServicesProvided,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _slateGrey,
          ),
        ),
        const SizedBox(height: 14),
        ..._serviceOptions.map((service) {
          final isSelected = _selectedServices.contains(service.title);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildServiceRow(service, isSelected, l10n),
          );
        }),
      ],
    );
  }

  Widget _buildServiceRow(_ServiceOption service, bool isSelected, NearFixLocalizations l10n) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggleService(service.title),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFFED7AA) : const Color(0xFFF1F5F9),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08161B35),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: service.iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  service.icon,
                  color: service.iconColor,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Service Name
            Expanded(
              child: Text(
                l10n.serviceTitle(service.title),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _darkNavy,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            // Checkbox on the right
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? _primaryOrange : _unselectedGrey,
                borderRadius: BorderRadius.circular(6),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExperienceSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.yearsOfExperience,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: _darkNavy,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06161B35),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedExperience,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _darkNavy,
                size: 26,
              ),
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _darkNavy,
              ),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(14),
              items: _experienceChoices.map((choice) {
                return DropdownMenuItem<String>(
                  value: choice,
                  child: Text(
                    l10n.experienceChoice(choice),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _darkNavy,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedExperience = value;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutYouSection(NearFixLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              l10n.aboutYou,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: _darkNavy,
                letterSpacing: -0.2,
              ),
            ),
            Text(
              l10n.briefBio,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: _slateGrey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06161B35),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _bioController,
                maxLines: 4,
                minLines: 3,
                maxLength: 500,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                buildCounter: (
                  context, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) =>
                    null,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: l10n.aboutYouHint,
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: _darkNavy,
                  height: 1.4,
                ),
                onChanged: (text) => setState(() {}),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  '${_bioController.text.length}/500',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _slateGrey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
            l10n.save,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}
