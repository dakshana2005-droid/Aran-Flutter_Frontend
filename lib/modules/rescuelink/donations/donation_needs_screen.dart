import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../widgets/rescuelink_background.dart';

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
    this.area,
  });

  final Set<String> selectedItems;
  final bool continueDonation;
  final String? area;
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
  final Map<String, Set<String>> _districtSelections = {};
  Set<String> get _selected =>
      _districtSelections.putIfAbsent(_currentArea, () => {});
  late String _currentArea;
  bool _allowPop = false;
  bool _closing = false;

  final ScrollController _scrollController = ScrollController();

  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _emeraldTeal = Color(0xFF009B89);
  static const _paleAqua = Color(0xFFD9F5FA);
  static const _secondary = Color(0xFF4A5568);

  static const List<String> _districts = [
    'Ampara',
    'Anuradhapura',
    'Badulla',
    'Batticaloa',
    'Colombo',
    'Galle',
    'Gampaha',
    'Hambantota',
    'Jaffna',
    'Kalutara',
    'Kandy',
    'Kegalle',
    'Kilinochchi',
    'Kurunegala',
    'Mannar',
    'Matale',
    'Matara',
    'Monaragala',
    'Mullaitivu',
    'Nuwara Eliya',
    'Polonnaruwa',
    'Puttalam',
    'Ratnapura',
    'Trincomalee',
    'Vavuniya',
  ];

  static const _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';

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

  static List<_Need> _getNeedsForDistrict(String district) {
    if (district == 'Mannar') {
      return _needs;
    }

    final districtProfiles = <String, List<_DistrictNeedSeed>>{
      'Colombo': const [
        _DistrictNeedSeed('Food packs', '450 packs needed', 5),
        _DistrictNeedSeed('Drinking water', '1,800 L needed', 10),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '20 kits needed', 2),
        _DistrictNeedSeed('Sanitary Care Packs', '60 packs needed', 4),
        _DistrictNeedSeed('Clothing Supplies', '120 items needed', 3),
      ],
      'Gampaha': const [
        _DistrictNeedSeed('Drinking water', '1,200 L needed', 8),
        _DistrictNeedSeed('Food packs', '300 packs needed', 4),
        _DistrictNeedSeed('Baby Care Supplies', '15 packs needed', 2),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '12 kits needed', 2),
        _DistrictNeedSeed('Sanitary Care Packs', '40 packs needed', 3),
      ],
      'Kalutara': const [
        _DistrictNeedSeed('Food packs', '220 packs needed', 4),
        _DistrictNeedSeed('Drinking water', '900 L needed', 6),
        _DistrictNeedSeed('Temporary Shelter Kits', '10 kits needed', 2),
        _DistrictNeedSeed('Hygiene Equipment', '16 kits needed', 3),
      ],
      'Kandy': const [
        _DistrictNeedSeed('Sleeping Supplies', '40 sets needed', 3),
        _DistrictNeedSeed('Clothing Supplies', '180 items needed', 4),
        _DistrictNeedSeed('Food packs', '250 packs needed', 5),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '14 kits needed', 2),
        _DistrictNeedSeed('Baby Care Supplies', '12 packs needed', 2),
      ],
      'Matale': const [
        _DistrictNeedSeed('Drinking water', '750 L needed', 6),
        _DistrictNeedSeed('Food packs', '180 packs needed', 3),
        _DistrictNeedSeed('Mosquito Nets', '25 nets needed', 2),
        _DistrictNeedSeed('Temporary Shelter Kits', '8 kits needed', 1),
      ],
      'Nuwara Eliya': const [
        _DistrictNeedSeed('Sleeping Supplies', '60 sets needed', 4),
        _DistrictNeedSeed('Clothing Supplies', '220 items needed', 5),
        _DistrictNeedSeed('Food packs', '190 packs needed', 4),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '10 kits needed', 2),
        _DistrictNeedSeed('Baby Care Supplies', '16 packs needed', 2),
      ],
      'Galle': const [
        _DistrictNeedSeed('Drinking water', '1,100 L needed', 8),
        _DistrictNeedSeed('Food packs', '280 packs needed', 4),
        _DistrictNeedSeed('Hygiene Equipment', '18 kits needed', 3),
        _DistrictNeedSeed('Temporary Shelter Kits', '12 kits needed', 2),
        _DistrictNeedSeed('Sanitary Care Packs', '45 packs needed', 3),
      ],
      'Matara': const [
        _DistrictNeedSeed('Drinking water', '850 L needed', 6),
        _DistrictNeedSeed('Food packs', '200 packs needed', 3),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '10 kits needed', 2),
        _DistrictNeedSeed('Mosquito Nets', '30 nets needed', 2),
      ],
      'Hambantota': const [
        _DistrictNeedSeed('Drinking water', '1,400 L needed', 10),
        _DistrictNeedSeed('Food packs', '210 packs needed', 4),
        _DistrictNeedSeed('Mosquito Nets', '35 nets needed', 3),
        _DistrictNeedSeed('Hygiene Equipment', '15 kits needed', 2),
      ],
      'Jaffna': const [
        _DistrictNeedSeed('Drinking water', '1,600 L needed', 10),
        _DistrictNeedSeed('Mosquito Nets', '45 nets needed', 3),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '16 kits needed', 2),
        _DistrictNeedSeed('Temporary Shelter Kits', '14 kits needed', 2),
        _DistrictNeedSeed('Hygiene Equipment', '22 kits needed', 3),
        _DistrictNeedSeed('Food packs', '320 packs needed', 5),
      ],
      'Kilinochchi': const [
        _DistrictNeedSeed('Temporary Shelter Kits', '16 kits needed', 2),
        _DistrictNeedSeed('Drinking water', '1,000 L needed', 8),
        _DistrictNeedSeed('Mosquito Nets', '28 nets needed', 2),
        _DistrictNeedSeed('Food packs', '200 packs needed', 4),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '8 kits needed', 2),
      ],
      'Mullaitivu': const [
        _DistrictNeedSeed('Drinking water', '950 L needed', 6),
        _DistrictNeedSeed('Mosquito Nets', '32 nets needed', 2),
        _DistrictNeedSeed('Temporary Shelter Kits', '12 kits needed', 2),
        _DistrictNeedSeed('Food packs', '175 packs needed', 3),
      ],
      'Vavuniya': const [
        _DistrictNeedSeed('Food packs', '230 packs needed', 4),
        _DistrictNeedSeed('Drinking water', '800 L needed', 6),
        _DistrictNeedSeed('Sleeping Supplies', '25 sets needed', 2),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '10 kits needed', 2),
        _DistrictNeedSeed('Mosquito Nets', '20 nets needed', 2),
      ],
      'Batticaloa': const [
        _DistrictNeedSeed('Drinking water', '1,300 L needed', 8),
        _DistrictNeedSeed('Mosquito Nets', '40 nets needed', 3),
        _DistrictNeedSeed('Food packs', '260 packs needed', 4),
        _DistrictNeedSeed('Sanitary Care Packs', '50 packs needed', 4),
        _DistrictNeedSeed('Temporary Shelter Kits', '11 kits needed', 2),
      ],
      'Ampara': const [
        _DistrictNeedSeed('Food packs', '240 packs needed', 4),
        _DistrictNeedSeed('Drinking water', '1,050 L needed', 7),
        _DistrictNeedSeed('Mosquito Nets', '30 nets needed', 2),
        _DistrictNeedSeed('Hygiene Equipment', '14 kits needed', 2),
      ],
      'Trincomalee': const [
        _DistrictNeedSeed('Drinking water', '1,250 L needed', 8),
        _DistrictNeedSeed('Temporary Shelter Kits', '15 kits needed', 2),
        _DistrictNeedSeed('Food packs', '290 packs needed', 4),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '12 kits needed', 2),
        _DistrictNeedSeed('Mosquito Nets', '25 nets needed', 2),
      ],
      'Kurunegala': const [
        _DistrictNeedSeed('Food packs', '310 packs needed', 5),
        _DistrictNeedSeed('Drinking water', '1,150 L needed', 8),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '15 kits needed', 2),
        _DistrictNeedSeed('Sleeping Supplies', '20 sets needed', 2),
        _DistrictNeedSeed('Clothing Supplies', '100 items needed', 3),
      ],
      'Puttalam': const [
        _DistrictNeedSeed('Drinking water', '1,500 L needed', 10),
        _DistrictNeedSeed('Mosquito Nets', '35 nets needed', 3),
        _DistrictNeedSeed('Food packs', '220 packs needed', 4),
        _DistrictNeedSeed('Temporary Shelter Kits', '10 kits needed', 2),
      ],
      'Anuradhapura': const [
        _DistrictNeedSeed('Drinking water', '1,350 L needed', 8),
        _DistrictNeedSeed('Food packs', '270 packs needed', 4),
        _DistrictNeedSeed('Mosquito Nets', '30 nets needed', 2),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '11 kits needed', 2),
        _DistrictNeedSeed('Sleeping Supplies', '18 sets needed', 2),
      ],
      'Polonnaruwa': const [
        _DistrictNeedSeed('Food packs', '210 packs needed', 4),
        _DistrictNeedSeed('Drinking water', '900 L needed', 6),
        _DistrictNeedSeed('Mosquito Nets', '25 nets needed', 2),
        _DistrictNeedSeed('Hygiene Equipment', '12 kits needed', 2),
      ],
      'Badulla': const [
        _DistrictNeedSeed('Sleeping Supplies', '35 sets needed', 3),
        _DistrictNeedSeed('Clothing Supplies', '160 items needed', 4),
        _DistrictNeedSeed('Food packs', '200 packs needed', 4),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '9 kits needed', 2),
        _DistrictNeedSeed('Temporary Shelter Kits', '8 kits needed', 1),
      ],
      'Monaragala': const [
        _DistrictNeedSeed('Drinking water', '1,100 L needed', 7),
        _DistrictNeedSeed('Food packs', '190 packs needed', 3),
        _DistrictNeedSeed('Mosquito Nets', '28 nets needed', 2),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '8 kits needed', 2),
      ],
      'Ratnapura': const [
        _DistrictNeedSeed('Temporary Shelter Kits', '18 kits needed', 2),
        _DistrictNeedSeed('Drinking water', '1,400 L needed', 8),
        _DistrictNeedSeed('Food packs', '340 packs needed', 5),
        _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies', '16 kits needed', 2),
        _DistrictNeedSeed('Sleeping Supplies', '24 sets needed', 2),
      ],
      'Kegalle': const [
        _DistrictNeedSeed('Temporary Shelter Kits', '14 kits needed', 2),
        _DistrictNeedSeed('Food packs', '230 packs needed', 4),
        _DistrictNeedSeed('Drinking water', '850 L needed', 6),
        _DistrictNeedSeed('Sleeping Supplies', '20 sets needed', 2),
        _DistrictNeedSeed('Hygiene Equipment', '15 kits needed', 2),
      ],
    };

    final seeds = districtProfiles[district] ??
        const [
          _DistrictNeedSeed('Food packs', '200 packs needed', 3),
          _DistrictNeedSeed('Drinking water', '800 L needed', 5),
          _DistrictNeedSeed(
              'First Aid Kits & Medical Supplies', '10 kits needed', 2),
          _DistrictNeedSeed('Clothing Supplies', '100 items needed', 2),
        ];

    return seeds.map((seed) {
      final base = _DonationItemCatalog.find(seed.title);
      return _Need(
        title: base.title,
        quantity: seed.quantity,
        asset: base.asset,
        fallback: base.fallback,
        unit: base.unit,
        defaultQuantity: seed.defaultQuantity,
        location: '$district Sample Centre (Demo)',
        badgeBg: base.badgeBg,
        badgeFg: base.badgeFg,
      );
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _currentArea = widget.area;
    _districtSelections[_currentArea] =
        Set<String>.from(widget.initialSelected);
  }

  @override
  void didUpdateWidget(covariant DonationNeedsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.area != widget.area) {
      _currentArea = widget.area;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showDistrictPicker() {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _DistrictPickerSheet(
          selectedDistrict: _currentArea,
          districts: _districts,
          onSelect: (selected) {
            Navigator.of(context).pop(selected);
          },
        );
      },
    ).then((selected) {
      if (selected != null && selected != _currentArea) {
        setState(() {
          _currentArea = selected;
        });
        widget.onChangeArea?.call();
      }
    });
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
      area: _currentArea,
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
        backgroundColor: const Color(0xFFECF7FD),
        body: SafeArea(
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
                      padding: const EdgeInsets.only(bottom: 125),
                      child: RescueLinkBackground(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildAppHeader(),
                            const SizedBox(height: 4),
                            _buildHeroSection(),
                            const SizedBox(height: 12),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Compact Demo Notice Banner
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF7ED),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFFFEDD5),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 15,
                                          color: Color(0xFFC2410C),
                                        ),
                                        SizedBox(width: 7),
                                        Expanded(
                                          child: Text(
                                            'Demo data — not verified relief requests',
                                            style: TextStyle(
                                              color: Color(0xFF9A3412),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.1,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  for (final need
                                      in _getNeedsForDistrict(_currentArea)) ...[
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
          // Flutter logo & branding text hidden with Opacity 0 so only the background artwork logo is visible
          Opacity(
            opacity: 0.0,
            child: Row(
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
                    SizedBox(height: 2),
                    Text(
                      'Relief • Donate • Support',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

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
                    area: _currentArea,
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
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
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
          onTap: _showDistrictPicker,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on, size: 16, color: _teal),
                const SizedBox(width: 4),
                Text(
                  _currentArea,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Photo thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 60,
                      height: 56,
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
                        Text(
                          need.title,
                          maxLines: 3,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.home_work_outlined,
                              size: 13,
                              color: _teal,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                need.location,
                                style: const TextStyle(
                                  color: _secondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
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
                  const SizedBox(width: 6),

                  // Consistently aligned Quantity Badge with fixed container width
                  SizedBox(
                    width: 88,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: need.badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        need.quantity,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: need.badgeFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Circular Selection Button matching Image 2
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: selected ? _emeraldTeal : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? _emeraldTeal
                            : const Color(0xFF99D6DC),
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
        onPressed: _continue,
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
          SafeArea(
            top: false,
            child: Padding(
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
                            area: _currentArea,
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
                            area: _currentArea,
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
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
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
// 25 SRI LANKAN DISTRICTS SEARCHABLE BOTTOM SHEET PICKER
// ============================================================================

class _DistrictPickerSheet extends StatefulWidget {
  const _DistrictPickerSheet({
    required this.selectedDistrict,
    required this.districts,
    required this.onSelect,
  });

  final String selectedDistrict;
  final List<String> districts;
  final ValueChanged<String> onSelect;

  @override
  State<_DistrictPickerSheet> createState() => _DistrictPickerSheetState();
}

class _DistrictPickerSheetState extends State<_DistrictPickerSheet> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.districts.where((district) {
      if (_searchQuery.isEmpty) return true;
      return district.toLowerCase().contains(_searchQuery.toLowerCase().trim());
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F081344),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD0D7DE),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),

            // Header Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text(
                    'Select District',
                    style: TextStyle(
                      color: Color(0xFF081344),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF4A5568),
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Search Box
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FAFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFBCEBEB),
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF081344),
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search 25 Sri Lankan districts...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF718096),
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF007C80),
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.cancel,
                              color: Color(0xFFA0AEC0),
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Districts List
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Text(
                          'No districts matching "$_searchQuery"',
                          style: const TextStyle(
                            color: Color(0xFF4A5568),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final district = filtered[index];
                        final isSelected = district == widget.selectedDistrict;

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFD9F5FA)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 2,
                            ),
                            leading: Icon(
                              Icons.location_on_outlined,
                              size: 20,
                              color: isSelected
                                  ? const Color(0xFF007C80)
                                  : const Color(0xFF718096),
                            ),
                            title: Text(
                              district,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? const Color(0xFF007C80)
                                    : const Color(0xFF081344),
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF007C80),
                                    size: 20,
                                  )
                                : null,
                            onTap: () => widget.onSelect(district),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================

class _DistrictNeedSeed {
  const _DistrictNeedSeed(this.title, this.quantity, this.defaultQuantity);
  final String title;
  final String quantity;
  final int defaultQuantity;
}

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
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFFFF3E0),
      badgeFg: Color(0xFFE65100),
    ),
    _Need(
      title: 'Drinking water',
      quantity: '1,000 L needed',
      asset: 'assets/images/rescuelink/need_drinking_water_final.png',
      fallback: Icons.water_drop_outlined,
      unit: 'bottles',
      defaultQuantity: 10,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFE0F7FA),
      badgeFg: Color(0xFF00838F),
    ),
    _Need(
      title: 'Clothing Supplies',
      quantity: '300 items needed',
      asset: 'assets/images/rescuelink/need_clothing_supplies_final.png',
      fallback: Icons.checkroom,
      unit: 'sets',
      defaultQuantity: 4,
      location: 'Mannar Relief Centre',
      badgeBg: Color(0xFFEDE7F6),
      badgeFg: Color(0xFF512DA8),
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

enum DonationFulfillmentType { dropOff, pickup }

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
    this.supplyReadiness = 'Ready to Donate',
    this.expectedReadyDate,
    this.foodPackType,
    this.expectedFoodReadyTime,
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
  final String supplyReadiness;
  final DateTime? expectedReadyDate;
  final String? foodPackType;
  final String? expectedFoodReadyTime;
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

enum _SupplyReadiness { ready, arranging }

enum _FoodPackType { cooked, dry }

class _DonationDetailsScreenState extends State<DonationDetailsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final List<DonationItemPledge> _items;
  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, bool> _hasInteractedWithField = {};
  bool _isSubmittedAttempted = false;

  final TextEditingController _nameController = TextEditingController(
    text: 'Anonymous Donor',
  );
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController(
    text: 'Main Street, Mannar',
  );
  final TextEditingController _notesController = TextEditingController();

  DonationFulfillmentType _fulfillment = DonationFulfillmentType.dropOff;
  _SupplyReadiness _readiness = _SupplyReadiness.ready;
  late DateTime _selectedDate;
  _FoodPackType _foodPackType = _FoodPackType.cooked;
  TimeOfDay _selectedFoodReadyTime = const TimeOfDay(hour: 9, minute: 0);
  final bool _isAnonymous = true;

  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _emeraldTeal = Color(0xFF009B89);
  static const _secondary = Color(0xFF4A5568);
  static const _mintInput = Color(0xFFE2FAF7);
  static const _borderMint = Color(0xFFBCEBE5);

  static const _logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';

  static const List<String> _conditionOptions = [
    'Brand New / Sealed',
    'Good Condition',
    'Non-perishable',
  ];

  DateTime get _currentColomboTime {
    final utc = DateTime.now().toUtc();
    return utc.add(const Duration(hours: 5, minutes: 30));
  }

  DateTime get _todayNormalized {
    final now = _currentColomboTime;
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _tomorrowNormalized =>
      _todayNormalized.add(const Duration(days: 1));
  DateTime get _dayAfterTomorrowNormalized =>
      _todayNormalized.add(const Duration(days: 2));

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  String _dayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  String _formatDate(DateTime dt) {
    return '${dt.day} ${_monthName(dt.month)} ${dt.year}';
  }

  String _formatDateWithDayLabel(DateTime dt) {
    final formatted = _formatDate(dt);
    if (_isSameDay(dt, _todayNormalized)) {
      return '$formatted – Today';
    } else if (_isSameDay(dt, _tomorrowNormalized)) {
      return '$formatted – Tomorrow';
    } else if (_isSameDay(dt, _dayAfterTomorrowNormalized)) {
      return '$formatted – Day After Tomorrow';
    }
    return formatted;
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  bool _isPastTimeToday(TimeOfDay time) {
    if (!_isSameDay(_selectedDate, _todayNormalized)) return false;
    final now = _currentColomboTime;
    if (time.hour < now.hour) return true;
    if (time.hour == now.hour && time.minute < now.minute) return true;
    return false;
  }

  bool _isValidSriLankanPhone(String phone) {
    final clean = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return RegExp(r'^(?:\+?94|0)7[0-9]{8}$').hasMatch(clean);
  }

  bool get _hasValidFoodPackQuantity {
    for (final item in _items) {
      if (item.title.toLowerCase().contains('food')) {
        final text = _quantityControllers[item.title]?.text.trim() ?? '';
        final parsed = int.tryParse(text);
        if (parsed != null && parsed >= 1) return true;
      }
    }
    return false;
  }

  TimeOfDay get _defaultFoodReadyTime {
    final now = _currentColomboTime;
    if (now.hour < 9) {
      return const TimeOfDay(hour: 9, minute: 0);
    } else if (now.hour < 22) {
      return TimeOfDay(hour: now.hour + 1, minute: 0);
    } else {
      return const TimeOfDay(hour: 23, minute: 30);
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedDate = _todayNormalized;
    _selectedFoodReadyTime = _defaultFoodReadyTime;

    final titles = <String>[];
    for (final title in widget.selectedItemTitles) {
      if (!titles.any((t) => t.toLowerCase() == title.toLowerCase())) {
        titles.add(title);
      }
    }

    _items = titles.map((title) {
      final info = _DonationItemCatalog.find(title);
      return DonationItemPledge(
        title: info.title,
        asset: info.asset,
        fallback: info.fallback,
        unit: info.unit,
        targetQuantity: info.quantity,
        quantity: 0,
      );
    }).toList();

    for (final item in _items) {
      _quantityControllers[item.title] = TextEditingController(text: '');
      _hasInteractedWithField[item.title] = false;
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
    setState(() {
      _isSubmittedAttempted = true;
    });

    if (_fulfillment == DonationFulfillmentType.pickup &&
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a pickup address in Mannar.'),
        ),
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

    final validPledgedItems = <DonationItemPledge>[];
    for (final item in _items) {
      final text = _quantityControllers[item.title]?.text.trim() ?? '';
      final parsed = int.tryParse(text);
      if (parsed != null && parsed >= 1) {
        item.quantity = parsed;
        validPledgedItems.add(item);
      }
    }

    if (validPledgedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid quantity of at least 1 for at least one item.',
          ),
        ),
      );
      return;
    }

    final phoneText = _phoneController.text.trim();
    if (_fulfillment == DonationFulfillmentType.pickup) {
      if (phoneText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Contact number is required for volunteer pick-up coordination.',
            ),
          ),
        );
        return;
      }
      if (!_isValidSriLankanPhone(phoneText)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please enter a valid Sri Lankan phone number (e.g. 07X XXX XXXX).',
            ),
          ),
        );
        return;
      }
    } else {
      if (phoneText.isNotEmpty && !_isValidSriLankanPhone(phoneText)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please enter a valid Sri Lankan phone number (e.g. 07X XXX XXXX) or leave blank.',
            ),
          ),
        );
        return;
      }
    }

    final hasFood = validPledgedItems.any(
      (i) => i.title.toLowerCase().contains('food'),
    );
    if (hasFood && _foodPackType == _FoodPackType.cooked) {
      if (_isPastTimeToday(_selectedFoodReadyTime)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a future food ready time for today.'),
          ),
        );
        return;
      }
    }

    final rng = Random();
    final refNumber = 1000 + rng.nextInt(9000);
    final referenceId = 'DEMO-RL-2026-$refNumber';

    final readinessStr = _readiness == _SupplyReadiness.ready
        ? 'Ready to Donate (${_formatDate(_todayNormalized)})'
        : 'Arranging Supplies (${_formatDateWithDayLabel(_selectedDate)})';

    final foodInfo = hasFood
        ? (_foodPackType == _FoodPackType.cooked
              ? ' • Cooked Food (Ready at ${_formatTime(_selectedFoodReadyTime)})'
              : ' • Dry/Sealed Food Packs')
        : '';

    final scheduledSlot = '$readinessStr$foodInfo';

    final pledge = DonationPledge(
      area: widget.area,
      reliefCentre: widget.reliefCentre,
      items: validPledgedItems,
      fulfillmentType: _fulfillment,
      scheduledSlot: scheduledSlot,
      donorName: _isAnonymous
          ? 'Anonymous Donor (Identity Protected)'
          : (_nameController.text.trim().isEmpty
                ? 'Kind Donor'
                : _nameController.text.trim()),
      contactPhone: phoneText.isEmpty ? 'Protected (Drop-off)' : phoneText,
      pickupAddress: _fulfillment == DonationFulfillmentType.pickup
          ? _addressController.text.trim()
          : null,
      isAnonymous: _isAnonymous,
      specialNotes: _notesController.text.trim(),
      createdAt: DateTime.now(),
      referenceId: referenceId,
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Backend Unavailable)',
      supplyReadiness: _readiness == _SupplyReadiness.ready
          ? 'Ready to Donate'
          : 'Arranging Supplies',
      expectedReadyDate: _readiness == _SupplyReadiness.ready
          ? _todayNormalized
          : _selectedDate,
      foodPackType: hasFood
          ? (_foodPackType == _FoodPackType.cooked ? 'Cooked' : 'Dry')
          : null,
      expectedFoodReadyTime: hasFood && _foodPackType == _FoodPackType.cooked
          ? _formatTime(_selectedFoodReadyTime)
          : null,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DonationReviewScreen(pledge: pledge),
      ),
    );
  }

  void _showAddItemDialog() {
    final available = _DonationItemCatalog.catalog.where((c) {
      return !_items.any((i) => i.title.toLowerCase() == c.title.toLowerCase());
    }).toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All catalog items are already added.')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Donation Item',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: available.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final need = available[index];
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            need.asset,
                            width: 44,
                            height: 34,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(need.fallback, color: _teal),
                          ),
                        ),
                        title: Text(
                          need.title,
                          style: const TextStyle(
                            color: _navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(need.quantity),
                        trailing: const Icon(
                          Icons.add_circle,
                          color: _emeraldTeal,
                        ),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          setState(() {
                            _items.add(
                              DonationItemPledge(
                                title: need.title,
                                asset: need.asset,
                                fallback: need.fallback,
                                unit: need.unit,
                                targetQuantity: need.quantity,
                                quantity: 0,
                              ),
                            );
                            _quantityControllers[need.title] =
                                TextEditingController(text: '');
                            _hasInteractedWithField[need.title] = false;
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDate() async {
    if (_readiness == _SupplyReadiness.ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Date is locked to today when Ready to Donate is selected.',
          ),
        ),
      );
      return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _todayNormalized,
      lastDate: _dayAfterTomorrowNormalized,
      helpText: 'Select Supply Readiness Date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _emeraldTeal,
              onPrimary: Colors.white,
              onSurface: _navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (!mounted) return;
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickFoodReadyTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedFoodReadyTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _emeraldTeal,
              onPrimary: Colors.white,
              onSurface: _navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (!mounted) return;
      if (_isPastTimeToday(picked)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cannot select a past time for today. Please select an upcoming time.',
            ),
          ),
        );
        return;
      }
      setState(() {
        _selectedFoodReadyTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 10),
                        _buildReliefCentreCard(),
                        const SizedBox(height: 10),
                        _buildZeroChargesNotice(),
                        const SizedBox(height: 12),
                        _buildItemsCard(),
                        const SizedBox(height: 12),
                        _buildFulfillmentCard(),
                        const SizedBox(height: 12),
                        _buildSupplyReadinessCard(),
                        if (_hasValidFoodPackQuantity) ...[
                          const SizedBox(height: 12),
                          _buildFoodPackTypeCard(),
                        ],
                        const SizedBox(height: 12),
                        _buildDonorContactCard(),
                        const SizedBox(height: 16),
                        _buildProceedButton(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF081344).withValues(alpha: 0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: _navy,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Donation Details',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReliefCentreCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFF2ED573),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mannar Relief Centre',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Mannar (Demonstration Centre)',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                const Text(
                  '2.4 km away (Demo) • Example Location Only',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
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
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.volunteer_activism_rounded, color: _emeraldTeal, size: 19),
        SizedBox(width: 8),
        Flexible(
          child: Text(
            '100% Free of Charges • Direct Humanitarian Relief Aid',
            style: TextStyle(
              color: Color(0xFF006D77),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildItemsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Edit Items & Quantities',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _showAddItemDialog,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_circle_outline_rounded,
                        color: _emeraldTeal,
                        size: 18,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Add Item',
                        style: TextStyle(
                          color: _emeraldTeal,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < _items.length; i++) ...[
            _buildItemRow(_items[i]),
            if (i < _items.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(DonationItemPledge item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 58,
                height: 38,
                color: const Color(0xFFE2FAF7),
                child: Image.asset(
                  item.asset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(item.fallback, color: _teal, size: 24),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(
              width: 76,
              height: 36,
              child: TextFormField(
                controller: _quantityControllers[item.title],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  hintText: '',
                  filled: true,
                  fillColor: _mintInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _borderMint),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _borderMint),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _teal, width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.redAccent),
                  ),
                  errorStyle: const TextStyle(fontSize: 10, height: 1.0),
                ),
                onChanged: (val) {
                  _hasInteractedWithField[item.title] = true;
                  final parsed = int.tryParse(val.trim());
                  setState(() {
                    item.quantity = (parsed != null && parsed >= 1)
                        ? parsed
                        : 0;
                  });
                },
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isNotEmpty) {
                    final parsed = int.tryParse(text);
                    if (parsed == null || parsed < 1) {
                      return 'Min 1';
                    }
                    return null;
                  }
                  if (_isSubmittedAttempted) {
                    final hasAnyValid = _items.any((it) {
                      final q = int.tryParse(
                        _quantityControllers[it.title]?.text.trim() ?? '',
                      );
                      return q != null && q >= 1;
                    });
                    if (!hasAnyValid &&
                        (_hasInteractedWithField[item.title] == true ||
                            item == _items.first)) {
                      return 'Required';
                    }
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 52,
              child: Text(
                item.unit,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Text(
              'Condition: ',
              style: TextStyle(
                fontSize: 11,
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
                    selectedColor: const Color(0xFFC7EDE6),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSel ? _teal : const Color(0xFFD6EAE7),
                    ),
                    labelStyle: TextStyle(
                      color: isSel ? _navy : _secondary,
                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 10.5,
                    ),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 0,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFulfillmentCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.local_shipping_rounded, color: _emeraldTeal, size: 20),
              SizedBox(width: 8),
              Text(
                'Fulfillment & Handover',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Drop-off at Centre',
                  subtitle: 'Direct drop at Mannar Relief Centre (Demo)',
                  icon: Icons.storefront_rounded,
                  type: DonationFulfillmentType.dropOff,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Request Pick-up',
                  subtitle: 'Simulated volunteer pick-up (not a live service)',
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
                prefixIcon: const Icon(Icons.home_rounded, color: _emeraldTeal),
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
      color: selected ? const Color(0xFFE6FAF7) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _fulfillment = type),
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _emeraldTeal : const Color(0xFFD6EAE7),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF2ED573).withValues(alpha: 0.2)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      icon,
                      color: selected ? _emeraldTeal : _secondary,
                      size: 20,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF2ED573),
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: _secondary,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupplyReadinessCard() {
    final isReady = _readiness == _SupplyReadiness.ready;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.add_box_rounded, color: _emeraldTeal, size: 20),
              SizedBox(width: 8),
              Text(
                'Supply Readiness',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildReadinessRadio(
            title: 'Ready to Donate – Supplies available now',
            selected: isReady,
            onTap: () {
              setState(() {
                _readiness = _SupplyReadiness.ready;
                _selectedDate = _todayNormalized;
              });
            },
          ),
          const SizedBox(height: 6),
          _buildReadinessRadio(
            title: 'Arranging Supplies – Preparing items',
            selected: !isReady,
            onTap: () {
              setState(() {
                _readiness = _SupplyReadiness.arranging;
              });
            },
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildExpectedDateBox(),
                    const SizedBox(height: 10),
                    _buildMiniCalendarStrip(),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildExpectedDateBox()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildMiniCalendarStrip()),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReadinessRadio({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE8FAF6) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _emeraldTeal : const Color(0xFF9E9E9E),
                  width: selected ? 5 : 2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpectedDateBox() {
    final isReady = _readiness == _SupplyReadiness.ready;
    final displayDate = isReady
        ? '${_formatDate(_todayNormalized)} – Today'
        : _formatDateWithDayLabel(_selectedDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Expected Donation Ready Date',
          style: TextStyle(
            color: _navy,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FDFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _borderMint),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  color: _emeraldTeal,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    displayDate,
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                Icon(
                  isReady ? Icons.lock_rounded : Icons.edit_calendar_rounded,
                  color: isReady ? _secondary : _emeraldTeal,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isReady
              ? 'Automatically set to today when Ready to Donate is selected.'
              : 'Select supply readiness date (Today, Tomorrow, or Day After Tomorrow).',
          style: const TextStyle(
            fontSize: 10.5,
            color: _secondary,
            height: 1.15,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniCalendarStrip() {
    final isReady = _readiness == _SupplyReadiness.ready;
    final stripDays = [
      _todayNormalized.subtract(const Duration(days: 1)),
      _todayNormalized,
      _tomorrowNormalized,
      _dayAfterTomorrowNormalized,
      _todayNormalized.add(const Duration(days: 3)),
    ];

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFD),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2EBE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: _emeraldTeal, size: 15),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Date Selection (Arranging Supplies)',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final dt in stripDays)
                Expanded(child: _buildMiniDayCell(dt, isReady)),
            ],
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              ContainerIndicator(color: _emeraldTeal),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Selectable (Today – Day After Tomorrow)',
                  style: TextStyle(fontSize: 8.5, color: _secondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Row(
            children: [
              ContainerIndicator(color: Color(0xFFB0BEC5)),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Disabled (Other dates)',
                  style: TextStyle(fontSize: 8.5, color: _secondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniDayCell(DateTime date, bool isReady) {
    final isPast = date.isBefore(_todayNormalized);
    final isTooFar = date.isAfter(_dayAfterTomorrowNormalized);
    final isSelectable = !isPast && !isTooFar;
    final isSelected = _isSameDay(date, _selectedDate);

    Color bg;
    Border border;
    Color textColor;

    if (!isSelectable) {
      bg = const Color(0xFFF1F3F4);
      border = Border.all(color: const Color(0xFFE0E0E0));
      textColor = const Color(0xFF9E9E9E);
    } else if (isSelected) {
      bg = const Color(0xFFE0F5F1);
      border = Border.all(color: _teal, width: 1.8);
      textColor = _navy;
    } else {
      bg = Colors.white;
      border = Border.all(color: const Color(0xFF81D4CB));
      textColor = _navy;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: () {
          if (!isSelectable) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'This date is disabled. Only Today through Day After Tomorrow are selectable.',
                ),
              ),
            );
            return;
          }
          if (isReady) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Date locked to today. Choose "Arranging Supplies" to change date.',
                ),
              ),
            );
            return;
          }
          setState(() {
            _selectedDate = date;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: border,
          ),
          child: Column(
            children: [
              Text(
                _dayName(date.weekday),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFoodPackTypeCard() {
    final isCooked = _foodPackType == _FoodPackType.cooked;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 420;

          final foodTypeColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.restaurant_rounded, color: _emeraldTeal, size: 19),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Food Pack Type (for food donations)',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildFoodTypeRadio(
                title: 'Cooked / Perishable Food',
                selected: isCooked,
                onTap: () =>
                    setState(() => _foodPackType = _FoodPackType.cooked),
              ),
              const SizedBox(height: 6),
              _buildFoodTypeRadio(
                title: 'Dry / Sealed Food Packs',
                selected: !isCooked,
                onTap: () => setState(() => _foodPackType = _FoodPackType.dry),
              ),
            ],
          );

          final timeColumn = isCooked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          color: _emeraldTeal,
                          size: 19,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Expected Food Ready Time',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _pickFoodReadyTime,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7FDFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _borderMint),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatTime(_selectedFoodReadyTime),
                              style: const TextStyle(
                                color: _navy,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _navy,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Time is required for cooked / perishable food (e.g. prepared meals).',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: _secondary,
                        height: 1.15,
                      ),
                    ),
                  ],
                )
              : const SizedBox.shrink();

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                foodTypeColumn,
                if (isCooked) ...[const SizedBox(height: 12), timeColumn],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: foodTypeColumn),
              if (isCooked) ...[
                const SizedBox(width: 14),
                Expanded(child: timeColumn),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildFoodTypeRadio({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE8FAF6) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _emeraldTeal : const Color(0xFF9E9E9E),
                  width: selected ? 4.5 : 1.8,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonorContactCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6F0ED)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF007C80).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: _emeraldTeal, size: 20),
              SizedBox(width: 8),
              Text(
                'Donor Contact & Privacy',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.phone_rounded,
                color: Color(0xFFD32F2F),
                size: 18,
              ),
              const SizedBox(width: 6),
              const Text(
                'Contact Number',
                style: TextStyle(
                  color: _navy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Required for Pick-up / Optional for Drop-off',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFC62828),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: 'e.g. 07X XXX XXXX',
              prefixIcon: const Icon(
                Icons.phone_outlined,
                color: _secondary,
                size: 20,
              ),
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
                borderSide: const BorderSide(color: _teal, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F8F5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFB8EBE2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_rounded, color: _emeraldTeal, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Only authorized coordinators can access your number for donation coordination. Never shown publicly.',
                    style: TextStyle(
                      color: Color(0xFF00695C),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.description_outlined, color: _secondary, size: 18),
              SizedBox(width: 6),
              Text(
                'Special Instructions (Optional)',
                style: TextStyle(
                  color: _navy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'e.g. Vegetarian food packs, fragile packaging, preferred collection time, etc.',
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
                borderSide: const BorderSide(color: _teal, width: 1.5),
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
        borderRadius: BorderRadius.circular(26),
        color: const Color(0xFF00646D),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00646D).withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextButton(
        onPressed: _proceedToReview,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: const Text(
          'Review Donation →',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}

class ContainerIndicator extends StatelessWidget {
  const ContainerIndicator({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(2),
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
  const DonationReviewScreen({super.key, required this.pledge});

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
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 8),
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
          const Expanded(
            child: Text(
              'Review Donation (Step 2 of 3)',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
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
                      errorBuilder: (context, error, stackTrace) =>
                          Icon(item.fallback, color: _teal, size: 24),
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
    final isPickup = pledge.fulfillmentType == DonationFulfillmentType.pickup;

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
              const Icon(Icons.person_outline_rounded, color: _teal, size: 20),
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

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: const LinearGradient(colors: [Color(0xFF098F96), _teal]),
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
  const DonationConfirmationScreen({super.key, required this.pledge});

  final DonationPledge pledge;

  String _formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 8),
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
          const Expanded(
            child: Text(
              'Donation Confirmed',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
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
            child: const Icon(Icons.cloud_off_rounded, color: _amber, size: 42),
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
            style: TextStyle(color: _secondary, fontSize: 13, height: 1.35),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
              const Icon(Icons.access_time_rounded, color: _teal, size: 18),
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
            gradient: const LinearGradient(colors: [Color(0xFF098F96), _teal]),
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
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
    _itemNameController = TextEditingController(
      text: _selectedCategory.defaultItemName,
    );
    _quantityController = TextEditingController(text: '10');
    _addressController = TextEditingController(
      text: 'Main Street, ${widget.area}',
    );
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
      final isPreviousDefault = _categories.any(
        (c) => c.defaultItemName == currentText,
      );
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
            content: Text(
              'Please correct the highlighted fields before proceeding.',
            ),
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
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 8),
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
          const Expanded(
            child: Text(
              'Offer Supplies (Step 1 of 3)',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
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
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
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
              hintText: 'e.g. Expiry date: Dec 2027, packed in sealed cartons, requires cool dry storage',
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
        gradient: const LinearGradient(colors: [Color(0xFF098F96), _teal]),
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => OfferSuppliesScreen(
              area: widget.area,
              onNotifications: widget.onNotifications,
              onProfile: widget.onProfile,
            ),
          ),
        )
        .then((_) => setState(() {}));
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
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 8),
                      if (pledges.isEmpty)
                        _buildEmptyState()
                      else
                        _buildRecordsList(pledges),
                    ],
                  ),
                ),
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
          const Expanded(
            child: Text(
              'My Donations',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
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
              icon: const Icon(
                Icons.delete_sweep_outlined,
                color: _teal,
                size: 24,
              ),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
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
                      Icon(Icons.info_outline_rounded, color: _amber, size: 20),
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
                      colors: [Color(0xFF098F96), _teal],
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
    return Padding(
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
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
              const Icon(Icons.access_time_rounded, color: _teal, size: 16),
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
              const Icon(Icons.location_on_outlined, color: _teal, size: 16),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Demo Confirmation',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
    showDialog(context: context, builder: (context) => const DonorAuthDialog());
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
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 8),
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
          const Expanded(
            child: Text(
              'Donor Profile',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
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
            child: const Icon(Icons.person_rounded, color: _teal, size: 46),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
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
            value: profile.email.isEmpty
                ? 'Not Provided (Optional)'
                : profile.email,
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
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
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
        gradient: const LinearGradient(colors: [Color(0xFF098F96), _teal]),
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
            content: Text(
              'Please correct the highlighted fields before saving.',
            ),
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
      backgroundColor: const Color(0xFFECF7FD),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: RescueLinkBackground(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 8),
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
          const Expanded(
            child: Text(
              'Edit Donor Profile',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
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
        gradient: const LinearGradient(colors: [Color(0xFF098F96), _teal]),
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
                        fontWeight: _isSignIn
                            ? FontWeight.w800
                            : FontWeight.w500,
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
                        fontWeight: !_isSignIn
                            ? FontWeight.w800
                            : FontWeight.w500,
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
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: _teal,
                  ),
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
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: _teal,
                  ),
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
                  _isSignIn
                      ? 'Sign In (Disabled in Demo)'
                      : 'Register (Disabled in Demo)',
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
                child: const Text(
                  'Continue in Demo Mode (No Sign-In Required)',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
