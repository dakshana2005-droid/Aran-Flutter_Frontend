import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

const _background = Color(0xFFC8F0ED);
const _mint = Color(0xFF7ED3D1);
const _teal = Color(0xFF0A6D78);
const _navy = Color(0xFF0B2545);
const _secondary = Color(0xFF4A5568);
const _amber = Color(0xFFD97706);
const _amberLight = Color(0xFFFEF3C7);

// ============================================================================
// DONATION NEEDS RESULT & SCREEN (EXISTING FEATURES PRESERVED)
// ============================================================================

class DonationNeedsResult {
  const DonationNeedsResult({
    required this.selectedItems,
    this.continueDonation = false,
  });

  final Set<String> selectedItems;
  final bool continueDonation;
}

class DonationNeedsScreen extends StatefulWidget {
  const DonationNeedsScreen({
    super.key,
    this.area = 'Mannar',
    this.initialSelected = const {},
    this.onNotifications,
    this.onChangeArea,
    this.onDonations,
    this.onProfile,
  });

  final String area;
  final Set<String> initialSelected;
  final VoidCallback? onNotifications;
  final VoidCallback? onChangeArea;
  final VoidCallback? onDonations;
  final VoidCallback? onProfile;

  @override
  State<DonationNeedsScreen> createState() => _DonationNeedsScreenState();
}

class _DonationNeedsScreenState extends State<DonationNeedsScreen> {
  late final Set<String> _selected;
  bool _allowPop = false;
  bool _closing = false;

  final ScrollController _scrollController = ScrollController();

  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _emeraldTeal = Color(0xFF009B89);
  static const _paleAqua = Color(0xFFD9F5FA);
  static const _secondary = Color(0xFF4A5568);

  static const _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';
  static const _heroOriginalAsset =
      'assets/images/rescuelink/rescuelink_hero_original.png';

  // 7 cards matching Reference Image 2 in exact order
  static const List<_Need> _needs = [
    _Need(
      title: 'First Aid Kits & Medical Supplies',
      quantity: '8 kits needed',
      asset: 'assets/images/rescuelink/need_first_aid_final.png',
      fallback: Icons.medical_services_outlined,
      unit: 'kits',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFECE5),
      badgeFg: Color(0xFFD32F2F),
    ),
    _Need(
      title: 'Sleeping Supplies',
      quantity: '15 sets needed',
      asset: 'assets/images/rescuelink/need_sleeping_supplies_final.png',
      fallback: Icons.bed_outlined,
      unit: 'sets',
      defaultQuantity: 3,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE8EAF6),
      badgeFg: Color(0xFF303F9F),
    ),
    _Need(
      title: 'Baby Care Supplies',
      quantity: '10 packs needed',
      asset: 'assets/images/rescuelink/need_baby_care_final.png',
      fallback: Icons.child_care,
      unit: 'packs',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFF8E1),
      badgeFg: Color(0xFFB78103),
    ),
    _Need(
      title: 'Hygiene Equipment',
      quantity: '12 kits needed',
      asset: 'assets/images/rescuelink/need_hygiene_final.png',
      fallback: Icons.soap_outlined,
      unit: 'kits',
      defaultQuantity: 3,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE1F5FE),
      badgeFg: Color(0xFF0277BD),
    ),
    _Need(
      title: 'Sanitary Care Packs',
      quantity: '20 packs needed',
      asset: 'assets/images/rescuelink/need_sanitary_care_final.png',
      fallback: Icons.clean_hands_outlined,
      unit: 'packs',
      defaultQuantity: 4,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFCE4EC),
      badgeFg: Color(0xFFC2185B),
    ),
    _Need(
      title: 'Mosquito Nets',
      quantity: '18 nets needed',
      asset: 'assets/images/rescuelink/need_mosquito_nets_final.png',
      fallback: Icons.grid_view_outlined,
      unit: 'nets',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE8F5E9),
      badgeFg: Color(0xFF2E7D32),
    ),
    _Need(
      title: 'Temporary Shelter Kits',
      quantity: '14 kits needed',
      asset: 'assets/images/rescuelink/need_shelter_kits_final.png',
      fallback: Icons.roofing_outlined,
      unit: 'kits',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFF3E0),
      badgeFg: Color(0xFFE65100),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initialSelected);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggle(String title) {
    setState(() {
      if (!_selected.add(title)) {
        _selected.remove(title);
      }
    });
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: _teal,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _open(VoidCallback? action, String name) {
    if (action != null) {
      action();
    } else {
      _message('$name is active in RescueLink LK demo mode.');
    }
  }

  void _close({bool continueDonation = false}) {
    if (_closing) return;
    _closing = true;

    final result = DonationNeedsResult(
      selectedItems: Set<String>.from(_selected),
      continueDonation: continueDonation,
    );

    setState(() {
      _allowPop = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop(result);
    });
  }

  void _continue() {
    if (_selected.isEmpty) {
      _message('Select an item to donate.');
      return;
    }

    _close(continueDonation: true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<DonationNeedsResult>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEFFAFF),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE4F7FA), Color(0xFFEFFAFF), Colors.white],
              stops: [0.0, 0.35, 0.75],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Stack(
                  children: [
                    // Scrollable content (independent vertical scroll)
                    Positioned.fill(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 110),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildAppHeader(),
                            const SizedBox(height: 4),
                            _buildHeroSection(),
                            const SizedBox(height: 12),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final need in _needs) ...[
                                    _buildNeedCard(need),
                                    const SizedBox(height: 10),
                                  ],
                                  const SizedBox(height: 6),
                                  Center(
                                    child: TextButton(
                                      onPressed: () => _close(),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 6,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'See less ',
                                            style: TextStyle(
                                              color: _teal,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Icon(
                                            Icons.keyboard_arrow_up_rounded,
                                            color: _teal,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildContinueButton(),
                                  const SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Fixed bottom navigation bar
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildBottomNavigation(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 1. APP HEADER (EXACTLY MATCHING REFERENCE IMAGE 2)
  // ============================================================================

  Widget _buildAppHeader() {
    final cartCount = _selected.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          // RescueLink LK Original Logo
          Image.asset(
            _logoAsset,
            width: 44,
            height: 44,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.health_and_safety_rounded,
              color: _teal,
              size: 38,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'RescueLink ',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'LK',
                        style: TextStyle(
                          color: _teal,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Relief • Donate • Support',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Three Individual Rounded White Icon Containers matching Image 2
          _buildHeaderSquircle(
            onTap: _continue,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  color: _navy,
                  size: 21,
                ),
                if (cartCount > 0)
                  Positioned(
                    top: -6,
                    right: -7,
                    child: Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Center(
                        child: Text(
                          '$cartCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildHeaderSquircle(
            onTap: () => _open(widget.onNotifications, 'Notifications'),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: _navy,
                  size: 22,
                ),
                Positioned(
                  top: 0,
                  right: 1,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildHeaderSquircle(
            onTap: () {
              if (widget.onProfile != null) {
                widget.onProfile!();
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => DonorProfileScreen(
                    area: widget.area,
                    onNotifications: widget.onNotifications,
                    onDonations: widget.onDonations,
                  ),
                ),
              );
            },
            child: const Icon(Icons.person_outline, color: _navy, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSquircle({
    required Widget child,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2EFEB), width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10081344),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }

  // ============================================================================
  // 2. HERO SECTION ("Nearby Needs" + UNDERLINE + MANNAR + ORIGINAL ILLUSTRATION)
  // ============================================================================

  Widget _buildHeroSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 110,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Original Image 1 transparent illustration positioned behind and to the right
            Positioned(
              right: -12,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: SizedBox(
                  height: 110,
                  child: Image.asset(
                    _heroOriginalAsset,
                    fit: BoxFit.fitHeight,
                    alignment: Alignment.centerRight,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(),
                  ),
                ),
              ),
            ),

            // Left Hero Content (Heading, Underline, Location Selector)
            Positioned(
              left: 0,
              top: 4,
              bottom: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Nearby Needs',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 44,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: _teal,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                  _buildAreaSelector(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAreaSelector() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: _paleAqua,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(widget.onChangeArea, 'Area selection'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on, size: 16, color: _teal),
                const SizedBox(width: 4),
                Text(
                  widget.area,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _teal,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 3. SEVEN DONATION CARDS (MATCHING REFERENCE IMAGE 2 EXACT VISUALS)
  // ============================================================================

  Widget _buildNeedCard(_Need need) {
    final selected = _selected.contains(need.title);

    return Semantics(
      label: need.title,
      checked: selected,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5FBFC), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C081344),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _toggle(need.title),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  // Photo thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 76,
                      height: 54,
                      color: const Color(0xFFF7FDFC),
                      child: Image.asset(
                        need.asset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(need.fallback, size: 28, color: _teal),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Title and Location
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            need.title,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.home_work_outlined,
                                size: 13,
                                color: _teal,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                need.location,
                                style: const TextStyle(
                                  color: _secondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Consistently aligned vertical teal separator (forms one straight column)
                  Container(
                    width: 1,
                    height: 24,
                    color: const Color(0xFF007C80).withValues(alpha: 0.3),
                  ),
                  const SizedBox(width: 7),

                  // Consistently aligned Quantity Badge with fixed container width
                  SizedBox(
                    width: 100,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: need.badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          need.quantity,
                          maxLines: 1,
                          style: TextStyle(
                            color: need.badgeFg,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),

                  // Circular Selection Button matching Image 2
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: selected ? _emeraldTeal : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            selected ? _emeraldTeal : const Color(0xFF99D6DC),
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 15)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 4. "CONTINUE DONATION" BUTTON (MATCHING REFERENCE IMAGE 2)
  // ============================================================================

  Widget _buildContinueButton() {
    final enabled = _selected.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: enabled
            ? const LinearGradient(colors: [_teal, _emeraldTeal])
            : null,
        color: enabled ? null : const Color(0xFF9BBFBE),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x33007C80),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: enabled ? _continue : null,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: const Color(0xFFF2F7F7),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Continue donation',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  // ============================================================================
  // 5. BOTTOM NAVIGATION BAR (FIXED 3 TABS WITH SUBTLE WAVE ACCENT)
  // ============================================================================

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: const Color(0xFFE5FBFC), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14081344),
            blurRadius: 18,
            offset: Offset(0, -2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle wave decoration along the lower edge matching Image 2
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 12,
            child: CustomPaint(painter: _NeedsBottomWavePainter()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _navDockItem(
                  label: 'Home',
                  icon: Icons.home_rounded,
                  active: true,
                  onTap: () => _close(),
                ),
                _navDockItem(
                  label: 'Donations',
                  icon: Icons.inventory_2_outlined,
                  active: false,
                  onTap: () {
                    if (widget.onDonations != null) {
                      widget.onDonations!();
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => MyDonationsScreen(
                          area: widget.area,
                          onNotifications: widget.onNotifications,
                          onProfile: widget.onProfile,
                        ),
                      ),
                    );
                  },
                ),
                _navDockItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  active: false,
                  onTap: () {
                    if (widget.onProfile != null) {
                      widget.onProfile!();
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => DonorProfileScreen(
                          area: widget.area,
                          onNotifications: widget.onNotifications,
                          onDonations: widget.onDonations,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navDockItem({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: active
                  ? BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(20),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 24, color: active ? _teal : _navy),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      color: active ? _teal : _navy,
                      fontSize: 11,
                      fontWeight:
                          active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SUBTLE WAVE DECORATION PAINTER FOR CARD & DOCK BOTTOM
// ============================================================================

class _NeedsBottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..color = const Color(0xFF12C9D4).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.2,
        size.width * 0.65,
        size.height * 0.8,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 1.1,
        size.width,
        size.height * 0.5,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// ============================================================================

class _Need {
  const _Need({
    required this.title,
    required this.quantity,
    required this.asset,
    required this.fallback,
    this.unit = 'items',
    this.defaultQuantity = 1,
    this.location = 'Mannar Relief Centre',
    this.badgeBg = const Color(0xFFFFECE5),
    this.badgeFg = const Color(0xFFD32F2F),
  });

  final String title;
  final String quantity;
  final String asset;
  final IconData fallback;
  final String unit;
  final int defaultQuantity;
  final String location;
  final Color badgeBg;
  final Color badgeFg;
}

class _DonationItemCatalog {
  _DonationItemCatalog._();

  static const List<_Need> catalog = [
    _Need(
      title: 'First Aid Kits & Medical Supplies',
      quantity: '8 kits needed',
      asset: 'assets/images/rescuelink/need_first_aid_final.png',
      fallback: Icons.medical_services_outlined,
      unit: 'kits',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFECE5),
      badgeFg: Color(0xFFD32F2F),
    ),
    _Need(
      title: 'Sleeping Supplies',
      quantity: '15 sets needed',
      asset: 'assets/images/rescuelink/need_sleeping_supplies_final.png',
      fallback: Icons.bed_outlined,
      unit: 'sets',
      defaultQuantity: 3,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE8EAF6),
      badgeFg: Color(0xFF303F9F),
    ),
    _Need(
      title: 'Baby Care Supplies',
      quantity: '10 packs needed',
      asset: 'assets/images/rescuelink/need_baby_care_final.png',
      fallback: Icons.child_care,
      unit: 'packs',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFF8E1),
      badgeFg: Color(0xFFB78103),
    ),
    _Need(
      title: 'Hygiene Equipment',
      quantity: '12 kits needed',
      asset: 'assets/images/rescuelink/need_hygiene_final.png',
      fallback: Icons.soap_outlined,
      unit: 'kits',
      defaultQuantity: 3,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE1F5FE),
      badgeFg: Color(0xFF0277BD),
    ),
    _Need(
      title: 'Sanitary Care Packs',
      quantity: '20 packs needed',
      asset: 'assets/images/rescuelink/need_sanitary_care_final.png',
      fallback: Icons.clean_hands_outlined,
      unit: 'packs',
      defaultQuantity: 4,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFCE4EC),
      badgeFg: Color(0xFFC2185B),
    ),
    _Need(
      title: 'Mosquito Nets',
      quantity: '18 nets needed',
      asset: 'assets/images/rescuelink/need_mosquito_nets_final.png',
      fallback: Icons.grid_view_outlined,
      unit: 'nets',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE8F5E9),
      badgeFg: Color(0xFF2E7D32),
    ),
    _Need(
      title: 'Temporary Shelter Kits',
      quantity: '14 kits needed',
      asset: 'assets/images/rescuelink/need_shelter_kits_final.png',
      fallback: Icons.roofing_outlined,
      unit: 'kits',
      defaultQuantity: 2,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFF3E0),
      badgeFg: Color(0xFFE65100),
    ),
    _Need(
      title: 'Food packs',
      quantity: '250 packs needed',
      asset: 'assets/images/rescuelink/need_food_packs_final.png',
      fallback: Icons.inventory_2_outlined,
      unit: 'packs',
      defaultQuantity: 5,
    ),
    _Need(
      title: 'Drinking water',
      quantity: '1,000 L needed',
      asset: 'assets/images/rescuelink/need_drinking_water_final.png',
      fallback: Icons.water_drop_outlined,
      unit: 'bottles',
      defaultQuantity: 10,
    ),
    _Need(
      title: 'Clothing Supplies',
      quantity: '300 items needed',
      asset: 'assets/images/rescuelink/need_clothing_supplies_final.png',
      fallback: Icons.checkroom,
      unit: 'sets',
      defaultQuantity: 4,
    ),
  ];

  static _Need find(String title) {
    for (final need in catalog) {
      if (need.title.trim().toLowerCase() == title.trim().toLowerCase()) {
        return need;
      }
    }
    return _Need(
      title: title,
      quantity: 'Assistance needed',
      asset: 'assets/images/offer_supplies.png',
      fallback: Icons.volunteer_activism_outlined,
      unit: 'items',
      defaultQuantity: 1,
    );
  }
}

enum DonationFulfillmentType {
  dropOff,
  pickup,
}

class DonationItemPledge {
  DonationItemPledge({
    required this.title,
    required this.asset,
    required this.fallback,
    required this.unit,
    required this.targetQuantity,
    required this.quantity,
    this.condition = 'Brand New / Sealed',
  });

  final String title;
  final String asset;
  final IconData fallback;
  final String unit;
  final String targetQuantity;
  int quantity;
  String condition;
}

class DonationPledge {
  DonationPledge({
    required this.area,
    required this.reliefCentre,
    required this.items,
    required this.fulfillmentType,
    required this.scheduledSlot,
    required this.donorName,
    required this.contactPhone,
    required this.pickupAddress,
    required this.isAnonymous,
    required this.specialNotes,
    required this.createdAt,
    required this.referenceId,
    this.isSubmittedToBackend = false,
    this.submissionStatus = 'Not Submitted (Backend Unavailable)',
  });

  final String area;
  final String reliefCentre;
  final List<DonationItemPledge> items;
  final DonationFulfillmentType fulfillmentType;
  final String scheduledSlot;
  final String donorName;
  final String contactPhone;
  final String? pickupAddress;
  final bool isAnonymous;
  final String specialNotes;
  final DateTime createdAt;
  final String referenceId;
  final bool isSubmittedToBackend;
  final String submissionStatus;
}

/// In-memory repository for demonstration pledges created during the current app session.
/// Guarantees that demonstration pledges can be inspected in "My Donations" without
/// inventing completed backend records or transmitting unencrypted donor data.
class DemonstrationDonationStore {
  DemonstrationDonationStore._();
  static final DemonstrationDonationStore instance =
      DemonstrationDonationStore._();

  final List<DonationPledge> _pledges = [];

  List<DonationPledge> get pledges => List.unmodifiable(_pledges);

  void addPledge(DonationPledge pledge) {
    _pledges.insert(0, pledge);
  }

  void clear() {
    _pledges.clear();
  }
}

// ============================================================================
// PHASE 2 - STEP 1: DONATION DETAILS SCREEN
// ============================================================================

class DonationDetailsScreen extends StatefulWidget {
  const DonationDetailsScreen({
    super.key,
    required this.area,
    required this.selectedItemTitles,
    this.reliefCentre = 'Mannar Relief Centre (Demonstration Centre)',
  });

  final String area;
  final List<String> selectedItemTitles;
  final String reliefCentre;

  @override
  State<DonationDetailsScreen> createState() => _DonationDetailsScreenState();
}

class _DonationDetailsScreenState extends State<DonationDetailsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final List<DonationItemPledge> _items;
  final Map<String, TextEditingController> _quantityControllers = {};

  final TextEditingController _nameController =
      TextEditingController(text: 'Anonymous Donor');
  final TextEditingController _phoneController =
      TextEditingController(text: '+94 77 123 4567');
  final TextEditingController _addressController =
      TextEditingController(text: 'Main Street, Mannar');
  final TextEditingController _notesController = TextEditingController();

  DonationFulfillmentType _fulfillment = DonationFulfillmentType.dropOff;
  String _selectedSlot = 'Today, 2:00 PM - 5:00 PM (Simulated)';
  bool _isAnonymous = true;

  static const List<String> _slots = [
    'Today, 2:00 PM - 5:00 PM (Simulated)',
    'Tomorrow, 9:00 AM - 12:00 PM (Simulated)',
    'Tomorrow, 2:00 PM - 5:00 PM (Simulated)',
    'Weekend Slot, 10:00 AM - 2:00 PM (Simulated)',
  ];

  static const List<String> _conditionOptions = [
    'Brand New / Sealed',
    'Good Condition',
    'Non-perishable',
  ];

  @override
  void initState() {
    super.initState();
    final titles = widget.selectedItemTitles.isEmpty
        ? ['Food packs']
        : widget.selectedItemTitles;

    _items = titles.map((title) {
      final info = _DonationItemCatalog.find(title);
      return DonationItemPledge(
        title: info.title,
        asset: info.asset,
        fallback: info.fallback,
        unit: info.unit,
        targetQuantity: info.quantity,
        quantity: info.defaultQuantity,
      );
    }).toList();

    for (final item in _items) {
      _quantityControllers[item.title] = TextEditingController(
        text: '${item.quantity}',
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _proceedToReview() {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one item.')),
      );
      return;
    }

    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter valid quantities (minimum 1) for all items.',
          ),
        ),
      );
      return;
    }

    for (final item in _items) {
      final text = _quantityControllers[item.title]?.text.trim() ?? '';
      final parsed = int.tryParse(text);
      if (parsed == null || parsed < 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter a valid quantity of at least 1 for ${item.title}.',
            ),
          ),
        );
        return;
      }
      item.quantity = parsed;
    }

    if (_fulfillment == DonationFulfillmentType.pickup &&
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a pickup address in Mannar.')),
      );
      return;
    }

    if (!_isAnonymous && _nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter donor name or choose anonymous.'),
        ),
      );
      return;
    }

    final rng = Random();
    final refNumber = 1000 + rng.nextInt(9000);
    final referenceId = 'DEMO-RL-2026-$refNumber';

    final pledge = DonationPledge(
      area: widget.area,
      reliefCentre: widget.reliefCentre,
      items: _items,
      fulfillmentType: _fulfillment,
      scheduledSlot: _selectedSlot,
      donorName: _isAnonymous
          ? 'Anonymous Donor (Identity Protected)'
          : (_nameController.text.trim().isEmpty
              ? 'Kind Donor'
              : _nameController.text.trim()),
      contactPhone: _phoneController.text.trim().isEmpty
          ? 'Protected'
          : _phoneController.text.trim(),
      pickupAddress: _fulfillment == DonationFulfillmentType.pickup
          ? _addressController.text.trim()
          : null,
      isAnonymous: _isAnonymous,
      specialNotes: _notesController.text.trim(),
      createdAt: DateTime.now(),
      referenceId: referenceId,
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Backend Unavailable)',
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationReviewScreen(pledge: pledge),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildReliefCentreCard(),
                            const SizedBox(height: 12),
                            _buildZeroChargesNotice(),
                            const SizedBox(height: 16),
                            const Text(
                              'Edit Items & Quantities',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final item in _items) ...[
                              _buildItemCard(item),
                              const SizedBox(height: 10),
                            ],
                            const SizedBox(height: 14),
                            _buildFulfillmentCard(),
                            const SizedBox(height: 14),
                            _buildDonorContactCard(),
                            const SizedBox(height: 14),
                            _buildNotesCard(),
                            const SizedBox(height: 18),
                            _buildProceedButton(),
                          ],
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
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Donation Details (Step 1 of 3)',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildReliefCentreCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFC7EBE6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100A6D78),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE2FAF7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: _teal,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.area,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _amberLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Demo Center',
                        style: TextStyle(
                          color: _amber,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.reliefCentre,
                  style: const TextStyle(
                    color: _secondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '2.4 km away • Relief Volunteers Active',
                  style: TextStyle(
                    color: _teal,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZeroChargesNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB5E8E0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.volunteer_activism_rounded, color: _teal, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '100% Free of Charges • Direct Humanitarian Relief Aid',
              style: TextStyle(
                color: _teal,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(DonationItemPledge item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2FAF7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  item.asset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    item.fallback,
                    color: _teal,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.targetQuantity,
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 76,
                        child: TextFormField(
                          controller: _quantityControllers[item.title],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(5),
                          ],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            hintText: '1',
                            filled: true,
                            fillColor: const Color(0xFFF7FDFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFBCEBE5)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFBCEBE5)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: _teal, width: 2),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Colors.redAccent),
                            ),
                            errorStyle: const TextStyle(
                              fontSize: 10,
                              height: 1.0,
                            ),
                          ),
                          onChanged: (val) {
                            final parsed = int.tryParse(val.trim());
                            if (parsed != null && parsed >= 1) {
                              item.quantity = parsed;
                            }
                          },
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Required';
                            }
                            final parsed = int.tryParse(val.trim());
                            if (parsed == null || parsed < 1) {
                              return 'Min 1';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.unit,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 18, color: Color(0xFFE9F5F3)),
          Row(
            children: [
              const Text(
                'Condition: ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _secondary,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _conditionOptions.map((opt) {
                    final isSel = item.condition == opt;
                    return ChoiceChip(
                      label: Text(opt),
                      selected: isSel,
                      onSelected: (_) => setState(() => item.condition = opt),
                      selectedColor: _mint,
                      labelStyle: TextStyle(
                        color: isSel ? _navy : _secondary,
                        fontWeight:
                            isSel ? FontWeight.w800 : FontWeight.w500,
                        fontSize: 11,
                      ),
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFulfillmentCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fulfillment & Handover',
            style: TextStyle(
              color: _navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Drop-off at Centre',
                  subtitle: 'Direct drop at Mannar Centre',
                  icon: Icons.storefront_rounded,
                  type: DonationFulfillmentType.dropOff,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Request Pick-up',
                  subtitle: 'Simulated Volunteer Pick-up',
                  icon: Icons.local_shipping_rounded,
                  type: DonationFulfillmentType.pickup,
                ),
              ),
            ],
          ),
          if (_fulfillment == DonationFulfillmentType.pickup) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: 'Pick-up Address (Simulated)',
                hintText: 'Enter your address or landmark in Mannar',
                prefixIcon: const Icon(Icons.home_rounded, color: _teal),
                filled: true,
                fillColor: const Color(0xFFF7FDFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Scheduled Handover Window (Demonstration):',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedSlot,
            items: _slots.map((s) {
              return DropdownMenuItem<String>(
                value: s,
                child: Text(
                  s,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _navy),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedSlot = val);
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.schedule_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fulfillmentOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required DonationFulfillmentType type,
  }) {
    final selected = _fulfillment == type;

    return Material(
      color: selected ? const Color(0xFFE3FAF7) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _fulfillment = type),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _teal : const Color(0xFFD6EAE7),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: selected ? _teal : _secondary, size: 24),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: selected ? _navy : _secondary,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDonorContactCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.security_rounded, color: _teal, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Donor Privacy & Sensitive Info',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Switch(
                value: _isAnonymous,
                activeThumbColor: _teal,
                onChanged: (val) => setState(() => _isAnonymous = val),
              ),
            ],
          ),
          Text(
            _isAnonymous
                ? 'Identity Protected: Your pledge is recorded anonymously to protect donor and beneficiary privacy.'
                : 'Pledge with public name:',
            style: const TextStyle(
              fontSize: 12,
              color: _secondary,
            ),
          ),
          if (!_isAnonymous) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Donor Name / Organization',
                prefixIcon: const Icon(Icons.person_rounded, color: _teal),
                filled: true,
                fillColor: const Color(0xFFF7FDFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            decoration: InputDecoration(
              labelText: 'Contact Number (Logistics coordination only)',
              prefixIcon: const Icon(Icons.phone_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Special Instructions / Handling Notes',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'e.g. Vegetarian food packs, fragile packaging, etc.',
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProceedButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF098F96),
            _teal,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220A6D78),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextButton(
        onPressed: _proceedToReview,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const Text(
          'Review Donation →',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}


// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================
// ============================================================================
// PHASE 2 - STEP 2: DONATION REVIEW SCREEN
// ============================================================================

class DonationReviewScreen extends StatelessWidget {
  const DonationReviewScreen({
    super.key,
    required this.pledge,
  });

  final DonationPledge pledge;

  void _submitPledge(BuildContext context) {
    // Instruction 10, 12, 13:
    // Backend API is not operational in this environment.
    // We explicitly stage the donation as "Not Submitted" to avoid false claims of server success.
    DemonstrationDonationStore.instance.addPledge(pledge);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationConfirmationScreen(pledge: pledge),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildNoticeBanner(),
                          const SizedBox(height: 12),
                          _buildReliefSummaryCard(),
                          const SizedBox(height: 12),
                          _buildItemsListCard(),
                          const SizedBox(height: 12),
                          _buildFulfillmentSummaryCard(),
                          const SizedBox(height: 12),
                          _buildDonorSummaryCard(),
                          const SizedBox(height: 12),
                          _buildZeroChargesCommitment(),
                          const SizedBox(height: 20),
                          _buildActionButtons(context),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Review Donation (Step 2 of 3)',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _amberLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _amber, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demonstration Workflow Notice',
                  style: TextStyle(
                    color: _amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Backend disaster relief servers are not yet integrated. Confirming will stage this pledge locally on your device.',
                  style: TextStyle(
                    color: Color(0xFF78350F),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReliefSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Target Relief Destination',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_city_rounded, color: _teal, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pledge.reliefCentre,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: Text(
              'Area: ${pledge.area} • Disaster Response Sector',
              style: const TextStyle(color: _secondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsListCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pledged Relief Goods',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${pledge.items.length} item types',
                style: const TextStyle(
                  color: _teal,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFE9F5F3)),
          for (final item in pledge.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2FAF7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset(
                      item.asset,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        item.fallback,
                        color: _teal,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Condition: ${item.condition}',
                          style: const TextStyle(
                            color: _secondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3FAF7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${item.quantity} ${item.unit}',
                      style: const TextStyle(
                        color: _teal,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFulfillmentSummaryCard() {
    final isPickup =
        pledge.fulfillmentType == DonationFulfillmentType.pickup;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Handover Details',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPickup
                    ? Icons.local_shipping_rounded
                    : Icons.storefront_rounded,
                color: _teal,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isPickup
                    ? 'Volunteer Pick-up (Simulated)'
                    : 'Drop-off at Relief Centre',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: Text(
              'Window: ${pledge.scheduledSlot}',
              style: const TextStyle(color: _secondary, fontSize: 12),
            ),
          ),
          if (isPickup && pledge.pickupAddress != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                'Address: ${pledge.pickupAddress}',
                style: const TextStyle(color: _secondary, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDonorSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Donor & Privacy Details',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  color: _teal, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pledge.donorName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: Text(
              pledge.isAnonymous
                  ? 'Identity status: Protected (Anonymous)'
                  : 'Contact: ${pledge.contactPhone}',
              style: const TextStyle(color: _secondary, fontSize: 12),
            ),
          ),
          if (pledge.specialNotes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                'Notes: ${pledge.specialNotes}',
                style: const TextStyle(
                  color: _secondary,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildZeroChargesCommitment() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded,
              color: _teal, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Zero-Charges Policy: 100% of donated goods reach affected communities. No financial transactions or platform charges.',
              style: TextStyle(
                color: _navy,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF098F96),
                _teal,
              ],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220A6D78),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: TextButton(
            onPressed: () => _submitPledge(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19),
              ),
            ),
            child: const Text(
              'Proceed with Demonstration Pledge →',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: _secondary,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Text(
            '← Edit Details',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}


// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

class DonationConfirmationScreen extends StatelessWidget {
  const DonationConfirmationScreen({
    super.key,
    required this.pledge,
  });

  final DonationPledge pledge;

  String _formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildStatusCard(),
                          const SizedBox(height: 14),
                          _buildReferenceCard(),
                          const SizedBox(height: 14),
                          _buildSummaryCard(),
                          const SizedBox(height: 14),
                          _buildTechnicalNoteCard(),
                          const SizedBox(height: 22),
                          _buildHomeButton(context),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Home',
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            icon: const Icon(Icons.close_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Center(
              child: Image.asset(
                'assets/images/rescuelink/rescuelink_logo.png',
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.health_and_safety_rounded,
                  color: _teal,
                  size: 30,
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120A6D78),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: _amberLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              color: _amber,
              size: 42,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _amberLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Text(
              'Status: Not Submitted',
              style: TextStyle(
                color: _amber,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Demonstration Only — Not Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'The RescueLink LK disaster relief server is not connected. This demonstration pledge has not been submitted, not saved to a server, not delivered, and not confirmed by relief dispatch.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Demonstration Reference',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _secondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Simulation',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            pledge.referenceId,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: _navy,
              letterSpacing: 0.5,
            ),
          ),
          const Divider(height: 18, color: Color(0xFFE9F5F3)),
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  color: _teal, size: 18),
              const SizedBox(width: 8),
              Text(
                _formatDate(pledge.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pledged Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Destination: ${pledge.reliefCentre}',
            style: const TextStyle(fontSize: 13, color: _secondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Handover: ${pledge.fulfillmentType == DonationFulfillmentType.dropOff ? "Drop-off at Centre" : "Volunteer Pick-up"} (${pledge.scheduledSlot})',
            style: const TextStyle(fontSize: 13, color: _secondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Donor: ${pledge.donorName}',
            style: const TextStyle(fontSize: 13, color: _secondary),
          ),
          const SizedBox(height: 2),
          const Text(
            'Submission Status: Not Submitted (Offline Demo)',
            style: TextStyle(
              fontSize: 13,
              color: _amber,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Delivery Status: Not Delivered (Demo Only)',
            style: TextStyle(
              fontSize: 13,
              color: _amber,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Divider(height: 16, color: Color(0xFFE9F5F3)),
          for (final item in pledge.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '• ${item.title}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${item.quantity} ${item.unit}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _teal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTechnicalNoteCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCCFBF1)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.developer_mode_rounded, color: _teal, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Backend Integration Roadmap',
                  style: TextStyle(
                    color: _teal,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Once the backend relief manifest API endpoints are online, this workflow will POST the pledge to the server and display a verified submission ID.',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeButton(BuildContext context) {
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF098F96),
                _teal,
              ],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220A6D78),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19),
              ),
            ),
            child: const Text(
              'Back to Donor Home',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => MyDonationsScreen(area: pledge.area),
              ),
            );
          },
          style: TextButton.styleFrom(
            foregroundColor: _teal,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'View in My Donations',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}


// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

class SupplyCategory {
  const SupplyCategory({
    required this.name,
    required this.defaultItemName,
    required this.asset,
    required this.fallback,
    required this.defaultUnit,
    required this.examples,
  });

  final String name;
  final String defaultItemName;
  final String asset;
  final IconData fallback;
  final String defaultUnit;
  final String examples;
}

class OfferSuppliesScreen extends StatefulWidget {
  const OfferSuppliesScreen({
    super.key,
    this.area = 'Mannar',
    this.onNotifications,
    this.onDonations,
    this.onProfile,
  });

  final String area;
  final VoidCallback? onNotifications;
  final VoidCallback? onDonations;
  final VoidCallback? onProfile;

  @override
  State<OfferSuppliesScreen> createState() => _OfferSuppliesScreenState();
}

class _OfferSuppliesScreenState extends State<OfferSuppliesScreen> {
  static const List<SupplyCategory> _categories = [
    SupplyCategory(
      name: 'Food & Rations',
      defaultItemName: 'Food packs',
      asset: 'assets/images/food_packs.png',
      fallback: Icons.inventory_2_outlined,
      defaultUnit: 'packs',
      examples: 'Rice, dhal, canned fish, biscuits, dry rations',
    ),
    SupplyCategory(
      name: 'Drinking Water',
      defaultItemName: 'Drinking water',
      asset: 'assets/images/water_bottles.png',
      fallback: Icons.water_drop_outlined,
      defaultUnit: 'bottles',
      examples: 'Bottled water (1L, 5L), purification tablets',
    ),
    SupplyCategory(
      name: 'Clothing & Apparel',
      defaultItemName: 'Clothing Supplies',
      asset: 'assets/images/clothing_supplies.png',
      fallback: Icons.checkroom,
      defaultUnit: 'sets',
      examples: 'Clean clothes, rainwear, footwear, sarongs',
    ),
    SupplyCategory(
      name: 'Medical Supplies',
      defaultItemName: 'First Aid Kits & Medical Supplies',
      asset: 'assets/images/health_equipment.png',
      fallback: Icons.medical_services_outlined,
      defaultUnit: 'kits',
      examples: 'Bandages, antiseptic, paracetamol, ORS packets',
    ),
    SupplyCategory(
      name: 'Hygiene & Sanitation',
      defaultItemName: 'Hygiene Equipment',
      asset: 'assets/images/hygiene_equipment.png',
      fallback: Icons.soap_outlined,
      defaultUnit: 'kits',
      examples: 'Soap, toothbrushes, sanitary napkins, disinfectants',
    ),
    SupplyCategory(
      name: 'Sleeping & Bedding',
      defaultItemName: 'Sleeping Supplies',
      asset: 'assets/images/sleeping_supplies.png',
      fallback: Icons.bed_outlined,
      defaultUnit: 'sets',
      examples: 'Mats, blankets, bedsheets, mosquito nets',
    ),
    SupplyCategory(
      name: 'Baby Care',
      defaultItemName: 'Baby Care Supplies',
      asset: 'assets/images/baby_care_supplies.png',
      fallback: Icons.child_care,
      defaultUnit: 'packs',
      examples: 'Infant milk formula, diapers, baby wipes, baby clothes',
    ),
  ];

  static const List<String> _conditionOptions = [
    'Brand New / Sealed',
    'Good Condition',
    'Gently Used',
    'Refurbished',
  ];

  static const List<String> _unitOptions = [
    'packs',
    'bottles',
    'sets',
    'kits',
    'boxes',
    'items',
    'kg',
  ];

  static const List<String> _reliefCentres = [
    'Mannar Relief Centre (Demonstration Centre)',
    'Vavuniya Central Relief Hub (Proposed)',
    'Jaffna Regional Depot (Proposed)',
  ];

  static const List<String> _handoverSlots = [
    'Today • 02:00 PM - 04:00 PM (Simulated)',
    'Today • 04:00 PM - 06:00 PM (Simulated)',
    'Tomorrow • 09:00 AM - 12:00 PM (Simulated)',
    'Tomorrow • 02:00 PM - 05:00 PM (Simulated)',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late SupplyCategory _selectedCategory;
  late final TextEditingController _itemNameController;
  late final TextEditingController _quantityController;
  late String _selectedUnit;
  String _selectedCondition = 'Brand New / Sealed';

  DonationFulfillmentType _fulfillment = DonationFulfillmentType.dropOff;
  late final TextEditingController _addressController;
  late String _selectedCentre;
  late String _selectedSlot;

  bool _isAnonymous = true;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.first;
    _selectedUnit = _selectedCategory.defaultUnit;
    _itemNameController =
        TextEditingController(text: _selectedCategory.defaultItemName);
    _quantityController = TextEditingController(text: '10');
    _addressController =
        TextEditingController(text: 'Main Street, ${widget.area}');
    _selectedCentre = _reliefCentres.first;
    _selectedSlot = _handoverSlots.first;
    _nameController = TextEditingController(text: 'Anonymous Donor');
    _phoneController = TextEditingController(text: '+94 77 123 4567');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _quantityController.dispose();
    _addressController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onCategorySelected(SupplyCategory category) {
    setState(() {
      _selectedCategory = category;
      final currentText = _itemNameController.text.trim();
      final isPreviousDefault =
          _categories.any((c) => c.defaultItemName == currentText);
      if (currentText.isEmpty || isPreviousDefault) {
        _itemNameController.text = category.defaultItemName;
      }
      _selectedUnit = category.defaultUnit;
    });
  }

  void _proceedToReview() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content:
                Text('Please correct the highlighted fields before proceeding.'),
            backgroundColor: Color(0xFFC53030),
          ),
        );
      return;
    }

    if (_fulfillment == DonationFulfillmentType.pickup &&
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Please enter a pickup address in ${widget.area}.'),
            backgroundColor: const Color(0xFFC53030),
          ),
        );
      return;
    }

    final parsedQuantity = int.tryParse(_quantityController.text.trim()) ?? 1;

    final itemPledge = DonationItemPledge(
      title: _itemNameController.text.trim(),
      asset: _selectedCategory.asset,
      fallback: _selectedCategory.fallback,
      unit: _selectedUnit,
      targetQuantity: 'Donor Offered Supply',
      quantity: parsedQuantity,
      condition: _selectedCondition,
    );

    final randomIdSuffix = (1000 + Random().nextInt(9000)).toString();

    final pledge = DonationPledge(
      area: widget.area,
      reliefCentre: _selectedCentre,
      items: [itemPledge],
      fulfillmentType: _fulfillment,
      scheduledSlot: _selectedSlot,
      donorName: _isAnonymous
          ? 'Anonymous Donor'
          : (_nameController.text.trim().isEmpty
              ? 'Anonymous Donor'
              : _nameController.text.trim()),
      contactPhone: _phoneController.text.trim(),
      pickupAddress: _fulfillment == DonationFulfillmentType.pickup
          ? _addressController.text.trim()
          : null,
      isAnonymous: _isAnonymous,
      specialNotes: _notesController.text.trim(),
      createdAt: DateTime.now(),
      referenceId: 'DEMO-OFFER-2026-$randomIdSuffix',
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Offline Demo)',
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationReviewScreen(pledge: pledge),
      ),
    );
  }

  void _openDonations() {
    if (widget.onDonations != null) {
      widget.onDonations!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MyDonationsScreen(
          area: widget.area,
          onNotifications: widget.onNotifications,
          onProfile: widget.onProfile,
        ),
      ),
    );
  }

  void _openProfile() {
    if (widget.onProfile != null) {
      widget.onProfile!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonorProfileScreen(
          area: widget.area,
          onNotifications: widget.onNotifications,
          onDonations: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildNoticeBanner(),
                            const SizedBox(height: 14),
                            _buildCategorySelectorCard(),
                            const SizedBox(height: 14),
                            _buildItemDetailsCard(),
                            const SizedBox(height: 14),
                            _buildFulfillmentCard(),
                            const SizedBox(height: 14),
                            _buildPrivacyCard(),
                            const SizedBox(height: 14),
                            _buildNotesCard(),
                            const SizedBox(height: 14),
                            _buildZeroChargesCommitment(),
                            const SizedBox(height: 20),
                            _buildProceedButton(),
                          ],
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
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Offer Supplies (Step 1 of 3)',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _amberLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _amber, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Offer Supplies Demonstration',
                  style: TextStyle(
                    color: _amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Relief centres, pickup slots, and volunteers are proposed for demonstration. No physical dispatch is scheduled.',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelectorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '1. Choose Donation Category',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select the type of supplies you would like to offer:',
            style: TextStyle(color: _secondary, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((cat) {
              final isSelected = cat.name == _selectedCategory.name;
              return Material(
                color: isSelected ? const Color(0xFFE2FAF7) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _onCategorySelected(cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? _teal : const Color(0xFFD6EAE7),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          cat.asset,
                          width: 26,
                          height: 26,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            cat.fallback,
                            size: 20,
                            color: isSelected ? _teal : _secondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? _navy : _secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildItemDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '2. Item Details & Quantity',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _itemNameController,
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              labelText: 'Item Name / Description *',
              hintText: 'e.g. Canned Fish, Rice (5kg), Cotton T-shirts',
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _teal, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter an item name';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(5),
                  ],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Quantity *',
                    hintText: '1',
                    filled: true,
                    fillColor: const Color(0xFFF7FDFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _teal, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.redAccent),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Required';
                    }
                    final parsed = int.tryParse(val.trim());
                    if (parsed == null || parsed < 1) {
                      return 'Min 1';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedUnit,
                  items: _unitOptions.map((unit) {
                    return DropdownMenuItem<String>(
                      value: unit,
                      child: Text(
                        unit,
                        style: const TextStyle(fontSize: 14, color: _navy),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedUnit = val);
                  },
                  decoration: InputDecoration(
                    labelText: 'Unit',
                    filled: true,
                    fillColor: const Color(0xFFF7FDFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Item Condition:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: _conditionOptions.map((opt) {
              final isSel = _selectedCondition == opt;
              return ChoiceChip(
                label: Text(opt),
                selected: isSel,
                onSelected: (_) => setState(() => _selectedCondition = opt),
                selectedColor: _mint,
                labelStyle: TextStyle(
                  color: isSel ? _navy : _secondary,
                  fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                  fontSize: 12,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFulfillmentCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '3. Proposed Handover & Relief Hub',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Drop-off at Centre',
                  subtitle: 'Direct drop at local hub',
                  icon: Icons.storefront_rounded,
                  type: DonationFulfillmentType.dropOff,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Request Pick-up',
                  subtitle: 'Simulated Volunteer Pick-up',
                  icon: Icons.local_shipping_rounded,
                  type: DonationFulfillmentType.pickup,
                ),
              ),
            ],
          ),
          if (_fulfillment == DonationFulfillmentType.pickup) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: 'Pick-up Address (Simulated) *',
                hintText: 'Enter your address or landmark in ${widget.area}',
                prefixIcon: const Icon(Icons.home_rounded, color: _teal),
                filled: true,
                fillColor: const Color(0xFFF7FDFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              validator: (val) {
                if (_fulfillment == DonationFulfillmentType.pickup &&
                    (val == null || val.trim().isEmpty)) {
                  return 'Pickup address is required';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Target Relief Hub (Demonstration):',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedCentre,
            items: _reliefCentres.map((centre) {
              return DropdownMenuItem<String>(
                value: centre,
                child: Text(
                  centre,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _navy),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedCentre = val);
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.location_on_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Proposed Handover Slot:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedSlot,
            items: _handoverSlots.map((slot) {
              return DropdownMenuItem<String>(
                value: slot,
                child: Text(
                  slot,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _navy),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedSlot = val);
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.schedule_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fulfillmentOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required DonationFulfillmentType type,
  }) {
    final selected = _fulfillment == type;

    return Material(
      color: selected ? const Color(0xFFE3FAF7) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _fulfillment = type),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _teal : const Color(0xFFD6EAE7),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: selected ? _teal : _secondary, size: 24),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: selected ? _navy : _secondary,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.security_rounded, color: _teal, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Donor Privacy & Protection',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Switch(
                value: _isAnonymous,
                activeThumbColor: _teal,
                onChanged: (val) => setState(() => _isAnonymous = val),
              ),
            ],
          ),
          Text(
            _isAnonymous
                ? 'Identity Protected: Your offer will be recorded anonymously without public personal details.'
                : 'Supply offer with named credit:',
            style: const TextStyle(fontSize: 12, color: _secondary),
          ),
          if (!_isAnonymous) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Donor Name / Group Name',
                prefixIcon: const Icon(Icons.person_rounded, color: _teal),
                filled: true,
                fillColor: const Color(0xFFF7FDFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            decoration: InputDecoration(
              labelText: 'Contact Number (Logistics coordination only)',
              prefixIcon: const Icon(Icons.phone_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Special Instructions / Handling Notes (Optional)',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(
              hintText:
                  'e.g. Expiry date: Dec 2027, packed in sealed cartons, requires cool dry storage',
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZeroChargesCommitment() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF7F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, color: _teal, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Zero-Charges Policy: 100% of donated goods reach affected communities. No financial transactions or platform charges.',
              style: TextStyle(
                color: _navy,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProceedButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF098F96),
            _teal,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220A6D78),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextButton(
        onPressed: _proceedToReview,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const Text(
          'Review Supply Offer →',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return ColoredBox(
      color: _background,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0C0A6D78),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: Row(
                  children: [
                    _navItem(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      selected: false,
                      onTap: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                    ),
                    _navItem(
                      label: 'Donations',
                      icon: Icons.inventory_2_outlined,
                      selected: false,
                      onTap: _openDonations,
                    ),
                    _navItem(
                      label: 'Profile',
                      icon: Icons.person_outline_rounded,
                      selected: false,
                      onTap: _openProfile,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? _teal : _secondary;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 28, color: color),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

class MyDonationsScreen extends StatefulWidget {
  const MyDonationsScreen({
    super.key,
    this.area = 'Mannar',
    this.onNotifications,
    this.onOfferSupplies,
    this.onProfile,
    this.customPledges,
  });

  final String area;
  final VoidCallback? onNotifications;
  final VoidCallback? onOfferSupplies;
  final VoidCallback? onProfile;
  final List<DonationPledge>? customPledges;

  @override
  State<MyDonationsScreen> createState() => _MyDonationsScreenState();
}

class _MyDonationsScreenState extends State<MyDonationsScreen> {
  List<DonationPledge> get _pledges =>
      widget.customPledges ?? DemonstrationDonationStore.instance.pledges;

  String _formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  void _openOfferSupplies() {
    if (widget.onOfferSupplies != null) {
      widget.onOfferSupplies!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => OfferSuppliesScreen(
          area: widget.area,
          onNotifications: widget.onNotifications,
          onProfile: widget.onProfile,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _openBrowseNeeds() {
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _viewDetails(DonationPledge pledge) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationConfirmationScreen(pledge: pledge),
      ),
    );
  }

  void _openProfile() {
    if (widget.onProfile != null) {
      widget.onProfile!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonorProfileScreen(
          area: widget.area,
          onNotifications: widget.onNotifications,
          onDonations: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pledges = _pledges;

    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: pledges.isEmpty
                        ? _buildEmptyState()
                        : _buildRecordsList(pledges),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'My Donations',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (_pledges.isNotEmpty && widget.customPledges == null)
            IconButton(
              tooltip: 'Clear session drafts',
              onPressed: () {
                setState(() {
                  DemonstrationDonationStore.instance.clear();
                });
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Demonstration session drafts cleared.'),
                    ),
                  );
              },
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: _teal, size: 24),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE1F1F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x120A6D78),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE2FAF7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: _teal,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No Donation Records Yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You haven\'t pledged any donations or offered supplies during this session.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _amberLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: _amber, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Offline Demonstration Mode: RescueLink LK currently operates in offline demo mode. Pledges made in this session are staged locally as drafts and clearly marked as "Not Submitted".',
                          style: TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 11.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF098F96),
                        _teal,
                      ],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x200A6D78),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextButton(
                    onPressed: _openBrowseNeeds,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Browse Nearby Needs',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _openOfferSupplies,
                  style: TextButton.styleFrom(
                    foregroundColor: _teal,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volunteer_activism_outlined, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Offer Supplies →',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordsList(List<DonationPledge> pledges) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _amberLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: _amber, size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Demonstration Records (Session Only)',
                        style: TextStyle(
                          color: _amber,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'These drafts were created during this session. Backend disaster relief servers are offline; pledges are Not Submitted and Not Delivered.',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final pledge in pledges) ...[
            _buildDonationCard(pledge),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _teal, width: 1.5),
              color: Colors.white,
            ),
            child: TextButton(
              onPressed: _openOfferSupplies,
              style: TextButton.styleFrom(
                foregroundColor: _teal,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Offer More Supplies',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonationCard(DonationPledge pledge) {
    final isPickup = pledge.fulfillmentType == DonationFulfillmentType.pickup;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E0A6D78),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  pledge.referenceId,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: _navy,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _amberLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: const Text(
                  'Status: Not Submitted',
                  style: TextStyle(
                    color: _amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  color: _teal, size: 16),
              const SizedBox(width: 6),
              Text(
                _formatDate(pledge.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: _secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  color: _teal, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  pledge.reliefCentre,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: _secondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isPickup
                    ? Icons.local_shipping_outlined
                    : Icons.storefront_outlined,
                color: _teal,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${isPickup ? "Volunteer Pick-up" : "Drop-off at Centre"} • ${pledge.scheduledSlot}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: _secondary),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: Color(0xFFE9F5F3)),
          for (final item in pledge.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '• ${item.title} (${item.condition})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
                  ),
                  Text(
                    '${item.quantity} ${item.unit}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _teal,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (pledge.specialNotes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${pledge.specialNotes}',
              style: const TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: _secondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Submission Status: Not Submitted (Offline Demo) • Delivery: Not Delivered',
              style: TextStyle(
                fontSize: 11,
                color: _amber,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _viewDetails(pledge),
              style: TextButton.styleFrom(
                foregroundColor: _teal,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Demo Confirmation',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return ColoredBox(
      color: _background,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0C0A6D78),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: Row(
                  children: [
                    _navItem(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      selected: false,
                      onTap: _openBrowseNeeds,
                    ),
                    _navItem(
                      label: 'Donations',
                      icon: Icons.inventory_2_outlined,
                      selected: true,
                      onTap: () {},
                    ),
                    _navItem(
                      label: 'Profile',
                      icon: Icons.person_outline_rounded,
                      selected: false,
                      onTap: _openProfile,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? _teal : _secondary;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 28, color: color),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

class DonorProfileData {
  DonorProfileData({
    required this.displayName,
    required this.contactPhone,
    required this.email,
    required this.preferredLanguage,
    required this.district,
    this.isAuthenticated = false,
  });

  String displayName;
  String contactPhone;
  String email;
  String preferredLanguage;
  String district;
  bool isAuthenticated;

  static final DonorProfileData current = DonorProfileData(
    displayName: 'Anonymous Donor',
    contactPhone: '+94 77 123 4567',
    email: '',
    preferredLanguage: 'English',
    district: 'Mannar',
    isAuthenticated: false,
  );

  static void resetForTesting() {
    current.displayName = 'Anonymous Donor';
    current.contactPhone = '+94 77 123 4567';
    current.email = '';
    current.preferredLanguage = 'English';
    current.district = 'Mannar';
    current.isAuthenticated = false;
  }
}

class DonorProfileScreen extends StatefulWidget {
  const DonorProfileScreen({
    super.key,
    this.area = 'Mannar',
    this.onNotifications,
    this.onDonations,
  });

  final String area;
  final VoidCallback? onNotifications;
  final VoidCallback? onDonations;

  @override
  State<DonorProfileScreen> createState() => _DonorProfileScreenState();
}

class _DonorProfileScreenState extends State<DonorProfileScreen> {
  void _openEditProfile() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const EditDonorProfileScreen(),
          ),
        )
        .then((_) => setState(() {}));
  }

  void _openAuthDialog() {
    showDialog(
      context: context,
      builder: (context) => const DonorAuthDialog(),
    );
  }

  void _openHome() {
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _openDonations() {
    if (widget.onDonations != null) {
      widget.onDonations!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MyDonationsScreen(
          area: widget.area,
          onNotifications: widget.onNotifications,
          onProfile: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = DonorProfileData.current;

    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildIdentityCard(profile),
                          const SizedBox(height: 14),
                          _buildDetailsCard(profile),
                          const SizedBox(height: 14),
                          _buildAuthCard(),
                          const SizedBox(height: 14),
                          _buildPrivacyCard(),
                          const SizedBox(height: 20),
                          _buildEditButton(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Donor Profile',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildIdentityCard(DonorProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120A6D78),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Color(0xFFE2FAF7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: _teal,
              size: 46,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _amberLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, color: _amber, size: 16),
                SizedBox(width: 6),
                Text(
                  'Demo Profile – Not Signed In',
                  style: TextStyle(
                    color: _amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Humanitarian Relief Contributor',
            style: TextStyle(
              color: _secondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(DonorProfileData profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Donor Information',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton.icon(
                onPressed: _openEditProfile,
                icon: const Icon(Icons.edit_outlined, size: 16, color: _teal),
                label: const Text(
                  'Edit',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _teal,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: Color(0xFFE9F5F3)),
          _buildInfoRow(
            icon: Icons.phone_outlined,
            label: 'Contact Number',
            value: profile.contactPhone,
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email Address',
            value: profile.email.isEmpty ? 'Not Provided (Optional)' : profile.email,
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            icon: Icons.language_rounded,
            label: 'Preferred Language',
            value: profile.preferredLanguage,
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location / District',
            value: profile.district,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _secondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account & Cloud Sync',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _amberLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: _amber, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Authentication Service Offline',
                        style: TextStyle(
                          color: _amber,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Signing in with a verified account is currently unavailable because the backend authentication service is not connected. All donor workflows remain 100% free and open without signing in.',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _openAuthDialog,
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text(
              'Sign In / Register →',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _teal,
              side: const BorderSide(color: _teal, width: 1.5),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCCFBF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.security_rounded, color: _teal, size: 22),
              SizedBox(width: 8),
              Text(
                'Donor Privacy & Protection',
                style: TextStyle(
                  color: _navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '• Identity Protected: Donations and supply offers can be placed anonymously. Personal contact numbers are used strictly for local volunteer handover coordination.',
            style: TextStyle(color: _secondary, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Zero-Charges Commitment: RescueLink LK is completely free for all humanitarian donors. No monetary transactions or fees are ever requested.',
            style: TextStyle(color: _secondary, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Demonstration State: In this build, profile data is kept in device memory for this session and is not sent to external unverified servers.',
            style: TextStyle(color: _secondary, fontSize: 12, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildEditButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF098F96),
            _teal,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220A6D78),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextButton(
        onPressed: _openEditProfile,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const Text(
          'Edit Profile Information',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return ColoredBox(
      color: _background,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0C0A6D78),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: Row(
                  children: [
                    _navItem(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      selected: false,
                      onTap: _openHome,
                    ),
                    _navItem(
                      label: 'Donations',
                      icon: Icons.inventory_2_outlined,
                      selected: false,
                      onTap: _openDonations,
                    ),
                    _navItem(
                      label: 'Profile',
                      icon: Icons.person_rounded,
                      selected: true,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? _teal : _secondary;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 28, color: color),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PHASE 4A: EDIT DONOR PROFILE SCREEN
// ============================================================================

class EditDonorProfileScreen extends StatefulWidget {
  const EditDonorProfileScreen({super.key});

  @override
  State<EditDonorProfileScreen> createState() => _EditDonorProfileScreenState();
}

class _EditDonorProfileScreenState extends State<EditDonorProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late String _selectedLanguage;
  late String _selectedDistrict;

  static const List<String> _languages = [
    'English',
    'Sinhala (à·ƒà·’à¶‚à·„à¶½)',
    'Tamil (à®¤à®®à®¿à®´à¯)',
  ];

  static const List<String> _districts = [
    'Mannar',
    'Colombo',
    'Gampaha',
    'Kandy',
    'Galle',
    'Jaffna',
    'Vavuniya',
    'Batticaloa',
    'Trincomalee',
    'Anuradhapura',
    'Kurunegala',
    'Ratnapura',
    'Badulla',
    'Matara',
    'Kalutara',
  ];

  @override
  void initState() {
    super.initState();
    final profile = DonorProfileData.current;
    _nameController = TextEditingController(text: profile.displayName);
    _phoneController = TextEditingController(text: profile.contactPhone);
    _emailController = TextEditingController(text: profile.email);
    _selectedLanguage = _languages.contains(profile.preferredLanguage)
        ? profile.preferredLanguage
        : _languages.first;
    _selectedDistrict = _districts.contains(profile.district)
        ? profile.district
        : _districts.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please correct the highlighted fields before saving.'),
            backgroundColor: Color(0xFFC53030),
          ),
        );
      return;
    }

    setState(() {
      DonorProfileData.current.displayName = _nameController.text.trim();
      DonorProfileData.current.contactPhone = _phoneController.text.trim();
      DonorProfileData.current.email = _emailController.text.trim();
      DonorProfileData.current.preferredLanguage = _selectedLanguage;
      DonorProfileData.current.district = _selectedDistrict;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Profile updated for this session (Demonstration Mode — Not Saved to Cloud).',
          ),
          backgroundColor: _teal,
        ),
      );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildNoticeBanner(),
                            const SizedBox(height: 14),
                            _buildFieldsCard(),
                            const SizedBox(height: 14),
                            _buildPreferencesCard(),
                            const SizedBox(height: 20),
                            _buildSaveButton(),
                          ],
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
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _navy, size: 26),
          ),
          Expanded(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rescuelink/rescuelink_logo.png',
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Edit Donor Profile',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _amberLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _amber, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demonstration Mode Notice: Changes made here are saved in local device memory for this session only. Cloud database synchronization is not active.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Personal Information',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nameController,
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              labelText: 'Display Name *',
              hintText: 'e.g. Priyantha Silva, Anonymous Donor',
              prefixIcon: const Icon(Icons.person_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().length < 2) {
                return 'Please enter a valid display name (min 2 characters)';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              labelText: 'Contact Number *',
              hintText: 'e.g. +94 77 123 4567',
              prefixIcon: const Icon(Icons.phone_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().length < 7) {
                return 'Please enter a valid contact number';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              labelText: 'Email Address (Optional)',
              hintText: 'e.g. donor@rescuelink.lk',
              prefixIcon: const Icon(Icons.mail_outline_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            validator: (val) {
              if (val != null &&
                  val.trim().isNotEmpty &&
                  (!val.contains('@') || !val.contains('.'))) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1F1F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Language & Location',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedLanguage,
            items: _languages.map((lang) {
              return DropdownMenuItem<String>(
                value: lang,
                child: Text(
                  lang,
                  style: const TextStyle(fontSize: 14, color: _navy),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedLanguage = val);
            },
            decoration: InputDecoration(
              labelText: 'Preferred Language',
              prefixIcon: const Icon(Icons.language_rounded, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedDistrict,
            items: _districts.map((dist) {
              return DropdownMenuItem<String>(
                value: dist,
                child: Text(
                  dist,
                  style: const TextStyle(fontSize: 14, color: _navy),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedDistrict = val);
            },
            decoration: InputDecoration(
              labelText: 'General Location / District',
              prefixIcon: const Icon(Icons.location_on_outlined, color: _teal),
              filled: true,
              fillColor: const Color(0xFFF7FDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF098F96),
            _teal,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220A6D78),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextButton(
        onPressed: _saveProfile,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const Text(
          'Save Profile Changes',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PHASE 4A: AUTHENTICATION DIALOG (UNCONNECTED NOTICE)
// ============================================================================

class DonorAuthDialog extends StatefulWidget {
  const DonorAuthDialog({super.key});

  @override
  State<DonorAuthDialog> createState() => _DonorAuthDialogState();
}

class _DonorAuthDialogState extends State<DonorAuthDialog> {
  bool _isSignIn = true;

  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onAttemptAuth() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Authentication service is offline. No fake tokens or sessions were generated.',
          ),
          backgroundColor: _amber,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 450),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isSignIn ? 'Donor Sign In' : 'Donor Registration',
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: _secondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _amberLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.cloud_off_rounded, color: _amber, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Authentication service is not connected. User registration and token issuance are disabled. All humanitarian donor features remain accessible in demo mode.',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Sign In')),
                      selected: _isSignIn,
                      onSelected: (val) => setState(() => _isSignIn = true),
                      selectedColor: _mint,
                      labelStyle: TextStyle(
                        color: _isSignIn ? _navy : _secondary,
                        fontWeight: _isSignIn ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Register')),
                      selected: !_isSignIn,
                      onSelected: (val) => setState(() => _isSignIn = false),
                      selectedColor: _mint,
                      labelStyle: TextStyle(
                        color: !_isSignIn ? _navy : _secondary,
                        fontWeight: !_isSignIn ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _idController,
                decoration: InputDecoration(
                  labelText: _isSignIn ? 'Mobile or Email' : 'Mobile Number',
                  prefixIcon: const Icon(Icons.person_outline_rounded, color: _teal),
                  filled: true,
                  fillColor: const Color(0xFFF7FDFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, color: _teal),
                  filled: true,
                  fillColor: const Color(0xFFF7FDFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFBCEBE5)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _onAttemptAuth,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _isSignIn ? 'Sign In (Disabled in Demo)' : 'Register (Disabled in Demo)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: _secondary,
                  minimumSize: const Size.fromHeight(40),
                ),
                child: const Text('Continue in Demo Mode (No Sign-In Required)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
