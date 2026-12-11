import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/nearfix_phone_frame.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../core/security/auth_session_service.dart';
import '../../bookings/repositories/booking_repository.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../widgets/nearfix_assets.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/provider_bottom_nav_bar.dart';
import '../widgets/provider_dashboard_route.dart';
import '../widgets/provider_logout_card.dart';
import 'edit_provider_profile_screen.dart';
import 'my_services_screen.dart';
import 'service_area_screen.dart';
import 'availability_screen.dart';
import 'account_settings_screen.dart';
import '../../earnings/screens/earning_screen.dart';
import 'provider_schedule_jobs_screen.dart';

/// Screen: Provider Profile (Provider Preview)
///
/// Features:
/// - Circular in-app Back button with Tap Spotlight returning to dashboard
/// - Bold dark navy "Provider Profile" title
/// - Layered orange-to-gold decorative wave accent in the top-right corner
/// - Warm off-white background (#FAF7F2)
/// - Rounded white profile card with large circular avatar, thin orange ring,
///   provider name, orange verification badge, green "Verified Provider" label,
///   and outlined "Edit Profile" button
/// - Rounded white menu card with "My Services", "Service Area",
///   "Availability" (with subtitle), and "Account Settings"
/// - Persistent bottom navigation bar with Profile tab highlighted
/// - Safe return to dashboard via Back arrow or Home bottom nav tab
class ProviderProfileScreen extends StatefulWidget {
  final String? providerName;
  final bool isVerified;
  final bool showBottomNav;

  const ProviderProfileScreen({
    super.key,
    this.providerName,
    this.isVerified = true,
    this.showBottomNav = true,
  });

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  late String _displayedName;
  String? _liveImageUrl;
  bool _isLive = false;
  bool _isNavigatingToEdit = false;
  bool _isNavigatingToMyServices = false;
  bool _isNavigatingToServiceArea = false;
  bool _isNavigatingToAvailability = false;
  bool _isNavigatingToAccountSettings = false;

  @override
  void initState() {
    super.initState();
    if (widget.providerName != null && widget.providerName!.isNotEmpty) {
      DemoProfileStore.name = widget.providerName!;
    }
    _displayedName = DemoProfileStore.name;
    final service = _signedInSession();
    if (service != null) {
      // Signed in: never show the preview provider; use the registered name.
      _isLive = true;
      _displayedName = widget.providerName ?? '';
      _loadLiveProfile(service);
    }
  }

  /// The session service when a real user is signed in (live mode only).
  AuthSessionService? _signedInSession() {
    if (BookingRepository.isDemoMode) return null;
    try {
      final service = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(authSessionServiceProvider);
      return service.state.isAuthenticated ? service : null;
    } catch (_) {
      return null;
    }
  }

  /// Name and photo the provider registered with (GET /api/profiles/me).
  Future<void> _loadLiveProfile(AuthSessionService service) async {
    final profile = service.state.profile ?? await service.refreshProfile();
    if (!mounted || profile == null) return;
    final name = profile.displayName.trim();
    setState(() {
      if (name.isNotEmpty) {
        _displayedName = name;
        DemoProfileStore.name = name;
      }
      _liveImageUrl = profile.profileImageUrl;
    });
  }

  Future<void> _openMyServices() async {
    if (!mounted || _isNavigatingToMyServices) return;
    _isNavigatingToMyServices = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const MyServicesScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToMyServices = false;
      }
    }
  }

  Future<void> _openServiceArea() async {
    if (!mounted || _isNavigatingToServiceArea) return;
    _isNavigatingToServiceArea = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const ServiceAreaScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToServiceArea = false;
      }
    }
  }

  Future<void> _openAvailability() async {
    if (!mounted || _isNavigatingToAvailability) return;
    _isNavigatingToAvailability = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const AvailabilityScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToAvailability = false;
      }
    }
  }

  Future<void> _openAccountSettings() async {
    if (!mounted || _isNavigatingToAccountSettings) return;
    _isNavigatingToAccountSettings = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => const AccountSettingsScreen(),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        _isNavigatingToAccountSettings = false;
      }
    }
  }

  Future<void> _openEditProfile() async {
    if (!mounted || _isNavigatingToEdit) return;
    _isNavigatingToEdit = true;
    try {
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => const EditProviderProfileScreen(),
        ),
      );
      if (saved == true && mounted) {
        setState(() {
          _displayedName = DemoProfileStore.name;
        });
      }
    } finally {
      if (mounted) {
        _isNavigatingToEdit = false;
      }
    }
  }
  void _showNotAvailable(BuildContext context, [String? featureName]) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          featureName != null
              ? '$featureName: Not available in this preview'
              : 'Not available in this preview',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onBottomNavTapped(int index) {
    if (index == 3) return; // Already on Profile screen
    if (index == 0) {
      // Home tab: return to root dashboard
      ProviderDashboardRoute.popTo(context);
      return;
    }
    Widget targetScreen;
    if (index == 1) {
      targetScreen =
          const ProviderScheduleJobsScreen(showBottomNav: true);
    } else if (index == 2) {
      targetScreen = const EarningScreen(showBottomNav: true);
    } else {
      final tabNames = ['Home', 'Jobs', 'Earnings', 'Profile'];
      _showNotAvailable(context, tabNames[index]);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => targetScreen),
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: NearFixPalette.peachCream,
        shape: BoxShape.circle,
        border: Border.all(
          color: NearFixPalette.vividOrange,
          width: 2,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.person_rounded,
          color: NearFixPalette.vividOrange,
          size: 44,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      NearFixPhoneFrame(child: Builder(builder: _buildScreen));

  Widget _buildScreen(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Layered orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 160,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ProfileCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Circular Back Button & Centered Bold Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              label: l10n.back,
                              button: true,
                              child: NearFixTapSpotlightTarget(
                                isCircle: true,
                                isNavigation: true,
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: NearFixPalette.vividOrange
                                          .withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
                                    color: NearFixPalette.white,
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: NearFixPalette.navy,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  l10n.providerProfile,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: NearFixPalette.navy,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40), // Balance back button
                          ],
                        ),
                      ),

                      // Main Scrollable Profile Content
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          child: Column(
                            children: [
                              // 1. Profile Summary Card
                              _buildProfileCard(context, l10n),
                              const SizedBox(height: 16),

                              // 2. Menu Navigation Card
                              _buildMenuCard(context, l10n),
                              const SizedBox(height: 18),

                              // 3. Logout
                              const ProviderLogoutCard(),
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
        bottomNavigationBar: widget.showBottomNav
            ? ProviderBottomNavBar(
                selectedIndex: 3,
                onTabSelected: _onBottomNavTapped,
              )
            : null,
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Large circular avatar with thin orange ring
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: NearFixPalette.vividOrange,
                width: 2.0,
              ),
            ),
            child: ClipOval(
              child: DemoProfileStore.avatarBytes != null
                  ? Image.memory(
                      DemoProfileStore.avatarBytes!,
                      width: 82,
                      height: 82,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildFallbackAvatar(),
                    )
                  : _isLive
                  ? (_liveImageUrl != null
                        ? Image.network(
                            _liveImageUrl!,
                            width: 82,
                            height: 82,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildFallbackAvatar(),
                          )
                        : _buildFallbackAvatar())
                  : Image.asset(
                      NearFixAssets.providerAvatar,
                      width: 82,
                      height: 82,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildFallbackAvatar(),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // Provider Name and Orange Verification Check Badge
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  _displayedName,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.isVerified) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.verified,
                  color: NearFixPalette.vividOrange,
                  size: 21,
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),

          // Green "Verified Provider" Status Label
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 10,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                l10n.verifiedProvider,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Outlined Edit Profile Button
          NearFixTapSpotlightTarget(
            borderRadius: 12,
            isNavigation: true,
            onTap: _openEditProfile,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 9),
              decoration: BoxDecoration(
                color: NearFixPalette.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: NearFixPalette.vividOrange,
                  width: 1.5,
                ),
              ),
              child: Text(
                l10n.editProfile,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: NearFixPalette.vividOrange,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        children: [
          // 1. My Services
          _buildMenuRow(
            context: context,
            icon: Icons.handyman_rounded,
            title: l10n.myServices,
            subtitle: l10n.myServicesSubtitle,
            onTap: _openMyServices,
            isFirst: true,
          ),
          const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),

          // 2. Service Area
          _buildMenuRow(
            context: context,
            icon: Icons.location_on_rounded,
            title: l10n.serviceArea,
            subtitle: l10n.serviceAreaSubtitle,
            onTap: _openServiceArea,
          ),
          const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),

          // 3. Availability (with subtitle)
          _buildMenuRow(
            context: context,
            icon: Icons.calendar_month_rounded,
            title: l10n.availability,
            subtitle: l10n.availabilitySubtitle,
            onTap: _openAvailability,
          ),
          const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),

          // 4. Account Settings
          _buildMenuRow(
            context: context,
            icon: Icons.settings_rounded,
            title: l10n.accountSettings,
            subtitle: l10n.accountSettingsSubtitle,
            onTap: _openAccountSettings,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Orange icon on pale cream tile
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: NearFixPalette.peachCream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: NearFixPalette.vividOrange,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Title and Optional Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Right Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: NearFixPalette.slate,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _ProfileCornerWavePainter extends CustomPainter {
  const _ProfileCornerWavePainter();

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
      ..lineTo(size.width * 0.22, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.35,
        size.width * 0.58,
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
      ..lineTo(size.width * 0.38, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.42,
        size.width * 0.68,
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
