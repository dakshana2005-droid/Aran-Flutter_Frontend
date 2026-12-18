import 'dart:async';

import 'package:flutter/material.dart';
import 'donor_l10n.dart';

import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_needs_screen.dart';
import 'donor_notifications_screen.dart';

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
  static const _reliefHubIconAsset =
      'assets/images/rescuelink/relief_hub_photo.png';
  static const _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';
  static const _foodAsset =
      'assets/images/rescuelink/need_food_packs_final.png';
  static const _waterAsset =
      'assets/images/rescuelink/need_drinking_water_final.png';
  static const _clothingAsset =
      'assets/images/rescuelink/need_clothing_supplies_final.png';
  static const _suppliesPhotoAsset =
      'assets/images/rescuelink/supplies_card_photo.png';
  static const _donationHeroAsset =
      'assets/images/rescuelink/donation_hero.png';

  final ScrollController _scrollController = ScrollController();

  late String _currentArea;
  // "All" only changes the needs list; donations keep using [_currentArea].
  bool _allDistricts = false;
  String get _needsArea => _allDistricts ? kAllDistrictsOption : _currentArea;

  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _currentArea = widget.area;
    if (DonorModeSession.isLive) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await DonorModeSession.loadNeeds(context);
        if (mounted) setState(() {});
      });
      // Auto refresh every second so a newly approved need shows up right away.
      _needsRefresh = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _refreshNeeds(),
      );
    }
  }

  Timer? _needsRefresh;
  bool _refreshingNeeds = false;

  Future<void> _refreshNeeds() async {
    if (!mounted || _refreshingNeeds) return;
    _refreshingNeeds = true;
    try {
      await DonorModeSession.loadNeeds(context);
      if (mounted) setState(() {});
    } finally {
      _refreshingNeeds = false;
    }
  }

  @override
  void didUpdateWidget(covariant DonorHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.area != widget.area) {
      _currentArea = widget.area;
    }
  }

  @override
  void dispose() {
    _needsRefresh?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _openDistrictPicker() {
    showSriLankaDistrictPicker(
      context,
      selectedDistrict: _needsArea,
      includeAll: true,
    ).then((selected) {
      if (selected != null && selected != _needsArea) {
        setState(() {
          if (selected == kAllDistrictsOption) {
            _allDistricts = true;
          } else {
            _allDistricts = false;
            _currentArea = selected;
          }
        });
        widget.onChangeArea?.call();
      }
    });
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
        390,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _showAllNeeds() async {
    final result = await Navigator.of(context).push<DonationNeedsResult>(
      instantDonorRoute<DonationNeedsResult>(
        (context) => DonationNeedsScreen(
          area: _currentArea,
          initialSelected: Set<String>.from(_selected),
          onNotifications: widget.onNotifications,
          onChangeArea: widget.onChangeArea,
          onDonations: widget.onDonations,
          onProfile: widget.onProfile,
          allDistricts: _allDistricts,
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      if (result.area != null && result.area!.isNotEmpty) {
        _currentArea = result.area!;
      }
      _allDistricts = result.allDistricts;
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
          content: DText(text),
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
    if (_selected.isEmpty) {
      _message('Select an item to donate.');
      return;
    }

    if (widget.onContinueDonation != null) {
      widget.onContinueDonation!(List<String>.unmodifiable(_selected));
      return;
    }

    Navigator.of(context).push(
      instantDonorRoute(
        (context) => DonationDetailsScreen(
          area: _currentArea,
          selectedItemTitles: List<String>.from(_selected),
        ),
      ),
    );
  }

  void _openNotifications() {
    if (widget.onNotifications != null) {
      widget.onNotifications!();
      return;
    }
    Navigator.of(context)
        .push(
          instantDonorRoute(
            (context) => DonorNotificationsScreen(area: _currentArea),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  void _openOfferSupplies() {
    if (widget.onOfferSupplies != null) {
      widget.onOfferSupplies!();
      return;
    }
    Navigator.of(context).push(
      instantDonorRoute(
        (context) => OfferSuppliesScreen(
          area: _currentArea,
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
      instantDonorRoute(
        (context) => MyDonationsScreen(
          area: _currentArea,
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
      instantDonorRoute(
        (context) => DonorProfileScreen(
          area: _currentArea,
          onNotifications: widget.onNotifications,
          onDonations: _openDonations,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DonorModuleTheme(
      child: Scaffold(
        backgroundColor: const Color(0xFFECF7FD),
        body: SafeArea(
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
                          child: RescueLinkBackground(
                            removeBottomWave: true,
                            removeTopIllustration: true,
                            hideBackgroundAsset: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildAppHeader(),
                                const SizedBox(height: 4),
                                _buildHeroBanner(),
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildReliefHubHeader(),
                                      const SizedBox(height: 10),
                                      _buildAreaSelector(),
                                      const SizedBox(height: 12),
                                      ..._buildNearbyNeedsCards(),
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
                                              DText(
                                                'See more needs ',
                                                style: TextStyle(
                                                  color: _teal,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              Icon(
                                                Icons
                                                    .keyboard_arrow_down_rounded,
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
                      ),

                      // Fixed floating bottom navigation bar (appears ONLY ONCE)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: RescueLinkDonorBottomNav(
                          activeTab: RescueLinkDonorTab.home,
                          area: _currentArea,
                          onHomeTap: () {
                            if (_scrollController.hasClients) {
                              _scrollController.animateTo(
                                0,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                          onDonationsTap: _openDonations,
                          onProfileTap: _openProfile,
                        ),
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
          // RescueLink LK Logo & Tagline neatly rendered on top of the clean background
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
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
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DText(
                        'RescueLink ',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      DText(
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
                  SizedBox(height: 2),
                  DText(
                    'Relief • Donate • Support',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ],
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
                      child: DText(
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
            onTap: _openNotifications,
            child: ValueListenableBuilder<int>(
              valueListenable:
                  DonorNotificationsStore.instance.unreadCountNotifier,
              builder: (context, unreadCount, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: _navy,
                    size: 22,
                  ),
                  if (unreadCount > 0)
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
  // 2. HERO BANNER (DONATION PHOTOGRAPH CARD & SUPPORT RELIEF EFFORTS)
  // ============================================================================

  Widget _buildHeroBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          // Donation photograph card matching reference image
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14081344),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Tooltip(
              message: 'AI-generated image',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 170,
                  child: Image.asset(
                    _donationHeroAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 170,
                      color: _paleAqua,
                      child: const Center(
                        child: Icon(
                          Icons.volunteer_activism_rounded,
                          color: _teal,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Heading: Support Relief Efforts (neatly wrapped, responsive, no overflow)
          const Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              DText(
                'Support',
                style: TextStyle(
                  color: _navy,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                ),
              ),
              DText(
                'Relief Efforts',
                style: TextStyle(
                  color: _navy,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Subtitle: Give a little today, inspire hope for tomorrow.
          const DText(
            'Give a little today, inspire hope for tomorrow.',
            style: TextStyle(
              color: Color(0xFF1E3A5F),
              fontSize: 14.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),

          // Teal Get Started button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _scrollToContent,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_teal, _emeraldTeal]),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DText(
                      'Get Started',
                      textAlign: TextAlign.center,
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
    );
  }

  // ============================================================================
  // 5. RELIEF HUB SECTION HEADER & AREA SELECTOR
  // ============================================================================

  Widget _buildReliefHubHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Teal icon + Relief Hub heading vertically aligned in the same row
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Circular RescueLink LK donation box photo
            ClipOval(
              child: Image.asset(
                _reliefHubIconAsset,
                width: 42,
                height: 42,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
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
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const DText(
              'Relief Hub',
              style: TextStyle(
                color: _navy,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Essential Supplies heading (matches subtitle style)
        const DText(
          'Essential Supplies',
          style: TextStyle(
            color: Color(0xFF1E3A5F),
            fontSize: 14.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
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
          onTap: _openDistrictPicker,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on, size: 18, color: _teal),
                const SizedBox(width: 4),
                DText(
                  _needsArea,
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

  List<Widget> _buildNearbyNeedsCards() {
    if (!_allDistricts && _currentArea == 'Mannar' && !DonorModeSession.isLive) {
      return [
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
      ];
    }

    final itemsToDisplay = DonationNeedsScreen.getHomeNeedsForDistrict(
      _needsArea,
    );
    final live = DonorModeSession.isLive;
    if (live && itemsToDisplay.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: DText(
            DonorModeSession.liveNeeds == null
                ? 'Loading relief needs…'
                : _allDistricts
                    ? 'No approved relief needs right now.'
                    : 'No approved relief needs in $_currentArea right now. '
                      'Try another district.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _secondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ];
    }
    final List<Widget> widgets = [];
    for (int i = 0; i < itemsToDisplay.length; i++) {
      final item = itemsToDisplay[i];
      if (i > 0) widgets.add(const SizedBox(height: 10));
      widgets.add(
        _buildNeedCard(
          title: item.title,
          locationText: live ? item.location : '$_currentArea Relief Centre',
          badgeText: item.quantity == 'Assistance needed'
              ? item.quantity
              : 'Needed: ${item.quantity}',
          cardBg: const Color(0xFFF4FBFE),
          badgeBg: item.badgeBg,
          badgeFg: item.badgeFg,
          asset: item.asset,
          fallbackIcon: item.fallback,
        ),
      );
    }
    return widgets;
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6F7F8) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF007C80) : const Color(0xFFB2E8E8),
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12081344),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _toggle(title),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: LayoutBuilder(
                builder: (context, cardConstraints) {
                  final textScaler = MediaQuery.textScalerOf(context);
                  final scale = textScaler.scale(1.0);
                  final bool isTight =
                      cardConstraints.maxWidth < 310 ||
                      (scale > 1.2 && cardConstraints.maxWidth < 370);

                  // ── Photo thumbnail ──────────────────────────────────────
                  final photoWidget = ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 60,
                      height: 60,
                      color: const Color(0xFFF0FAFA),
                      child: Image.asset(
                        asset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Icon(fallbackIcon, size: 28, color: _teal),
                        ),
                      ),
                    ),
                  );

                  // ── Selection circle ─────────────────────────────────────
                  final checkmarkWidget = AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? _teal : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? _teal : const Color(0xFF99D6DC),
                        width: 1.8,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: _teal.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  );

                  // ── Quantity badge ───────────────────────────────────────
                  final badgeWidget = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DText(
                      badgeText,
                      style: TextStyle(
                        color: badgeFg,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  );

                  // ── Tight layout (very narrow / large text) ──────────────
                  if (isTight) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        photoWidget,
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DText(
                                title,
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.1,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_rounded,
                                    size: 13,
                                    color: _teal,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: DText(
                                      locationText,
                                      style: const TextStyle(
                                        color: Color(0xFF5A6B82),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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

                  // ── Normal layout ────────────────────────────────────────
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      photoWidget,
                      const SizedBox(width: 12),

                      // Title & relief centre
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DText(
                              title,
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.home_rounded,
                                  size: 13,
                                  color: _teal,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: DText(
                                    locationText,
                                    style: const TextStyle(
                                      color: Color(0xFF5A6B82),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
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
                      const SizedBox(width: 10),

                      // Quantity badge
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: badgeWidget,
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Selection circle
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _openOfferSupplies,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Donation supplies photo on the left (complete original image with BoxFit.contain)
                SizedBox(
                  width: 72,
                  height: 56,
                  child: Image.asset(
                    _suppliesPhotoAsset,
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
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
                ),
                const SizedBox(width: 12),

                // Content: Heading: 20 sp, Caption: 14 sp
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DText(
                        'I Have Supplies',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 3),
                      DText(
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
                          DText(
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
              DText(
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
}
