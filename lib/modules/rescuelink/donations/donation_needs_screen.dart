import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';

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

const List<String> kSriLankaDistricts = [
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

  static List<DonationNeedItem> getNeedsForDistrict(String district) =>
      _DonationNeedsScreenState._getNeedsForDistrict(district);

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
          'First Aid Kits & Medical Supplies',
          '20 kits needed',
          2,
        ),
        _DistrictNeedSeed('Sanitary Care Packs', '60 packs needed', 4),
        _DistrictNeedSeed('Clothing Supplies', '120 items needed', 3),
      ],
      'Gampaha': const [
        _DistrictNeedSeed('Drinking water', '1,200 L needed', 8),
        _DistrictNeedSeed('Food packs', '300 packs needed', 4),
        _DistrictNeedSeed('Baby Care Supplies', '15 packs needed', 2),
        _DistrictNeedSeed(
          'First Aid Kits & Medical Supplies',
          '12 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '14 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '10 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '10 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '16 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '8 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '10 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '12 kits needed',
          2,
        ),
        _DistrictNeedSeed('Mosquito Nets', '25 nets needed', 2),
      ],
      'Kurunegala': const [
        _DistrictNeedSeed('Food packs', '310 packs needed', 5),
        _DistrictNeedSeed('Drinking water', '1,150 L needed', 8),
        _DistrictNeedSeed(
          'First Aid Kits & Medical Supplies',
          '15 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '11 kits needed',
          2,
        ),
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
          'First Aid Kits & Medical Supplies',
          '9 kits needed',
          2,
        ),
        _DistrictNeedSeed('Temporary Shelter Kits', '8 kits needed', 1),
      ],
      'Monaragala': const [
        _DistrictNeedSeed('Drinking water', '1,100 L needed', 7),
        _DistrictNeedSeed('Food packs', '190 packs needed', 3),
        _DistrictNeedSeed('Mosquito Nets', '28 nets needed', 2),
        _DistrictNeedSeed(
          'First Aid Kits & Medical Supplies',
          '8 kits needed',
          2,
        ),
      ],
      'Ratnapura': const [
        _DistrictNeedSeed('Temporary Shelter Kits', '18 kits needed', 2),
        _DistrictNeedSeed('Drinking water', '1,400 L needed', 8),
        _DistrictNeedSeed('Food packs', '340 packs needed', 5),
        _DistrictNeedSeed(
          'First Aid Kits & Medical Supplies',
          '16 kits needed',
          2,
        ),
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

    final seeds =
        districtProfiles[district] ??
        const [
          _DistrictNeedSeed('Food packs', '200 packs needed', 3),
          _DistrictNeedSeed('Drinking water', '800 L needed', 5),
          _DistrictNeedSeed(
            'First Aid Kits & Medical Supplies',
            '10 kits needed',
            2,
          ),
          _DistrictNeedSeed('Clothing Supplies', '100 items needed', 2),
        ];

    final mapped = seeds.map((seed) {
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

    return _orderNeeds(mapped);
  }

  static List<_Need> _orderNeeds(List<_Need> items) {
    final foodPacks = <_Need>[];
    final drinkingWater = <_Need>[];
    final clothingSupplies = <_Need>[];
    final others = <_Need>[];

    for (final item in items) {
      final title = item.title.trim().toLowerCase();
      if (title.startsWith('food pack')) {
        foodPacks.add(item);
      } else if (title.startsWith('drinking water')) {
        drinkingWater.add(item);
      } else if (title.startsWith('clothing suppl')) {
        clothingSupplies.add(item);
      } else {
        others.add(item);
      }
    }

    return [...foodPacks, ...drinkingWater, ...clothingSupplies, ...others];
  }

  @override
  void initState() {
    super.initState();
    _currentArea = widget.area;
    _districtSelections[_currentArea] = Set<String>.from(
      widget.initialSelected,
    );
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
    showSriLankaDistrictPicker(context, selectedDistrict: _currentArea).then((
      selected,
    ) {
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
        backgroundColor: const Color(0xFFD6F0FC),
        body: RescueLinkSecondaryBackground(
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
                        padding: const EdgeInsets.only(bottom: 125),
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
                                  for (final need in _getNeedsForDistrict(
                                    _currentArea,
                                  )) ...[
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
                      child: RescueLinkDonorBottomNav(
                        activeTab: RescueLinkDonorTab.home,
                        area: _currentArea,
                        onHomeTap: _close,
                        onDonationsTap: _openDonations,
                        onProfileTap: _openProfile,
                      ),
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
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: RescueLinkHeaderLogo(),
            ),
          ),
          const SizedBox(width: 8),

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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6F7F8) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF008C8C) : const Color(0xFFB2E8E8),
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0xFF008C8C).withValues(alpha: 0.12)
                  : const Color(0x12081344),
              blurRadius: selected ? 10 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _toggle(need.title),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Photo thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 60,
                      height: 56,
                      color: const Color(0xFFF0FAFA),
                      child: Image.asset(
                        need.asset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(need.fallback, size: 28, color: _teal),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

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
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.home_rounded,
                              size: 13,
                              color: _teal,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                need.location,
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
                  const SizedBox(width: 8),

                  // Quantity Badge
                  SizedBox(
                    width: 88,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: need.badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        need.quantity,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: need.badgeFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Circular Selection Button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF008C8C) : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF008C8C)
                            : const Color(0xFF99D6DC),
                        width: 1.8,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: const Color(0xFF008C8C)
                                    .withValues(alpha: 0.28),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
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
            Flexible(
              child: Text(
                'Continue donation',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
          ],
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
          area: _currentArea,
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
          area: _currentArea,
          onNotifications: widget.onNotifications,
          onDonations: widget.onDonations,
        ),
      ),
    );
  }
}

// ============================================================================
// 25 SRI LANKAN DISTRICTS SEARCHABLE BOTTOM SHEET PICKER
// ============================================================================

Future<String?> showSriLankaDistrictPicker(
  BuildContext context, {
  required String selectedDistrict,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return DistrictPickerSheet(
        selectedDistrict: selectedDistrict,
        districts: kSriLankaDistricts,
        onSelect: (selected) {
          Navigator.of(context).pop(selected);
        },
      );
    },
  );
}

class DistrictPickerSheet extends StatefulWidget {
  const DistrictPickerSheet({
    super.key,
    required this.selectedDistrict,
    required this.districts,
    required this.onSelect,
  });

  final String selectedDistrict;
  final List<String> districts;
  final ValueChanged<String> onSelect;

  @override
  State<DistrictPickerSheet> createState() => _DistrictPickerSheetState();
}

class _DistrictPickerSheetState extends State<DistrictPickerSheet> {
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
                  border: Border.all(color: const Color(0xFFBCEBEB), width: 1),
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

class DonationNeedItem {
  const DonationNeedItem({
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

typedef _Need = DonationNeedItem;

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

class _DonationDetailsScreenState extends State<DonationDetailsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final List<DonationItemPledge> _items;
  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, bool> _hasInteractedWithField = {};
  bool _isSubmittedAttempted = false;
  late String _selectedDistrict;

  final TextEditingController _nameController = TextEditingController(
    text: 'Anonymous Donor',
  );
  final TextEditingController _addressController = TextEditingController();

  DonationFulfillmentType _fulfillment = DonationFulfillmentType.dropOff;
  _SupplyReadiness _readiness = _SupplyReadiness.ready;
  final bool _isAnonymous = true;

  static const _navy = Color(0xFF081344);
  static const _teal = Color(0xFF007C80);
  static const _emeraldTeal = Color(0xFF009B89);
  static const _secondary = Color(0xFF4A5568);
  static const _mintInput = Color(0xFFE2FAF7);
  static const _borderMint = Color(0xFFBCEBE5);

  static const List<String> _conditionOptions = [
    'Brand New / Sealed',
    'Good Condition',
    'Non-perishable',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDistrict = widget.area.trim().isEmpty
        ? 'Mannar'
        : widget.area.trim();
    _addressController.text = 'Main Street, $_selectedDistrict';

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
    _addressController.dispose();
    super.dispose();
  }

  void _proceedToReview() {
    setState(() {
      _isSubmittedAttempted = true;
    });

    if (_fulfillment == DonationFulfillmentType.pickup &&
        _addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a pickup address in $_selectedDistrict.'),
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

    final profile = DonorProfileData.current;
    final authorizedProfilePhone =
        profile.isAuthenticated && profile.contactPhone.trim().isNotEmpty
        ? profile.contactPhone.trim()
        : '';

    if (_fulfillment == DonationFulfillmentType.pickup &&
        authorizedProfilePhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Volunteer pick-up cannot be arranged without authorized profile contact details. Please sign in with a contact number or select Drop-off.',
          ),
        ),
      );
      return;
    }

    final rng = Random();
    final refNumber = 1000 + rng.nextInt(9000);
    final referenceId = 'DEMO-RL-2026-$refNumber';

    final readinessStr = _readiness == _SupplyReadiness.ready
        ? 'Ready to Donate'
        : 'Arranging Supplies';

    final scheduledSlot = readinessStr;

    final pledge = DonationPledge(
      area: _selectedDistrict,
      reliefCentre:
          '${_buildReliefCentreTitle(_selectedDistrict)} (Demonstration Centre)',
      items: validPledgedItems,
      fulfillmentType: _fulfillment,
      scheduledSlot: scheduledSlot,
      donorName: _isAnonymous
          ? 'Anonymous Donor (Identity Protected)'
          : (_nameController.text.trim().isEmpty
                ? 'Kind Donor'
                : _nameController.text.trim()),
      contactPhone: authorizedProfilePhone.isEmpty
          ? 'Protected (Drop-off)'
          : authorizedProfilePhone,
      pickupAddress: _fulfillment == DonationFulfillmentType.pickup
          ? _addressController.text.trim()
          : null,
      isAnonymous: _isAnonymous,
      specialNotes: '',
      createdAt: DateTime.now(),
      referenceId: referenceId,
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Backend Unavailable)',
      supplyReadiness: _readiness == _SupplyReadiness.ready
          ? 'Ready to Donate'
          : 'Arranging Supplies',
      expectedReadyDate: null,
      foodPackType: null,
      expectedFoodReadyTime: null,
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

  String _buildReliefCentreTitle(String district) {
    final clean = district.trim().isEmpty ? 'Mannar' : district.trim();
    return '$clean Relief Centre';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 12),
                        _buildItemsCard(),
                        const SizedBox(height: 12),
                        _buildFulfillmentCard(),
                        const SizedBox(height: 12),
                        _buildSupplyReadinessCard(),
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
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.donations,
        area: _selectedDistrict,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return RescueLinkSecondaryHeader(
      title: 'Donation Details',
      onBack: () => Navigator.of(context).pop(),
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
                  subtitle: 'Direct drop at $_selectedDistrict Relief Centre',
                  icon: Icons.storefront_rounded,
                  type: DonationFulfillmentType.dropOff,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _fulfillmentOptionCard(
                  title: 'Request Pick-up',
                  subtitle: 'Simulated volunteer pick-up',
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
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 12),
                      _buildReliefSummaryCard(),
                      const SizedBox(height: 12),
                      _buildItemsListCard(),
                      const SizedBox(height: 12),
                      _buildFulfillmentSummaryCard(),
                      const SizedBox(height: 12),
                      _buildDonorSummaryCard(),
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
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.donations,
        area: pledge.area,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return RescueLinkSecondaryHeader(
      title: 'Review Donation',
      onBack: () => Navigator.of(context).pop(),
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

class DonationConfirmationScreen extends StatefulWidget {
  const DonationConfirmationScreen({super.key, required this.pledge});

  final DonationPledge pledge;

  @override
  State<DonationConfirmationScreen> createState() =>
      _DonationConfirmationScreenState();
}

class _DonationConfirmationScreenState
    extends State<DonationConfirmationScreen> {
  late String _selectedDistrict;

  @override
  void initState() {
    super.initState();
    _selectedDistrict = widget.pledge.area.trim().isNotEmpty
        ? widget.pledge.area.trim()
        : 'Mannar';
  }

  void _openDistrictPicker() {
    showSriLankaDistrictPicker(
      context,
      selectedDistrict: _selectedDistrict,
    ).then((selected) {
      if (selected != null && selected != _selectedDistrict && mounted) {
        setState(() {
          _selectedDistrict = selected;
        });
      }
    });
  }

  String _formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 8),
                      _buildReliefCentresMapSection(),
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
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.donations,
        area: _selectedDistrict,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return RescueLinkSecondaryHeader(
      title: 'Donation Draft — Not Submitted',
      backIcon: Icons.close_rounded,
      backTooltip: 'Home',
      onBack: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }

  Widget _buildReliefCentresMapSection() {
    final cleanDistrict = _selectedDistrict.trim().isNotEmpty
        ? _selectedDistrict.trim()
        : 'Mannar';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0A6D78),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.map_rounded, color: _teal, size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Relief Centres Map',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Find relief centres and view their location on the map.',
                      style: TextStyle(color: _secondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Relief District:',
                style: TextStyle(
                  color: _navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Material(
                color: const Color(0xFFD9F5FA),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _openDistrictPicker,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on, size: 16, color: _teal),
                        const SizedBox(width: 4),
                        Text(
                          cleanDistrict,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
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
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2ED573),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$cleanDistrict Relief Centre',
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$cleanDistrict (Demonstration Centre)',
                        style: const TextStyle(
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
          ),
          const SizedBox(height: 12),
          Container(
            height: 175,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F2EB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2EBE5), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF071B4D).withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _ReliefCentreDemoMapPainter()),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFD4E5E9)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.map_outlined, size: 12, color: _teal),
                          SizedBox(width: 4),
                          Text(
                            'Demo Map',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFD4E5E9)),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 4),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 14,
                            color: Color(0xFF2ED573),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '$cleanDistrict Relief Centre (Demo Preview)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.directions_rounded, size: 18),
            label: const Text(
              'Get directions (Disabled for Unverified Centres)',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _secondary,
              disabledForegroundColor: const Color(0xFF94A3B8),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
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
            widget.pledge.referenceId,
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
                _formatDate(widget.pledge.createdAt),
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
    final reliefCentreName =
        _selectedDistrict.trim().isNotEmpty &&
            _selectedDistrict != widget.pledge.area
        ? '$_selectedDistrict Relief Centre (Demonstration Centre)'
        : widget.pledge.reliefCentre;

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
            'Destination: $reliefCentreName',
            style: const TextStyle(fontSize: 13, color: _secondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Handover: ${widget.pledge.fulfillmentType == DonationFulfillmentType.dropOff ? "Drop-off at Centre" : "Volunteer Pick-up"} (${widget.pledge.scheduledSlot})',
            style: const TextStyle(fontSize: 13, color: _secondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Donor: ${widget.pledge.donorName}',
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
          for (final item in widget.pledge.items) ...[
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
                builder: (context) =>
                    MyDonationsScreen(area: _selectedDistrict),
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

class _ReliefCentreDemoMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft beige / warm off-white road terrain background
    final bgPaint = Paint()..color = const Color(0xFFF5F2EB);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Light green park zones
    final parkPaint = Paint()
      ..color = const Color(0xFFE5F2DF)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.10, w * 0.24, h * 0.32),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.68, h * 0.44, w * 0.26, h * 0.34),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.72, h * 0.12, w * 0.20, h * 0.22),
        const Radius.circular(8),
      ),
      parkPaint,
    );

    // 3. Grid roadway networks
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final thinRoadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(-10, h * 0.38), Offset(w + 10, h * 0.42), roadPaint);
    canvas.drawLine(Offset(-10, h * 0.70), Offset(w + 10, h * 0.66), roadPaint);
    canvas.drawLine(Offset(w * 0.28, -10), Offset(w * 0.30, h + 10), roadPaint);
    canvas.drawLine(Offset(w * 0.78, -10), Offset(w * 0.74, h + 10), roadPaint);

    canvas.drawLine(
      Offset(w * 0.08, h * 0.15),
      Offset(w * 0.52, h * 0.62),
      thinRoadPaint,
    );
    canvas.drawLine(
      Offset(w * 0.42, h * 0.18),
      Offset(w * 0.92, h * 0.68),
      thinRoadPaint,
    );
    canvas.drawLine(
      Offset(w * 0.12, h * 0.88),
      Offset(w * 0.86, h * 0.24),
      thinRoadPaint,
    );

    // 4. Curving River
    final riverPaint = Paint()
      ..color = const Color(0xFF86CDFA)
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final riverPath = Path()
      ..moveTo(w * 0.46, -10)
      ..cubicTo(w * 0.48, h * 0.22, w * 0.54, h * 0.34, w * 0.50, h * 0.48)
      ..cubicTo(w * 0.45, h * 0.64, w * 0.28, h * 0.76, w * 0.16, h + 10);
    canvas.drawPath(riverPath, riverPaint);

    // 5. User radar location dot
    final userX = w * 0.48;
    final userY = h * 0.48;

    final pulsePaint = Paint()
      ..color = const Color(0xFF007D83).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(userX, userY), 20, pulsePaint);

    final dotPaint = Paint()
      ..color = const Color(0xFF007D83)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(userX, userY), 6, dotPaint);

    final dotBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(Offset(userX, userY), 6, dotBorder);

    // 6. Relief Centre marker (green pin)
    final markerCenter = Offset(w * 0.50, h * 0.35);
    final shadowPaint = Paint()
      ..color = const Color(0xFF071B4D).withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(
      Offset(markerCenter.dx, markerCenter.dy + 2),
      14,
      shadowPaint,
    );

    final markerBgPaint = Paint()
      ..color = const Color(0xFF2ED573)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(markerCenter, 13.5, markerBgPaint);

    final markerBorderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(markerCenter, 13.5, markerBorderPaint);

    // White icon inside marker
    final iconPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final iconRoof = Path()
      ..moveTo(markerCenter.dx, markerCenter.dy - 6)
      ..lineTo(markerCenter.dx + 5, markerCenter.dy - 1)
      ..lineTo(markerCenter.dx - 5, markerCenter.dy - 1)
      ..close();
    canvas.drawPath(iconRoof, iconPaint);

    final iconBase = Rect.fromCenter(
      center: Offset(markerCenter.dx, markerCenter.dy + 3),
      width: 7,
      height: 6,
    );
    canvas.drawRect(iconBase, iconPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 8),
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
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.donations,
        area: widget.area,
        onDonationsTap: _openDonations,
        onProfileTap: _openProfile,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return RescueLinkSecondaryHeader(
      title: 'Offer Supplies (Step 1 of 3)',
      onBack: () => Navigator.of(context).pop(),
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
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.donations,
        area: widget.area,
        onDonationsTap: () {},
        onProfileTap: _openProfile,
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
}

// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

class DonorProfileData {
  static const String defaultPhotoAsset =
      'assets/images/rescuelink/rescuelink_icon_donors.png';

  DonorProfileData({
    required this.displayName,
    required this.contactPhone,
    required this.email,
    required this.preferredLanguage,
    required this.district,
    this.personalAddress = 'No. 26, Vaddukoddai, Jaffna 41000',
    this.donationUpdatesEnabled = true,
    this.needAlertsEnabled = true,
    this.photoAsset = defaultPhotoAsset,
    this.isAuthenticated = false,
  });

  String displayName;
  String contactPhone;
  String email;
  String preferredLanguage;
  String district;
  String personalAddress;
  bool donationUpdatesEnabled;
  bool needAlertsEnabled;
  String photoAsset;
  bool isAuthenticated;

  static final DonorProfileData current = DonorProfileData(
    displayName: 'Joash',
    contactPhone: '0771234528',
    email: '',
    preferredLanguage: 'English',
    district: 'Jaffna',
    personalAddress: 'No. 26, Vaddukoddai, Jaffna 41000',
    donationUpdatesEnabled: true,
    needAlertsEnabled: true,
    photoAsset: defaultPhotoAsset,
    isAuthenticated: false,
  );

  static void resetForTesting() {
    current.displayName = 'Joash';
    current.contactPhone = '0771234528';
    current.email = '';
    current.preferredLanguage = 'English';
    current.district = 'Jaffna';
    current.personalAddress = 'No. 26, Vaddukoddai, Jaffna 41000';
    current.donationUpdatesEnabled = true;
    current.needAlertsEnabled = true;
    current.photoAsset = defaultPhotoAsset;
    current.isAuthenticated = false;
  }

  static String maskPhone(String phone) {
    final compact = phone.replaceAll(RegExp(r'[\s\-]'), '');
    if (compact.length >= 7) {
      return '${compact.substring(0, 3)}••••${compact.substring(compact.length - 3)}';
    }
    return phone;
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
  static const List<String> _languageOptions = [
    'English',
    'Sinhala (සිංහල)',
    'Tamil (தமிழ்)',
  ];

  void _openEditProfile() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const EditDonorProfileScreen(),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  void _openDonations() {
    if (widget.onDonations != null) {
      widget.onDonations!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MyDonationsScreen(
          area: DonorProfileData.current.district,
          onNotifications: widget.onNotifications,
          onProfile: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _openLanguagePicker() {
    final profile = DonorProfileData.current;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Language',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final lang in _languageOptions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      lang,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    trailing: profile.preferredLanguage == lang
                        ? const Icon(Icons.check_circle_rounded, color: _teal)
                        : null,
                    onTap: () {
                      setState(() {
                        profile.preferredLanguage = lang;
                      });
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openNotificationPreferences() {
    final profile = DonorProfileData.current;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notification Preferences',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _teal,
                      title: const Text(
                        'Donation updates',
                        style: TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      value: profile.donationUpdatesEnabled,
                      onChanged: (val) {
                        setSheetState(() {
                          profile.donationUpdatesEnabled = val;
                        });
                        setState(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _teal,
                      title: const Text(
                        'Need alerts',
                        style: TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      value: profile.needAlertsEnabled,
                      onChanged: (val) {
                        setSheetState(() {
                          profile.needAlertsEnabled = val;
                        });
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _notificationSummary(DonorProfileData profile) {
    final parts = <String>[];
    if (profile.donationUpdatesEnabled) parts.add('Donation updates');
    if (profile.needAlertsEnabled) parts.add('need alerts');
    if (parts.isEmpty) return 'Notifications off';
    final joined = parts.join(', ');
    return joined[0].toUpperCase() + joined.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final profile = DonorProfileData.current;

    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RescueLinkHeaderLogo(),
                    const SizedBox(height: 16),
                    const Text(
                      'My Profile',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildProfileHeroRow(profile),
                    const SizedBox(height: 18),
                    _buildProfileCard(
                      icon: Icons.phone_rounded,
                      title: 'Contact number',
                      subtitle: DonorProfileData.maskPhone(
                        profile.contactPhone,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildProfileCard(
                      icon: Icons.home_rounded,
                      title: 'Personal Address',
                      subtitle: profile.personalAddress,
                    ),
                    const SizedBox(height: 12),
                    _buildProfileCard(
                      icon: Icons.language_rounded,
                      title: 'Language',
                      subtitle: profile.preferredLanguage,
                      showChevron: true,
                      onTap: _openLanguagePicker,
                    ),
                    const SizedBox(height: 12),
                    _buildProfileCard(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notification preferences',
                      subtitle: _notificationSummary(profile),
                      showChevron: true,
                      onTap: _openNotificationPreferences,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.profile,
        area: profile.district,
        onDonationsTap: _openDonations,
        onProfileTap: () {},
      ),
    );
  }

  Widget _buildProfileHeroRow(DonorProfileData profile) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18081344),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              profile.photoAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const ColoredBox(
                color: Color(0xFFE2FAF7),
                child: Icon(Icons.person_rounded, color: _teal, size: 38),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFF009B89),
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      profile.district,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: _openEditProfile,
          icon: const Icon(
            Icons.edit_outlined,
            size: 16,
            color: Color(0xFF009B89),
          ),
          label: const Text(
            'Edit Profile',
            style: TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF009B89), width: 1.2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const StadiumBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard({
    required IconData icon,
    required String title,
    required String subtitle,
    bool showChevron = false,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10081344),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2FAF7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: const Color(0xFF009B89), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showChevron)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF009B89),
                    size: 24,
                  ),
              ],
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
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late String _selectedDistrict;
  late final String _originalPhone;

  static const _tealGreen = Color(0xFF0A9396);
  static const _fieldBorder = Color(0xFFBCEBE5);
  static const _fieldFill = Color(0xFFF7FDFC);

  static const List<String> _allDistricts = [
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

  @override
  void initState() {
    super.initState();
    final profile = DonorProfileData.current;
    _nameController = TextEditingController(text: profile.displayName);
    _originalPhone = profile.contactPhone;
    _phoneController = TextEditingController(
      text: DonorProfileData.maskPhone(profile.contactPhone),
    );
    _addressController = TextEditingController(text: profile.personalAddress);
    _selectedDistrict = _allDistricts.contains(profile.district)
        ? profile.district
        : 'Jaffna';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Full name must be at least 2 characters.'),
            backgroundColor: Color(0xFFC53030),
          ),
        );
      return;
    }

    final typedPhone = _phoneController.text.trim();
    final maskedOriginal = DonorProfileData.maskPhone(_originalPhone);
    final phoneChanged = typedPhone != maskedOriginal;

    final profile = DonorProfileData.current;
    profile.displayName = name;
    if (!phoneChanged) {
      profile.contactPhone = _originalPhone;
    }
    profile.district = _selectedDistrict;
    profile.personalAddress = _addressController.text.trim();

    if (phoneChanged) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Phone number change requires verification. Contact number was not updated.',
            ),
            backgroundColor: Color(0xFFC53030),
          ),
        );
    }

    Navigator.of(context).pop();
  }

  void _onChangePhoto() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Photo change requires account verification. Not available in offline mode.',
          ),
        ),
      );
  }

  Future<void> _pickDistrict() async {
    final picked = await showSriLankaDistrictPicker(
      context,
      selectedDistrict: _selectedDistrict,
    );
    if (picked != null && picked != _selectedDistrict) {
      setState(() => _selectedDistrict = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = DonorProfileData.current;
    return Scaffold(
      backgroundColor: const Color(0xFFD6F0FC),
      body: RescueLinkSecondaryBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header: back + logo
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildBackButton(context),
                          const SizedBox(width: 10),
                          const Expanded(child: RescueLinkHeaderLogo()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // "Edit Profile" heading
                    const Text(
                      'Edit Profile',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Profile photo
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _onChangePhoto,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 4,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x280A6D78),
                                        blurRadius: 14,
                                        offset: Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      profile.photoAsset,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, e, s) => Container(
                                        color: const Color(0xFFD6F0FC),
                                        child: const Icon(
                                          Icons.person_rounded,
                                          size: 60,
                                          color: _teal,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 2,
                                  right: 2,
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF20A87C),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: _onChangePhoto,
                            icon: const Icon(
                              Icons.camera_alt_rounded,
                              size: 18,
                              color: _tealGreen,
                            ),
                            label: const Text(
                              'Change Profile Photo',
                              style: TextStyle(
                                color: _tealGreen,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: _tealGreen,
                                width: 1.5,
                              ),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Form card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE1F1F0)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x140A6D78),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Full Name
                          _fieldLabel(
                            icon: Icons.person_outline_rounded,
                            label: 'Full Name',
                          ),
                          const SizedBox(height: 6),
                          _buildTextField(
                            controller: _nameController,
                            hint: 'Your full name',
                          ),
                          const SizedBox(height: 16),
                          // Contact Number
                          _fieldLabel(
                            icon: Icons.phone_outlined,
                            label: 'Contact Number',
                          ),
                          const SizedBox(height: 6),
                          _buildTextField(
                            controller: _phoneController,
                            hint: '077',
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Change requires verification.',
                            style: TextStyle(
                              color: Color(0xFF7A8899),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // District
                          _fieldLabel(
                            icon: Icons.location_on_outlined,
                            label: 'District',
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: _pickDistrict,
                            child: Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: _fieldFill,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _fieldBorder),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _selectedDistrict,
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: _tealGreen,
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Personal Address
                          _fieldLabel(
                            icon: Icons.home_outlined,
                            label: 'Personal Address',
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _addressController,
                            maxLines: 3,
                            minLines: 3,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: 'No. 26, Vaddukoddai, Jaffna 41000',
                              hintStyle: const TextStyle(
                                color: Color(0xFFAABBC8),
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: _fieldFill,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _fieldBorder,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _fieldBorder,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _tealGreen,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Save Changes button
                    SizedBox(
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _saveProfile,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 22,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0A9396),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: const Color(0x440A9396),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: RescueLinkDonorBottomNav(
        activeTab: RescueLinkDonorTab.profile,
        area: DonorProfileData.current.district,
        onProfileTap: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(Icons.arrow_back_rounded, color: _navy, size: 22),
      ),
    );
  }

  Widget _fieldLabel({required IconData icon, required String label}) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF0A9396), size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF0A9396),
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        color: _navy,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFAABBC8), fontSize: 14),
        filled: true,
        fillColor: _fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _tealGreen, width: 1.5),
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
