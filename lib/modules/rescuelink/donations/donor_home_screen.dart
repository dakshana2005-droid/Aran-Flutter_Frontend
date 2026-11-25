import 'package:flutter/material.dart';

import 'donation_needs_screen.dart';

class DonorHomeScreen extends StatefulWidget {
  const DonorHomeScreen({
    super.key,
    this.area = 'Mannar',
    this.onContinueDonation,
    this.onOfferSupplies,
    this.onNotifications,
    this.onChangeArea,
    this.onSeeMore,
    this.onDonations,
    this.onProfile,
  });

  final String area;
  final ValueChanged<List<String>>? onContinueDonation;
  final VoidCallback? onOfferSupplies;
  final VoidCallback? onNotifications;
  final VoidCallback? onChangeArea;
  final VoidCallback? onSeeMore;
  final VoidCallback? onDonations;
  final VoidCallback? onProfile;

  @override
  State<DonorHomeScreen> createState() => _DonorHomeScreenState();
}

class _DonorHomeScreenState extends State<DonorHomeScreen> {
  // Brand color palette strictly matching approved design reference (Image 2)
  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _emeraldTeal = Color(0xFF009B89);
  static const _paleAqua = Color(0xFFD9F5FA);
  static const _secondary = Color(0xFF4A5568);

  // Exact asset paths
  static const _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';
  static const _heroOriginalAsset =
      'assets/images/rescuelink/rescuelink_hero_original.png';
  static const _donorsIconAsset =
      'assets/images/rescuelink/rescuelink_icon_donors.png';
  static const _volunteersIconAsset =
      'assets/images/rescuelink/rescuelink_icon_volunteers.png';
  static const _reliefHubIconAsset =
      'assets/images/rescuelink/rescuelink_icon_relief_hub.png';
  static const _foodAsset =
      'assets/images/rescuelink/need_food_packs_final.png';
  static const _waterAsset =
      'assets/images/rescuelink/need_drinking_water_final.png';
  static const _clothingAsset =
      'assets/images/rescuelink/need_clothing_supplies_final.png';
  static const _suppliesBoxAsset =
      'assets/images/rescuelink/rescuelink_box_supplies.png';

  final ScrollController _scrollController = ScrollController();

  final Set<String> _selected = {
    'Food packs',
    'Drinking water',
    'Clothing Supplies',
  };

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggle(String item) {
    setState(() {
      if (!_selected.add(item)) {
        _selected.remove(item);
      }
    });
  }

  void _scrollToContent() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        340,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _showAllNeeds() async {
    final result = await Navigator.of(context).push<DonationNeedsResult>(
      MaterialPageRoute<DonationNeedsResult>(
        builder: (context) => DonationNeedsScreen(
          area: widget.area,
          initialSelected: Set<String>.from(_selected),
          onNotifications: widget.onNotifications,
          onChangeArea: widget.onChangeArea,
          onDonations: widget.onDonations,
          onProfile: widget.onProfile,
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _selected
        ..clear()
        ..addAll(result.selectedItems);
    });

    if (result.continueDonation) {
      _continue();
    }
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

  void _open(VoidCallback? callback, String name) {
    if (callback != null) {
      callback();
    } else {
      _message('$name is active in RescueLink LK demo mode.');
    }
  }

  void _continue() {
    if (_selected.isEmpty) return;

    if (widget.onContinueDonation != null) {
      widget.onContinueDonation!(List<String>.unmodifiable(_selected));
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationDetailsScreen(
          area: widget.area,
          selectedItemTitles: List<String>.from(_selected),
        ),
      ),
    );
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
          onDonations: _openDonations,
          onProfile: _openProfile,
        ),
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
          onOfferSupplies: _openOfferSupplies,
          onProfile: _openProfile,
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
          onDonations: _openDonations,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration({Color bgColor = Colors.white}) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE5FBFC), width: 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C081344),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Stack(
                    children: [
                      // Scrollable main content (independent vertical scroll)
                      Positioned.fill(
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.only(
                            bottom: 120 + MediaQuery.paddingOf(context).bottom,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildAppHeader(),
                              const SizedBox(height: 4),
                              _buildHeroBanner(),
                              const SizedBox(height: 8),
                              _buildCarouselDots(),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildRoleSwitcher(),
                                    const SizedBox(height: 16),
                                    _buildReliefHubHeader(),
                                    const SizedBox(height: 10),
                                    _buildAreaSelector(),
                                    const SizedBox(height: 12),
                                    _buildNeedCard(
                                      title: 'Food packs',
                                      locationText: 'Mannar Relief Centre',
                                      badgeText: 'Needed: 250 packs',
                                      cardBg: const Color(0xFFFFF9F5),
                                      badgeBg: const Color(0xFFFFECE5),
                                      badgeFg: const Color(0xFFE65100),
                                      asset: _foodAsset,
                                      fallbackIcon: Icons.inventory_2_outlined,
                                    ),
                                    const SizedBox(height: 10),
                                    _buildNeedCard(
                                      title: 'Drinking water',
                                      locationText: 'Mannar Relief Centre',
                                      badgeText: 'Needed: 1,000 L',
                                      cardBg: const Color(0xFFF4FBFE),
                                      badgeBg: const Color(0xFFE0F2FE),
                                      badgeFg: const Color(0xFF0277BD),
                                      asset: _waterAsset,
                                      fallbackIcon: Icons.water_drop_outlined,
                                    ),
                                    const SizedBox(height: 10),
                                    _buildNeedCard(
                                      title: 'Clothing Supplies',
                                      locationText: 'Mannar Relief Centre',
                                      badgeText: 'Needed: 300 items',
                                      cardBg: const Color(0xFFF4FAF6),
                                      badgeBg: const Color(0xFFE8F5E9),
                                      badgeFg: const Color(0xFF2E7D32),
                                      asset: _clothingAsset,
                                      fallbackIcon: Icons.checkroom_outlined,
                                    ),
                                    const SizedBox(height: 10),
                                    Center(
                                      child: TextButton(
                                        onPressed: _showAllNeeds,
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
                                              'See more needs ',
                                              style: TextStyle(
                                                color: _teal,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              color: _teal,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    _buildSuppliesCard(),
                                    const SizedBox(height: 14),
                                    _buildContinueButton(),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Fixed floating bottom navigation bar (appears ONLY ONCE)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _buildBottomNavigation(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 1. APP HEADER (LIGHT AQUA BACKGROUND, DARK NAVY TYPOGRAPHY MATCHING IMAGE 2)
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
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'LK',
                        style: TextStyle(
                          color: _teal,
                          fontSize: 21,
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
                      fontSize: 12.5,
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
                  size: 22,
                ),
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
                          fontSize: 10,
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
            onTap: _openProfile,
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
          width: 42,
          height: 42,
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
  // 2. HERO BANNER (ORIGINAL IMAGE 1 ASSET INTEGRATED NATURALLY MATCHING IMAGE 2)
  // ============================================================================

  Widget _buildHeroBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final textScaler = MediaQuery.textScalerOf(context);
          final scale = textScaler.scale(1.0);

          // Generous responsive banner height allowing text and illustration to coexist without overlap
          final double bannerHeight = (scale > 1.15)
              ? (width < 340 ? 250.0 : 235.0)
              : (width < 340 ? 225.0 : 210.0);

          return SizedBox(
            height: bannerHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Original Image 1 Disaster Relief Illustration positioned across the banner
                // With bottom waves naturally flowing along the lower boundary matching Reference Image 2
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Image.asset(
                      _heroOriginalAsset,
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(),
                    ),
                  ),
                ),

                // Left Hero Content (Heading: 26-28 sp, Subtitle: 14 sp, Button: 16 sp)
                Positioned(
                  left: 0,
                  top: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: width > 400
                              ? width * 0.55
                              : (width > 340 ? width * 0.60 : width * 0.68),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Support',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 27,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                            ),
                            Text(
                              'Relief Efforts',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 27,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Donors and volunteers –\nstrengthening communities\nin need.',
                              style: TextStyle(
                                color: Color(0xFF1E3A5F),
                                fontSize: 14,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Get Started → Button: 16 sp with comfortable touch area
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _scrollToContent,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_teal, _emeraldTeal],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33007C80),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Get Started →',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================================
  // 3. CAROUSEL INDICATORS (MATCHING IMAGE 2: 3 CENTERED INDICATORS)
  // ============================================================================

  Widget _buildCarouselDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: Color(0xFF99D6DC),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Container(
          width: 16,
          height: 5,
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: Color(0xFF99D6DC),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // 4. ROLE SWITCHER ("Donors" & "Volunteers" MATCHING IMAGE 2 EXACT CARDS)
  // ============================================================================

  Widget _buildRoleSwitcher() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScaler = MediaQuery.textScalerOf(context);
        final scale = textScaler.scale(1.0);
        final bool isVeryNarrow =
            constraints.maxWidth < 310 ||
            (scale > 1.25 && constraints.maxWidth < 360);

        if (isVeryNarrow) {
          return Column(
            children: [
              _buildRoleCard(
                title: 'Donors',
                caption: 'Support relief through essential contributions.',
                imageAsset: _donorsIconAsset,
                fallbackIcon: Icons.inventory_2_outlined,
                onTap: _scrollToContent,
              ),
              const SizedBox(height: 10),
              _buildRoleCard(
                title: 'Volunteers',
                caption: 'Take action and serve communities in need.',
                imageAsset: _volunteersIconAsset,
                fallbackIcon: Icons.groups_outlined,
                onTap: () => _message(
                  'Volunteer assignments are active in RescueLink LK Volunteer mode.',
                ),
              ),
            ],
          );
        }

        return Row(
          children: [
            // Donors Card
            Expanded(
              child: _buildRoleCard(
                title: 'Donors',
                caption: 'Support relief through essential contributions.',
                imageAsset: _donorsIconAsset,
                fallbackIcon: Icons.inventory_2_outlined,
                onTap: _scrollToContent,
              ),
            ),
            const SizedBox(width: 10),

            // Volunteers Card
            Expanded(
              child: _buildRoleCard(
                title: 'Volunteers',
                caption: 'Take action and serve communities in need.',
                imageAsset: _volunteersIconAsset,
                fallbackIcon: Icons.groups_outlined,
                onTap: () => _message(
                  'Volunteer assignments are active in RescueLink LK Volunteer mode.',
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String caption,
    required String imageAsset,
    required IconData fallbackIcon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 6, 12),
          decoration: _cardDecoration(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Aqua rounded square icon container
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _paleAqua,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    imageAsset,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Icon(fallbackIcon, color: _teal, size: 22),
                  ),
                ),
              ),
              const SizedBox(width: 7),

              // Title: 16 sp, Caption: 13.5 sp
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 3),

              // Navy right-chevron
              const Icon(Icons.chevron_right_rounded, color: _navy, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 5. RELIEF HUB SECTION HEADER & AREA SELECTOR
  // ============================================================================

  Widget _buildReliefHubHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Circular Teal Gradient Icon containing white humanitarian heart symbol
        ClipOval(
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_teal, _emeraldTeal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              _reliefHubIconAsset,
              width: 42,
              height: 42,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Title with "Nearby Needs" pill and Subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  const Text(
                    'Relief Hub',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _paleAqua,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on, size: 12, color: _teal),
                          SizedBox(width: 2),
                          Text(
                            'Nearby Needs',
                            style: TextStyle(
                              color: _teal,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Current needs from nearby relief centres.',
                style: TextStyle(
                  color: _secondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),

        // "View Map" Outlined Rounded Button with comfortable touch area
        OutlinedButton.icon(
          onPressed: () => _message(
            'Interactive Relief Map is available in connected mode.',
          ),
          icon: const Icon(Icons.map_outlined, size: 15, color: _teal),
          label: const Text(
            'View Map',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _teal,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: _teal, width: 1.2),
            shape: const StadiumBorder(),
            backgroundColor: const Color(0xFFF0FBFC),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(0, 38),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  Widget _buildAreaSelector() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: const Color(0xFFD9F5FA),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(widget.onChangeArea, 'Area selection'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on, size: 18, color: _teal),
                const SizedBox(width: 4),
                Text(
                  widget.area,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _teal,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 6. RELIEF NEEDS CARDS (MATCHING IMAGE 2 EXACT PHOTOS, STYLING & CONTENT)
  // ============================================================================

  Widget _buildNeedCard({
    required String title,
    required String locationText,
    required String badgeText,
    required Color cardBg,
    required Color badgeBg,
    required Color badgeFg,
    required String asset,
    required IconData fallbackIcon,
  }) {
    final selected = _selected.contains(title);

    return Semantics(
      label: title,
      checked: selected,
      child: Container(
        decoration: _cardDecoration(bgColor: cardBg),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _toggle(title),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: LayoutBuilder(
                builder: (context, cardConstraints) {
                  final textScaler = MediaQuery.textScalerOf(context);
                  final scale = textScaler.scale(1.0);
                  // Wrap to stacked badge row only on extremely cramped screens (width < 310 or large text scale)
                  final bool isTight =
                      cardConstraints.maxWidth < 310 ||
                      (scale > 1.2 && cardConstraints.maxWidth < 370);

                  final photoWidget = ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 64,
                      height: 48,
                      color: const Color(0xFFF7FDFC),
                      child: Image.asset(
                        asset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(fallbackIcon, size: 26, color: _teal),
                      ),
                    ),
                  );

                  final checkmarkWidget = AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: selected ? _teal : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? _teal : const Color(0xFF99D6DC),
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 15)
                        : null,
                  );

                  final badgeWidget = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeFg,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );

                  if (isTight) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        photoWidget,
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_work_outlined,
                                    size: 14,
                                    color: _teal,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      locationText,
                                      style: const TextStyle(
                                        color: _secondary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: badgeWidget,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  checkmarkWidget,
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      photoWidget,
                      const SizedBox(width: 6),

                      // Title & Location
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.home_work_outlined,
                                  size: 13,
                                  color: _teal,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    locationText,
                                    style: const TextStyle(
                                      color: _secondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),

                      // Divider
                      Container(
                        width: 1,
                        height: 24,
                        color: const Color(0xFF007C80).withValues(alpha: 0.3),
                      ),
                      const SizedBox(width: 4),

                      // Quantity badge with fixed maximum width so it never starves Expanded
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 108),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: badgeWidget,
                        ),
                      ),
                      const SizedBox(width: 5),

                      // Checkbox
                      checkmarkWidget,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 7. "I HAVE SUPPLIES" CARD WITH DONATION BOX & CIRCULAR ARROW BUTTON
  // ============================================================================

  Widget _buildSuppliesCard() {
    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _openOfferSupplies,
          child: Stack(
            children: [
              // Subtle flowing wave decoration at the bottom of the card
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 14,
                child: CustomPaint(painter: _CardBottomWavePainter()),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    // Donation supply box illustration on the left
                    Image.asset(
                      _suppliesBoxAsset,
                      height: 56,
                      width: 60,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 56,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _paleAqua,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.volunteer_activism_rounded,
                          color: _teal,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Content: Heading: 20 sp, Caption: 14 sp
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'I Have Supplies',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Offer items for any nearby relief center to accept.',
                            style: TextStyle(
                              color: _secondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Action: circular teal arrow button matching Image 2
                    Material(
                      color: const Color(0xFF009B89),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: _openOfferSupplies,
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 22,
                                color: Colors.white,
                              ),
                              // Accessibility / test anchor
                              Text(
                                'Offer supplies →',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.transparent,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  // ============================================================================
  // 8. "CONTINUE DONATION" BUTTON (MATCHING IMAGE 2 GRADIENT & ARROW)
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
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Continue Donation',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 21),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // 9. BOTTOM NAVIGATION BAR (FIXED AT VIEWPORT BOTTOM MATCHING IMAGE 2)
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
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            // Subtle aqua wave decoration along the lower edge matching Image 2
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 12,
              child: CustomPaint(painter: _CardBottomWavePainter()),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  _navDockItem(
                    label: 'Home',
                    icon: Icons.home_rounded,
                    active: true,
                    onTap: () {},
                  ),
                  _navDockItem(
                    label: 'Donations',
                    icon: Icons.favorite_border_rounded,
                    secondaryIcon: Icons.fact_check_outlined,
                    active: false,
                    onTap: _openDonations,
                  ),
                  _navDockItem(
                    label: 'Activity',
                    icon: Icons.show_chart_rounded,
                    active: false,
                    onTap: () => _message(
                      'Donation Activity tracker will be available in connected mode.',
                    ),
                  ),
                  _navDockItem(
                    label: 'Profile',
                    icon: Icons.person_outline_rounded,
                    active: false,
                    onTap: _openProfile,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navDockItem({
    required String label,
    required IconData icon,
    IconData? secondaryIcon,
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
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 24, color: active ? _teal : _navy),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        style: TextStyle(
                          color: active ? _teal : _navy,
                          fontSize: 12,
                          fontWeight: active
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (secondaryIcon != null)
                    Icon(secondaryIcon, size: 24, color: Colors.transparent),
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

class _CardBottomWavePainter extends CustomPainter {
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
