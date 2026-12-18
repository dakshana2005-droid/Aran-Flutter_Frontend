import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/location/device_location_service.dart';
import 'donation_backend_api_repository.dart';
import '../home/repositories/rescue_profile_repository.dart';
import '../home/services/rescue_account_profile_sync.dart';
import 'donor_l10n.dart';
import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import '../widgets/rescuelink_validators.dart';
import 'donation_summary_pdf.dart';
import 'donor_notifications_screen.dart';
import 'pdf_downloader.dart';
import 'pickup_request_status_screen.dart';
import 'pickup_verification_screen.dart';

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
    this.allDistricts = false,
  });

  final Set<String> selectedItems;
  final bool continueDonation;
  final String? area;

  /// True when the donor chose "All" districts for the needs list.
  final bool allDistricts;
}

/// District picker option that lists relief needs from every district.
const String kAllDistrictsOption = 'All';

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
    this.allDistricts = false,
  });

  /// Show needs from every district ("All") instead of [area] only.
  final bool allDistricts;

  static List<DonationNeedItem> getNeedsForDistrict(String district) =>
      _DonationNeedsScreenState._getNeedsForDistrict(district);

  static List<DonationNeedItem> getHomeNeedsForDistrict(String district) =>
      _DonationNeedsScreenState._getHomeNeedsForDistrict(district);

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
  // "All" only changes the needs list; donations keep using [_currentArea].
  bool _allDistricts = false;
  String get _needsArea => _allDistricts ? kAllDistrictsOption : _currentArea;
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

  static const List<String> _homeCategories = [
    'Food packs',
    'Drinking water',
    'Clothing Supplies',
  ];

  static const List<String> _seeMoreCategories = [
    'First Aid Kits & Medical Supplies',
    'Sleeping Supplies',
    'Baby Care Supplies',
    'Hygiene Equipment',
    'Sanitary Care Packs',
    'Mosquito Nets',
    'Temporary Shelter Kits',
  ];

  static List<_Need> _getHomeNeedsForDistrict(String district) {
    final live = _liveNeedsForDistrict(district);
    if (live != null) return live.take(3).toList();
    return _buildCategoryNeedsForDistrict(district, _homeCategories);
  }

  static List<_Need> _getNeedsForDistrict(String district) {
    final live = _liveNeedsForDistrict(district);
    if (live != null) return live.skip(3).toList();
    if (district == 'Mannar') {
      return _needs;
    }

    return _buildCategoryNeedsForDistrict(district, _seeMoreCategories);
  }

  static List<_Need> _buildCategoryNeedsForDistrict(
    String district,
    List<String> categories,
  ) {
    final seeds = _districtSeedsFor(district);
    final seedByTitle = <String, _DistrictNeedSeed>{
      for (final seed in seeds) seed.title.trim().toLowerCase(): seed,
    };

    return categories.map((categoryTitle) {
      final base = _DonationItemCatalog.find(categoryTitle);
      final seed = seedByTitle[categoryTitle.trim().toLowerCase()];
      return _Need(
        title: base.title,
        quantity: seed?.quantity ?? 'Assistance needed',
        asset: base.asset,
        fallback: base.fallback,
        unit: base.unit,
        defaultQuantity: seed?.defaultQuantity ?? base.defaultQuantity,
        location: '$district Sample Centre (Demo)',
        badgeBg: base.badgeBg,
        badgeFg: base.badgeFg,
      );
    }).toList();
  }

  static List<_DistrictNeedSeed> _districtSeedsFor(String district) {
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

    return districtProfiles[district] ??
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
  }

  @override
  void initState() {
    super.initState();
    _currentArea = widget.area;
    _allDistricts = widget.allDistricts;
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
          content: DText(text),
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
      allDistricts: _allDistricts,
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
                                  for (final need in _getNeedsForDistrict(
                                    _needsArea,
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
                                          DText(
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
                        child: DText(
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
            onTap: () {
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
            },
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
            onTap: () {
              if (widget.onProfile != null) {
                widget.onProfile!();
                return;
              }
              Navigator.of(context).push(
                instantDonorRoute(
                  (context) => DonorProfileScreen(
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
              top: 18,
              bottom: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const DText(
                    'Nearby Needs',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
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
                DText(
                  _needsArea,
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
                        DText(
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
                              child: DText(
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
                      child: DText(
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
            Flexible(
              child: DText(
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

  void _openHome() {
    Navigator.of(context).popUntil((r) => r.isFirst);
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
      instantDonorRoute(
        (context) => DonorProfileScreen(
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
  bool includeAll = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return DonorModuleTheme(
        child: DistrictPickerSheet(
          selectedDistrict: selectedDistrict,
          districts: includeAll
              ? const [kAllDistrictsOption, ...kSriLankaDistricts]
              : kSriLankaDistricts,
          onSelect: (selected) {
            Navigator.of(context).pop(selected);
          },
        ),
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
      child: Material(
        type: MaterialType.transparency,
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
                    const DText(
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
                      hintText: donorTr('Search 25 Sri Lankan districts...'),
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
                          child: DText(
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
                          final isSelected =
                              district == widget.selectedDistrict;

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 2.5),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFD9F5FA)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Material(
                              type: MaterialType.transparency,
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
                                title: DText(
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
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================

/// Catalog card title for a relief item, so live needs reuse the existing
/// card images. Unknown items keep their own name.
String _liveCatalogTitle(String name, String category) {
  final t = '$name $category'.toLowerCase();
  if (t.contains('water')) return 'Drinking water';
  if (t.contains('first aid') || t.contains('medic')) {
    return 'First Aid Kits & Medical Supplies';
  }
  if (t.contains('baby')) return 'Baby Care Supplies';
  if (t.contains('sanitary')) return 'Sanitary Care Packs';
  if (t.contains('hygiene') || t.contains('soap')) return 'Hygiene Equipment';
  if (t.contains('mosquito') || t.contains('net')) return 'Mosquito Nets';
  if (t.contains('shelter') || t.contains('tent') || t.contains('tarp')) {
    return 'Temporary Shelter Kits';
  }
  if (t.contains('blanket') || t.contains('sleep') || t.contains('mat')) {
    return 'Sleeping Supplies';
  }
  if (t.contains('cloth')) return 'Clothing Supplies';
  if (t.contains('food') || t.contains('rice') || t.contains('ration')) {
    return 'Food packs';
  }
  return name.trim();
}

/// Needs built from approved relief requests on the server, for the selected
/// district (most needed first). Null outside live donor mode, so previews keep
/// their sample needs.
List<DonationNeedItem>? _liveNeedsForDistrict(String district) {
  if (!DonorModeSession.isLive) return null;
  final needs = DonorModeSession.liveNeeds;
  if (needs == null) return const [];
  final d = district.trim().toLowerCase();
  final allDistricts = district == kAllDistrictsOption;
  final totals = <String, double>{};
  final units = <String, String>{};
  final places = <String, String>{};
  for (final need in needs) {
    if (!allDistricts &&
        (d.isEmpty || !need.area.toLowerCase().contains(d))) {
      continue;
    }
    for (final item in need.items) {
      final title = _liveCatalogTitle(item.name, item.category);
      totals[title] = (totals[title] ?? 0) + item.quantity;
      units.putIfAbsent(title, () => item.unit);
      places.putIfAbsent(title, () => need.area);
    }
  }
  final ordered = totals.keys.toList()
    ..sort((a, b) => totals[b]!.compareTo(totals[a]!));
  return [
    for (final title in ordered)
      () {
        final base = _DonationItemCatalog.find(title);
        final q = totals[title]!;
        final qty = q == q.roundToDouble()
            ? q.toInt().toString()
            : q.toStringAsFixed(1);
        return DonationNeedItem(
          title: base.title,
          quantity: '$qty ${units[title]} needed',
          asset: base.asset,
          fallback: base.fallback,
          unit: base.unit,
          defaultQuantity: base.defaultQuantity,
          location: places[title]!,
          badgeBg: base.badgeBg,
          badgeFg: base.badgeFg,
        );
      }(),
  ];
}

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
      asset: 'assets/images/rescuelink/rescuelink_i_have_supplies_card (1).png',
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
    this.deliveryId,
    this.donationId,
    this.deliveryItemIds = const {},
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
  final String? deliveryId;

  /// Backend donation id once the donation was saved on the server.
  final String? donationId;
  final Map<String, String> deliveryItemIds;
  final bool isSubmittedToBackend;
  final String submissionStatus;
  final String supplyReadiness;
  final DateTime? expectedReadyDate;
  final String? foodPackType;
  final String? expectedFoodReadyTime;

  /// The same pledge with the server delivery (volunteer task) id filled in.
  /// A pledge rebuilt from the server after a refresh has no delivery id, and
  /// the donor's pickup code can only be issued for a delivery.
  DonationPledge copyWithDelivery(
    String deliveryId,
    Map<String, String> itemIds,
  ) => DonationPledge(
    area: area,
    reliefCentre: reliefCentre,
    items: items,
    fulfillmentType: fulfillmentType,
    scheduledSlot: scheduledSlot,
    donorName: donorName,
    contactPhone: contactPhone,
    pickupAddress: pickupAddress,
    isAnonymous: isAnonymous,
    specialNotes: specialNotes,
    createdAt: createdAt,
    referenceId: referenceId,
    deliveryId: deliveryId,
    donationId: donationId,
    deliveryItemIds: deliveryItemIds.isEmpty ? itemIds : deliveryItemIds,
    isSubmittedToBackend: isSubmittedToBackend,
    submissionStatus: submissionStatus,
    supplyReadiness: supplyReadiness,
    expectedReadyDate: expectedReadyDate,
    foodPackType: foodPackType,
    expectedFoodReadyTime: expectedFoodReadyTime,
  );

  DonationPledge copyWithStatus(String status) => DonationPledge(
    area: area,
    reliefCentre: reliefCentre,
    items: items,
    fulfillmentType: fulfillmentType,
    scheduledSlot: scheduledSlot,
    donorName: donorName,
    contactPhone: contactPhone,
    pickupAddress: pickupAddress,
    isAnonymous: isAnonymous,
    specialNotes: specialNotes,
    createdAt: createdAt,
    referenceId: referenceId,
    deliveryId: deliveryId,
    donationId: donationId,
    deliveryItemIds: deliveryItemIds,
    isSubmittedToBackend: isSubmittedToBackend,
    submissionStatus: status,
    supplyReadiness: supplyReadiness,
    expectedReadyDate: expectedReadyDate,
    foodPackType: foodPackType,
    expectedFoodReadyTime: expectedFoodReadyTime,
  );

  /// A pledge rebuilt from a donation saved on the server (e.g. after the app
  /// was reopened and the in-memory list is empty).
  factory DonationPledge.fromServer(DonationRecord record, {String area = ''}) {
    final profile = DonorProfileData.current;
    return DonationPledge(
      area: area,
      reliefCentre: record.volunteerCollection
          ? 'Volunteer pickup'
          : 'Relief centre drop-off',
      items: [
        for (final item in record.items)
          () {
            final need = _DonationItemCatalog.find(item.name);
            return DonationItemPledge(
              title: item.name,
              asset: need.asset,
              fallback: need.fallback,
              unit: item.unit,
              targetQuantity: need.quantity,
              quantity: item.quantity,
            );
          }(),
      ],
      fulfillmentType: record.volunteerCollection
          ? DonationFulfillmentType.pickup
          : DonationFulfillmentType.dropOff,
      scheduledSlot: '',
      donorName: profile.displayName,
      contactPhone: profile.contactPhone,
      pickupAddress: null,
      isAnonymous: false,
      specialNotes: '',
      createdAt: record.createdAt,
      referenceId: DonationBackendApiRepository.referenceOf(record.id),
      donationId: record.id,
      isSubmittedToBackend: true,
      submissionStatus: record.label,
    );
  }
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
    if (_pledges.any((p) => p.referenceId == pledge.referenceId)) return;
    _pledges.insert(0, pledge);
  }

  void upsertPledge(DonationPledge pledge) {
    final index = _pledges.indexWhere(
      (p) => p.referenceId == pledge.referenceId,
    );
    if (index >= 0) {
      _pledges[index] = pledge;
    } else {
      _pledges.insert(0, pledge);
    }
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
    this.reliefCentre,
  });

  final String area;
  final List<String> selectedItemTitles;
  final String? reliefCentre;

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
  String? _pickupAddressError;
  String? _pickupPhoneError;
  final TextEditingController _notesController = TextEditingController();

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
    'New / Sealed',
    'Good Condition',
    'Gently Used',
  ];

  List<String> _conditionsForItem(String title) {
    final lower = title.toLowerCase();
    final isConsumableOrMedical =
        lower.contains('food') ||
        lower.contains('water') ||
        lower.contains('baby') ||
        lower.contains('formula') ||
        lower.contains('diaper') ||
        lower.contains('hygiene') ||
        lower.contains('sanitary') ||
        lower.contains('first aid') ||
        lower.contains('medical') ||
        lower.contains('medicine');
    if (isConsumableOrMedical) {
      return const ['New / Sealed'];
    }
    return _conditionOptions;
  }

  @override
  void initState() {
    super.initState();
    _selectedDistrict = widget.area.trim().isEmpty
        ? 'Mannar'
        : widget.area.trim();
    // Start from the donor's saved address (live donor mode); previews keep
    // their sample address.
    final savedAddress = DonorProfileData.current.personalAddress.trim();
    _addressController.text = DonorModeSession.isLive
        ? (savedAddress == 'Not added yet' ? '' : savedAddress)
        : 'Main Street, $_selectedDistrict';

    final titles = <String>[];
    for (final title in widget.selectedItemTitles) {
      if (!titles.any((t) => t.toLowerCase() == title.toLowerCase())) {
        titles.add(title);
      }
    }

    final live = _liveNeedsForDistrict(widget.area) ?? const [];
    _items = titles.map((title) {
      final info = _DonationItemCatalog.find(title);
      final liveNeed = live.where(
        (n) => n.title.toLowerCase() == info.title.toLowerCase(),
      );
      return DonationItemPledge(
        title: info.title,
        asset: info.asset,
        fallback: info.fallback,
        unit: info.unit,
        targetQuantity: liveNeed.isNotEmpty
            ? liveNeed.first.quantity
            : info.quantity,
        quantity: 0,
        condition: '',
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
    _notesController.dispose();
    super.dispose();
  }

  bool get _allQuantitiesValid {
    if (_items.isEmpty) return false;
    for (final item in _items) {
      final text = _quantityControllers[item.title]?.text.trim() ?? '';
      final parsed = int.tryParse(text);
      if (parsed == null || parsed < 1) return false;
    }
    return true;
  }

  bool get _allConditionsSelected {
    if (_items.isEmpty) return false;
    for (final item in _items) {
      final effective = item.condition == 'Brand New / Sealed'
          ? 'New / Sealed'
          : item.condition.trim();
      if (effective.isEmpty) return false;
    }
    return true;
  }

  bool get _canProceed => _allQuantitiesValid && _allConditionsSelected;

  String? _quantityErrorFor(DonationItemPledge item) {
    final text = _quantityControllers[item.title]?.text.trim() ?? '';
    final interacted = _hasInteractedWithField[item.title] == true;
    if (text.isEmpty) {
      return (_isSubmittedAttempted || interacted)
          ? 'Please enter quantity'
          : null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed < 1) {
      return 'Minimum quantity is 1';
    }
    return null;
  }

  void _proceedToReview() {
    setState(() {
      _isSubmittedAttempted = true;
    });

    if (_fulfillment == DonationFulfillmentType.pickup) {
      final addressError = RescueLinkValidators.address(
        _addressController.text,
        required: true,
      );
      // The volunteer must be able to call the donor.
      final phoneError =
          DonorModeSession.isLive &&
              RescueLinkValidators.phone(
                    DonorProfileData.current.contactPhone,
                  ) !=
                  null
          ? 'Add a valid phone number in your donor profile '
                '(Profile → Edit Profile). The volunteer needs it to reach you.'
          : null;
      setState(() {
        _pickupAddressError = addressError == 'Enter the address.'
            ? 'Enter a pickup address in $_selectedDistrict.'
            : addressError;
        _pickupPhoneError = phoneError;
      });
      if (addressError != null || phoneError != null) return;
    }

    final formValid = _formKey.currentState?.validate() ?? true;
    if (!formValid || !_canProceed) {
      return;
    }

    final validPledgedItems = <DonationItemPledge>[];
    for (final item in _items) {
      final text = _quantityControllers[item.title]?.text.trim() ?? '';
      final parsed = int.tryParse(text);
      if (parsed == null || parsed < 1) {
        return;
      }
      item.quantity = parsed;
      validPledgedItems.add(item);
    }

    final profile = DonorProfileData.current;
    final authorizedProfilePhone =
        profile.isAuthenticated && profile.contactPhone.trim().isNotEmpty
        ? profile.contactPhone.trim()
        : '';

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
          (widget.reliefCentre != null &&
              widget.reliefCentre!.trim().isNotEmpty)
          ? widget.reliefCentre!.trim()
          : '${_buildReliefCentreTitle(_selectedDistrict)} (Demonstration Centre)',
      items: validPledgedItems,
      fulfillmentType: _fulfillment,
      scheduledSlot: scheduledSlot,
      donorName: _isAnonymous
          ? 'Anonymous Donor (Identity Protected)'
          : (_nameController.text.trim().isEmpty
                ? 'Kind Donor'
                : _nameController.text.trim()),
      contactPhone: authorizedProfilePhone.isNotEmpty
          ? authorizedProfilePhone
          : (_fulfillment == DonationFulfillmentType.pickup
                ? 'Pending verified contact (Offline Demo)'
                : 'Protected (Drop-off)'),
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
      expectedReadyDate: null,
      foodPackType: null,
      expectedFoodReadyTime: null,
    );

    Navigator.of(context).push(
      instantDonorRoute((context) => DonationReviewScreen(pledge: pledge)),
    );
  }

  void _showAddItemDialog() {
    final available = _DonationItemCatalog.catalog.where((c) {
      return !_items.any((i) => i.title.toLowerCase() == c.title.toLowerCase());
    }).toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: DText('All catalog items are already added.')),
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
        return DonorModuleTheme(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DText(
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
                          title: DText(
                            need.title,
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: DText(need.quantity),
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
                                  condition: '',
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
                        const SizedBox(height: 12),
                        _buildNotesCard(),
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
              const DText(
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
                      DText(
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
            if (i < _items.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(DonationItemPledge item) {
    final quantityError = _quantityErrorFor(item);
    final hasError = quantityError != null;
    final activeBorderColor = hasError ? Colors.redAccent : _borderMint;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F7F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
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
                child: DText(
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
                      borderSide: BorderSide(color: activeBorderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: activeBorderColor,
                        width: hasError ? 1.5 : 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: hasError ? Colors.redAccent : _teal,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.5,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.5,
                      ),
                    ),
                    errorStyle: const TextStyle(fontSize: 0, height: 0),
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
                    if (text.isEmpty) {
                      return 'Please enter quantity';
                    }
                    final parsed = int.tryParse(text);
                    if (parsed == null || parsed < 1) {
                      return 'Minimum quantity is 1';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 52,
                child: DText(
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
          if (quantityError != null) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: DText(
                quantityError,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          const DText(
            'Item Condition:',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (context) {
              final options = _conditionsForItem(item.title);
              final effectiveCondition = item.condition == 'Brand New / Sealed'
                  ? 'New / Sealed'
                  : item.condition.trim();
              final showConditionError =
                  effectiveCondition.isEmpty &&
                  (_isSubmittedAttempted ||
                      _hasInteractedWithField[item.title] == true);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options.map((opt) {
                      final isSel = effectiveCondition == opt;
                      return ChoiceChip(
                        label: DText(opt),
                        selected: isSel,
                        checkmarkColor: _teal,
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
                          horizontal: 10,
                          vertical: 0,
                        ),
                      );
                    }).toList(),
                  ),
                  if (showConditionError) ...[
                    const SizedBox(height: 4),
                    const DText(
                      'Please select item condition',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              );
            },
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
              DText(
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
                  subtitle: DonorModeSession.isLive
                      ? 'A volunteer collects it from you'
                      : 'Simulated volunteer pick-up',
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
              onChanged: (_) {
                if (_pickupAddressError != null) {
                  setState(() => _pickupAddressError = null);
                }
              },
              decoration: InputDecoration(
                errorText: _pickupAddressError,
                errorMaxLines: 2,
                labelText: DonorModeSession.isLive
                    ? 'Pick-up Address'
                    : 'Pick-up Address (Simulated)',
                hintText:
                    'Enter your address or landmark in $_selectedDistrict',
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
            if (_pickupPhoneError != null) ...[
              const SizedBox(height: 8),
              DText(
                _pickupPhoneError!,
                style: const TextStyle(
                  color: Color(0xFFC53030),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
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
              DText(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              DText(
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
              DText(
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
              child: DText(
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
          const DText(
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
              hintText: donorTr('e.g. Expiry date: Dec 2027, packed in sealed cartons, requires cool dry storage'),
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
    final enabled = _canProceed;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: enabled ? const Color(0xFF00646D) : const Color(0xFF94A3B8),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: const Color(0xFF00646D).withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: enabled ? _proceedToReview : null,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.9),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: const DText(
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

  static bool _submitting = false;

  /// Saves the donation on the server (when a live session exists) so a volunteer
  /// task is created for pickups. Falls back to the local demo store only when
  /// there is no app session at all (isolated previews).
  Future<void> _submitPledge(BuildContext context) async {
    if (_submitting) return;
    _submitting = true;
    try {
      var current = pledge;
      final container = _liveContainer(context);
      if (container != null) {
        try {
          current = await _saveOnServer(container, pledge);
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: DText(_submitErrorMessage(error))),
          );
          return;
        }
      }
      if (!context.mounted) return;
      DemonstrationDonationStore.instance.addPledge(current);

      if (current.fulfillmentType == DonationFulfillmentType.pickup) {
        PickupWorkflowStore.instance.stateFor(current);
        Navigator.of(context).push(
          instantDonorRoute(
            (context) => PickupRequestStatusScreen(pledge: current),
          ),
        );
        return;
      }

      Navigator.of(context).push(
        instantDonorRoute(
          (context) => DonationConfirmationScreen(pledge: current),
        ),
      );
    } finally {
      _submitting = false;
    }
  }

  static ProviderContainer? _liveContainer(BuildContext context) {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  static String _submitErrorMessage(Object error) {
    if (error is StateError) return error.message;
    if (error is AppException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Could not save your donation. Please try again.';
  }

  static bool _validPhone(String raw) =>
      RescueLinkValidators.phone(raw) == null;

  Future<DonationPledge> _saveOnServer(
    ProviderContainer container,
    DonationPledge pledge,
  ) async {
    final api = container.read(donationBackendApiRepositoryProvider);
    final isPickup = pledge.fulfillmentType == DonationFulfillmentType.pickup;

    final profilePhone = DonorProfileData.current.contactPhone.trim();
    final phone = _validPhone(profilePhone)
        ? RescueLinkValidators.compactPhone(profilePhone)
        : (_validPhone(pledge.contactPhone)
              ? RescueLinkValidators.compactPhone(pledge.contactPhone)
              : '');
    if (phone.isEmpty) {
      throw StateError(
        'Add a valid mobile number in your donor profile '
        '(Profile → Edit Profile) first.',
      );
    }

    String? needId;
    double? latitude;
    double? longitude;
    if (isPickup) {
      final needs = await api.reliefNeeds();
      if (needs.isEmpty) {
        throw StateError(
          'There are no approved relief requests to deliver to right now.',
        );
      }
      final district = pledge.area.trim().toLowerCase();
      final matching = needs
          .where(
            (n) =>
                district.isNotEmpty &&
                n.area.toLowerCase().contains(district),
          )
          .toList();
      final pledged = {
        for (final item in pledge.items) item.title.toLowerCase(),
      };
      // Prefer a need in the donor's district that asks for these items.
      final wanted = matching.where(
        (n) => n.items.any(
          (i) => pledged.contains(
            _liveCatalogTitle(i.name, i.category).toLowerCase(),
          ),
        ),
      );
      needId = (wanted.isNotEmpty
              ? wanted.first
              : (matching.isNotEmpty ? matching.first : needs.first))
          .id;
      try {
        final fix = await DeviceLocationService().getCurrent();
        latitude = fix.latitude;
        longitude = fix.longitude;
      } catch (_) {
        throw StateError(
          'Turn on location so a volunteer can find your pickup point.',
        );
      }
    }

    final donationId = await api.createDonation(
      donorName: pledge.isAnonymous ? 'Donor' : pledge.donorName,
      donorPhone: phone,
      collectionAddress: (pledge.pickupAddress ?? '').trim().isNotEmpty
          ? pledge.pickupAddress!.trim()
          : pledge.reliefCentre,
      latitude: latitude,
      longitude: longitude,
      volunteerCollection: isPickup,
      reliefRequestId: needId,
      items: [
        for (final item in pledge.items)
          {
            'category': DonationBackendApiRepository.categoryOf(item.title),
            'name': item.title,
            'quantity': item.quantity,
            'unitOfMeasurement': item.unit.trim().isEmpty ? 'items' : item.unit,
          },
      ],
    );

    String? deliveryId;
    var itemIds = const <String, String>{};
    if (isPickup) {
      final task = await api.donationTask(donationId);
      deliveryId = task?.taskId;
      itemIds = task?.itemIdsByName ?? itemIds;
    }
    return DonationPledge(
      area: pledge.area,
      reliefCentre: pledge.reliefCentre,
      items: pledge.items,
      fulfillmentType: pledge.fulfillmentType,
      scheduledSlot: pledge.scheduledSlot,
      donorName: pledge.donorName,
      contactPhone: phone,
      pickupAddress: pledge.pickupAddress,
      isAnonymous: pledge.isAnonymous,
      specialNotes: pledge.specialNotes,
      createdAt: pledge.createdAt,
      referenceId: DonationBackendApiRepository.referenceOf(donationId),
      deliveryId: deliveryId,
      donationId: donationId,
      deliveryItemIds: itemIds,
      isSubmittedToBackend: true,
      submissionStatus: 'Submitted',
      supplyReadiness: pledge.supplyReadiness,
      expectedReadyDate: pledge.expectedReadyDate,
      foodPackType: pledge.foodPackType,
      expectedFoodReadyTime: pledge.expectedFoodReadyTime,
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
                      _buildFulfillmentSummaryCard(),
                      const SizedBox(height: 12),
                      _buildItemsListCard(),
                      if (pledge.specialNotes.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildSpecialNotesCard(),
                      ],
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
          const DText(
            'Donation Destination',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final district = pledge.area.trim();
              final rawCentre = pledge.reliefCentre.trim();
              final cleanCentre = rawCentre
                  .replaceAll(
                    RegExp(
                      r'\s*\((?:Demonstration|Sample)\s+Centre\)\s*',
                      caseSensitive: false,
                    ),
                    '',
                  )
                  .trim();
              final isDemoRecord = !pledge.isSubmittedToBackend;
              final isPendingCentre =
                  cleanCentre.isEmpty ||
                  cleanCentre.toLowerCase() == 'pending coordination';
              final displayCentre =
                  (isDemoRecord && isPendingCentre && district.isNotEmpty)
                  ? '$district Relief Centre'
                  : (cleanCentre.isNotEmpty
                        ? cleanCentre
                        : (district.isNotEmpty && isDemoRecord
                              ? '$district Relief Centre'
                              : 'Pending coordination'));

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FAF9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD5F0EE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DText(
                      displayCentre,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _teal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DText(
                      district.isNotEmpty
                          ? '$district District, Sri Lanka'
                          : 'Sri Lanka',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _teal,
                      ),
                    ),
                  ],
                ),
              );
            },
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
              const DText(
                'Selected Supplies',
                style: TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              DText(
                '${pledge.items.length} Selected',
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
                        DText(
                          item.title,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        DText(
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
                    child: DText(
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
          const DText(
            'Handover Details',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (isPickup) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F7F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DText(
                    'Volunteer Pick-up',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _teal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DText(
                    'Supply Readiness: ${pledge.scheduledSlot}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _teal,
                    ),
                  ),
                  if (pledge.pickupAddress != null) ...[
                    const SizedBox(height: 6),
                    DText(
                      'Address: ${pledge.pickupAddress}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _teal,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F7F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DText(
                    'Drop-off at Relief Centre',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DText(
                    'Supply Readiness: ${pledge.scheduledSlot}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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

  Widget _buildSpecialNotesCard() {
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
          const DText(
            'Special Instructions / Handling Notes',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          DText(
            pledge.specialNotes.trim(),
            style: const TextStyle(color: _secondary, fontSize: 13),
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
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                SizedBox(width: 8),
                DText(
                  'Confirm Donation',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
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
          child: const DText(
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
  bool _isDownloadingPdf = false;

  Future<void> _downloadSummaryPdf() async {
    if (_isDownloadingPdf) return;
    setState(() => _isDownloadingPdf = true);

    try {
      final bytes = await buildDonationSummaryPdfBytes(
        pledge: widget.pledge,
        selectedDistrict: _selectedDistrict,
      );
      final rawRef = widget.pledge.referenceId.trim().isEmpty
          ? 'DRAFT'
          : widget.pledge.referenceId.trim();
      final safeRef = rawRef.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final fileName = 'RescueLink_Donation_$safeRef.pdf';
      await savePdfBytes(bytes, fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Saved $fileName'),
            backgroundColor: _teal,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Could not generate PDF summary: $e'),
            backgroundColor: const Color(0xFFC53030),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isDownloadingPdf = false);
      }
    }
  }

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
      title: 'Donation Summary',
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
                    DText(
                      'Relief Centres Map',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    DText(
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
              const DText(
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
                        DText(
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
                      DText(
                        '$cleanDistrict Relief Centre',
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      DText(
                        '$cleanDistrict (Demonstration Centre)',
                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      const DText(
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
                          DText(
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
                            child: DText(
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
            label: const DText(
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
              const DText(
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
                child: const DText(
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
          DText(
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
              DText(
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
    final rawReliefCentre =
        _selectedDistrict.trim().isNotEmpty &&
            _selectedDistrict != widget.pledge.area
        ? '$_selectedDistrict Relief Centre (Sample Centre)'
        : widget.pledge.reliefCentre;
    final reliefCentreName = rawReliefCentre
        .replaceAll('(Demonstration Centre)', '(Sample Centre)')
        .replaceAll('Demonstration Centre', 'Sample Centre');

    final handoverLabel =
        widget.pledge.fulfillmentType == DonationFulfillmentType.dropOff
        ? 'Drop-off at Centre'
        : 'Volunteer Pick-up';

    final readinessLabel = widget.pledge.supplyReadiness.trim().isNotEmpty
        ? widget.pledge.supplyReadiness.trim()
        : widget.pledge.scheduledSlot;

    final submissionLabel = widget.pledge.isSubmittedToBackend
        ? (widget.pledge.submissionStatus.trim().isEmpty
              ? 'Submitted'
              : widget.pledge.submissionStatus.trim())
        : 'Not Submitted';

    final statusLower = widget.pledge.submissionStatus.toLowerCase();
    final isDelivered =
        statusLower.contains('deliver') && !statusLower.contains('not deliver');
    final deliveryLabel = isDelivered ? 'Delivered' : 'Not Delivered';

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
          const DText(
            'Donation Overview',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 16),
          _overviewRow(label: 'Relief Destination', value: reliefCentreName),
          const SizedBox(height: 12),
          _overviewRow(label: 'Handover Method', value: handoverLabel),
          const SizedBox(height: 12),
          _overviewRow(label: 'Supply Readiness', value: readinessLabel),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          DText(
            'Donation Items (${widget.pledge.items.length})',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < widget.pledge.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: DText(
                    widget.pledge.items[i].title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DText(
                  '${widget.pledge.items[i].quantity} ${widget.pledge.items[i].unit}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _teal,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: DText(
                  'Submission Status:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DText(
                submissionLabel,
                style: TextStyle(
                  fontSize: 13,
                  color: widget.pledge.isSubmittedToBackend ? _teal : _amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: DText(
                  'Delivery Status:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DText(
                deliveryLabel,
                style: TextStyle(
                  fontSize: 13,
                  color: isDelivered ? _teal : _amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!widget.pledge.isSubmittedToBackend) ...[
            const SizedBox(height: 16),
            const DText(
              'Offline demonstration record',
              style: TextStyle(
                fontSize: 12.5,
                color: _secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _overviewRow({required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: DText(
            '$label:',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: DText(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _navy,
            ),
          ),
        ),
      ],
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
            onPressed: _isDownloadingPdf ? null : _downloadSummaryPdf,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isDownloadingPdf)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.download_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                const SizedBox(width: 8),
                const DText(
                  'Download Donation Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              instantDonorRoute(
                (context) => MyDonationsScreen(area: _selectedDistrict),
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
              DText(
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

class _OfferSupplyItemEntry {
  _OfferSupplyItemEntry({
    String initialName = '',
    String initialQuantity = '',
    this.selectedUnit = 'packs',
    this.selectedCondition = '',
  }) : nameController = TextEditingController(text: initialName),
       quantityController = TextEditingController(text: initialQuantity),
       customUnitController = TextEditingController();

  final TextEditingController nameController;
  final TextEditingController quantityController;
  final TextEditingController customUnitController;
  String selectedUnit;
  String selectedCondition;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    customUnitController.dispose();
  }
}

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
      asset: 'assets/images/rescuelink/need_food_packs_final.png',
      fallback: Icons.inventory_2_outlined,
      defaultUnit: 'packs',
      examples: 'Rice, dhal, canned fish, biscuits, dry rations',
    ),
    SupplyCategory(
      name: 'Drinking Water',
      defaultItemName: 'Drinking water',
      asset: 'assets/images/rescuelink/need_drinking_water_final.png',
      fallback: Icons.water_drop_outlined,
      defaultUnit: 'litres (L)',
      examples: 'Bottled water (1L, 5L), purification tablets',
    ),
    SupplyCategory(
      name: 'Clothing & Apparel',
      defaultItemName: 'Clothing Supplies',
      asset: 'assets/images/rescuelink/need_clothing_supplies_final.png',
      fallback: Icons.checkroom,
      defaultUnit: 'sets',
      examples: 'Clean clothes, rainwear, footwear, sarongs',
    ),
    SupplyCategory(
      name: 'Medical Supplies',
      defaultItemName: 'First Aid Kits & Medical Supplies',
      asset: 'assets/images/rescuelink/need_first_aid_final.png',
      fallback: Icons.medical_services_outlined,
      defaultUnit: 'kits',
      examples: 'Bandages, antiseptic, paracetamol, ORS packets',
    ),
    SupplyCategory(
      name: 'Hygiene & Sanitation',
      defaultItemName: 'Hygiene Equipment',
      asset: 'assets/images/rescuelink/need_hygiene_final.png',
      fallback: Icons.soap_outlined,
      defaultUnit: 'kits',
      examples: 'Soap, toothbrushes, sanitary napkins, disinfectants',
    ),
    SupplyCategory(
      name: 'Sleeping & Bedding',
      defaultItemName: 'Sleeping Supplies',
      asset: 'assets/images/rescuelink/need_sleeping_supplies_final.png',
      fallback: Icons.bed_outlined,
      defaultUnit: 'sets',
      examples: 'Mats, blankets, bedsheets, mosquito nets',
    ),
    SupplyCategory(
      name: 'Baby Care',
      defaultItemName: 'Baby Care Supplies',
      asset: 'assets/images/rescuelink/need_baby_care_final.png',
      fallback: Icons.child_care,
      defaultUnit: 'packs',
      examples: 'Infant milk formula, diapers, baby wipes, baby clothes',
    ),
  ];

  static const List<String> _conditionOptions = [
    'New / Sealed',
    'Good Condition',
    'Gently Used',
  ];

  List<String> _conditionsForOfferEntry(_OfferSupplyItemEntry entry) {
    final lowerName = entry.nameController.text.trim().toLowerCase();
    final requiresSealedPackaging =
        lowerName.contains('food') ||
        lowerName.contains('ration') ||
        lowerName.contains('rice') ||
        lowerName.contains('biscuit') ||
        lowerName.contains('milk') ||
        lowerName.contains('water') ||
        lowerName.contains('drink') ||
        lowerName.contains('beverage') ||
        lowerName.contains('baby') ||
        lowerName.contains('formula') ||
        lowerName.contains('diaper') ||
        lowerName.contains('hygiene') ||
        lowerName.contains('sanitary') ||
        lowerName.contains('soap') ||
        lowerName.contains('toothbrush') ||
        lowerName.contains('toothpaste') ||
        lowerName.contains('first aid') ||
        lowerName.contains('medical') ||
        lowerName.contains('medicine') ||
        lowerName.contains('bandage') ||
        lowerName.contains('antiseptic');
    if (requiresSealedPackaging) {
      return const ['New / Sealed'];
    }
    return _conditionOptions;
  }

  static const List<String> _unitOptions = [
    'packs',
    'sets',
    'kits',
    'boxes',
    'items',
    'kg',
    'litres (L)',
    'grams (g)',
    'bags',
    'pairs',
    'pieces (pcs)',
    'cartons',
    'tins',
    'rolls',
    'bundles',
    'sachets',
    'tubes',
    'dozens',
    'trays',
    'other',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late SupplyCategory _selectedCategory;
  final List<_OfferSupplyItemEntry> _itemEntries = [];

  DonationFulfillmentType _fulfillment = DonationFulfillmentType.dropOff;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;
  bool _isSubmittedAttempted = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.first;
    _itemEntries.add(
      _OfferSupplyItemEntry(
        initialName: '',
        initialQuantity: '',
        selectedUnit: _selectedCategory.defaultUnit,
        selectedCondition: '',
      ),
    );
    final savedAddress = DonorProfileData.current.personalAddress.trim();
    _addressController = TextEditingController(
      text: DonorModeSession.isLive
          ? (savedAddress == 'Not added yet' ? '' : savedAddress)
          : 'Main Street, ${widget.area}',
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    for (final entry in _itemEntries) {
      entry.dispose();
    }
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _itemEntries.add(_OfferSupplyItemEntry());
    });
  }

  void _removeItem(int index) {
    if (_itemEntries.length <= 1 || index < 0 || index >= _itemEntries.length) {
      return;
    }
    late final _OfferSupplyItemEntry removed;
    setState(() {
      removed = _itemEntries.removeAt(index);
    });
    removed.dispose();
  }

  void _onCategorySelected(SupplyCategory category) {
    setState(() {
      _selectedCategory = category;
      if (_itemEntries.isNotEmpty) {
        final first = _itemEntries.first;
        final currentText = first.nameController.text.trim();
        final isPreviousDefault = _categories.any(
          (c) => c.defaultItemName == currentText,
        );
        if (currentText.isEmpty || isPreviousDefault) {
          first.nameController.text = category.defaultItemName;
        }
        first.selectedUnit = category.defaultUnit;
        first.customUnitController.clear();
      }
    });
  }

  bool get _canProceed {
    if (_itemEntries.isEmpty) return false;
    for (final entry in _itemEntries) {
      if (entry.nameController.text.trim().isEmpty) return false;
      final qty = int.tryParse(entry.quantityController.text.trim());
      if (qty == null || qty < 1) return false;
      if (entry.selectedUnit == 'other' &&
          entry.customUnitController.text.trim().isEmpty) {
        return false;
      }
      final options = _conditionsForOfferEntry(entry);
      final cond = entry.selectedCondition == 'Brand New / Sealed'
          ? 'New / Sealed'
          : entry.selectedCondition.trim();
      if (cond.isEmpty || !options.contains(cond)) return false;
    }
    if (_fulfillment == DonationFulfillmentType.pickup &&
        _addressController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  void _proceedToReview() {
    setState(() => _isSubmittedAttempted = true);
    if (!_formKey.currentState!.validate() || !_canProceed) {
      return;
    }

    final itemPledges = _itemEntries.map((entry) {
      final parsedQuantity =
          int.tryParse(entry.quantityController.text.trim()) ?? 1;
      final effectiveUnit = entry.selectedUnit == 'other'
          ? entry.customUnitController.text.trim()
          : entry.selectedUnit;

      final itemTitle = entry.nameController.text.trim();
      final catalogMatch = _DonationItemCatalog.find(itemTitle);
      final resolvedAsset =
          catalogMatch.title.toLowerCase() == itemTitle.toLowerCase()
          ? catalogMatch.asset
          : _selectedCategory.asset;
      final resolvedFallback =
          catalogMatch.title.toLowerCase() == itemTitle.toLowerCase()
          ? catalogMatch.fallback
          : _selectedCategory.fallback;

      return DonationItemPledge(
        title: itemTitle,
        asset: resolvedAsset,
        fallback: resolvedFallback,
        unit: effectiveUnit,
        targetQuantity: 'Donor Offered Supply',
        quantity: parsedQuantity,
        condition: entry.selectedCondition,
      );
    }).toList();

    final randomIdSuffix = (1000 + Random().nextInt(9000)).toString();

    final profile = DonorProfileData.current;
    final verifiedPhone = profile.isAuthenticated
        ? profile.contactPhone.trim()
        : '';

    final pledge = DonationPledge(
      area: widget.area,
      reliefCentre: 'Pending coordination',
      items: itemPledges,
      fulfillmentType: _fulfillment,
      scheduledSlot:
          _fulfillment == DonationFulfillmentType.pickup &&
              verifiedPhone.isEmpty
          ? 'Pending verified contact for pickup'
          : 'Pending coordination',
      donorName: 'Anonymous Donor',
      contactPhone: verifiedPhone,
      pickupAddress: _fulfillment == DonationFulfillmentType.pickup
          ? _addressController.text.trim()
          : null,
      isAnonymous: true,
      specialNotes: _notesController.text.trim(),
      createdAt: DateTime.now(),
      referenceId: 'DEMO-OFFER-2026-$randomIdSuffix',
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Offline Demo)',
    );

    Navigator.of(context).push(
      instantDonorRoute((context) => DonationReviewScreen(pledge: pledge)),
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
      instantDonorRoute(
        (context) => MyDonationsScreen(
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
      instantDonorRoute(
        (context) => DonorProfileScreen(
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
                        for (int i = 0; i < _itemEntries.length; i++) ...[
                          _buildItemDetailsCard(i, _itemEntries[i]),
                          const SizedBox(height: 12),
                        ],
                        _buildAddItemButton(),
                        const SizedBox(height: 14),
                        _buildFulfillmentCard(),
                        const SizedBox(height: 14),
                        _buildNotesCard(),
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
      title: 'Offer Supplies',
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildAddItemButton() {
    return OutlinedButton(
      onPressed: _addItem,
      style: OutlinedButton.styleFrom(
        foregroundColor: _teal,
        backgroundColor: Colors.white,
        side: const BorderSide(color: _teal, width: 1.5),
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const DText(
        '+ Add Item',
        style: TextStyle(
          color: _teal,
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildItemDetailsCard(int index, _OfferSupplyItemEntry entry) {
    return Container(
      key: ValueKey(entry),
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
              Expanded(
                child: DText(
                  _itemEntries.length > 1
                      ? 'Item Details & Quantity (${index + 1})'
                      : 'Item Details & Quantity',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_itemEntries.length > 1)
                IconButton(
                  onPressed: () => _removeItem(index),
                  tooltip: donorTr('Remove item'),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFC53030),
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: entry.nameController,
            onChanged: (_) => setState(() {
              final allowed = _conditionsForOfferEntry(entry);
              final normalized = entry.selectedCondition == 'Brand New / Sealed'
                  ? 'New / Sealed'
                  : entry.selectedCondition.trim();
              if (normalized.isNotEmpty && !allowed.contains(normalized)) {
                entry.selectedCondition = '';
              }
            }),
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              labelText: donorTr('Item Name / Description *'),
              hintText: donorTr('Enter item name'),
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
                  controller: entry.quantityController,
                  onChanged: (_) => setState(() {}),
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
                    labelText: donorTr('Quantity *'),
                    hintText: donorTr('Enter quantity'),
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
                  menuMaxHeight: 320,
                  initialValue: entry.selectedUnit,
                  items: _unitOptions.map((unit) {
                    return DropdownMenuItem<String>(
                      value: unit,
                      child: DText(
                        unit,
                        style: const TextStyle(fontSize: 14, color: _navy),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        entry.selectedUnit = val;
                        if (entry.selectedUnit != 'other') {
                          entry.customUnitController.clear();
                        }
                      });
                    }
                  },
                  decoration: InputDecoration(
                    labelText: donorTr('Unit'),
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
          if (entry.selectedUnit == 'other') ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: entry.customUnitController,
              decoration: InputDecoration(
                labelText: donorTr('Enter Unit'),
                hintText: donorTr('e.g. cans, barrels, pallets'),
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
                if (entry.selectedUnit == 'other' &&
                    (val == null || val.trim().isEmpty)) {
                  return 'Please enter a unit';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 14),
          const DText(
            'Item Condition:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (context) {
              final options = _conditionsForOfferEntry(entry);
              final effectiveCondition =
                  entry.selectedCondition == 'Brand New / Sealed'
                  ? 'New / Sealed'
                  : entry.selectedCondition.trim();
              final showConditionError =
                  _isSubmittedAttempted && effectiveCondition.isEmpty;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: options.map((opt) {
                      final isSel = effectiveCondition == opt;
                      return ChoiceChip(
                        label: DText(opt),
                        selected: isSel,
                        checkmarkColor: _teal,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSel ? _teal : const Color(0xFFD6EAE7),
                        ),
                        onSelected: (_) =>
                            setState(() => entry.selectedCondition = opt),
                        selectedColor: _mint,
                        labelStyle: TextStyle(
                          color: isSel ? _navy : _secondary,
                          fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),
                  if (showConditionError) ...[
                    const SizedBox(height: 4),
                    const DText(
                      'Please select item condition',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              );
            },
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
          const DText(
            'Proposed Handover & Relief Hub',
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
                labelText: DonorModeSession.isLive
                    ? 'Pick-up Address *'
                    : 'Pick-up Address (Simulated) *',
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
                if (_fulfillment != DonationFulfillmentType.pickup) {
                  return null;
                }
                final error = RescueLinkValidators.address(
                  val ?? '',
                  required: true,
                );
                return error == 'Enter the address.'
                    ? 'Pickup address is required'
                    : error;
              },
            ),
            if (!DonorProfileData.current.isAuthenticated ||
                DonorProfileData.current.contactPhone.trim().isEmpty) ...[
              const SizedBox(height: 8),
              const DText(
                'Verified contact information in My Profile is required for actual pickup coordination.',
                style: TextStyle(
                  fontSize: 12,
                  color: _secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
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
              DText(
                title,
                style: TextStyle(
                  color: selected ? _navy : _secondary,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              DText(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _secondary),
              ),
            ],
          ),
        ),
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
          const DText(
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
              hintText: donorTr('e.g. Expiry date: Dec 2027, packed in sealed cartons, requires cool dry storage'),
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
    final enabled = _canProceed;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: enabled
            ? const LinearGradient(colors: [Color(0xFF098F96), _teal])
            : null,
        color: enabled ? null : const Color(0xFF94A3B8),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x220A6D78),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: enabled ? _proceedToReview : null,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.9),
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const DText(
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
    this.initialTabIndex = 1,
  });

  final String area;
  final VoidCallback? onNotifications;
  final VoidCallback? onOfferSupplies;
  final VoidCallback? onProfile;
  final List<DonationPledge>? customPledges;
  final int initialTabIndex;

  @override
  State<MyDonationsScreen> createState() => _MyDonationsScreenState();
}

class _MyDonationsScreenState extends State<MyDonationsScreen> {
  late int _selectedTab; // 1 = Active, 2 = History (the "Donations" tab was removed)
  String? _downloadingRefId;

  Future<void> _downloadPickupSummaryPdf(
    DonationPledge pledge,
    PickupWorkflowState pickupState,
  ) async {
    if (_downloadingRefId != null) return;
    setState(() => _downloadingRefId = pledge.referenceId);

    try {
      final district = pledge.area.trim().isNotEmpty
          ? pledge.area.trim()
          : widget.area;
      final bytes = await buildDonationSummaryPdfBytes(
        pledge: pledge,
        selectedDistrict: district,
        pickupState: pickupState,
      );
      final rawRef = pledge.referenceId.trim().isEmpty
          ? 'DRAFT'
          : pledge.referenceId.trim();
      final safeRef = rawRef.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final fileName = 'RescueLink_Donation_$safeRef.pdf';
      await savePdfBytes(bytes, fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Saved $fileName'),
            backgroundColor: _teal,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DText('Could not generate PDF summary: $e'),
            backgroundColor: const Color(0xFFC53030),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _downloadingRefId = null);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex.clamp(1, 2);
    if (widget.customPledges == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncFromServer());
    }
  }

  /// Merges the donor's saved donations from the server into the list, so it
  /// survives an app restart and shows server-side progress (e.g. Delivered).
  Future<void> _syncFromServer() async {
    if (!mounted) return;
    final ProviderContainer container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return; // isolated preview without an app session
    }
    final List<DonationRecord> records;
    try {
      records = await container
          .read(donationBackendApiRepositoryProvider)
          .myDonations();
    } catch (_) {
      return; // keep showing the local list when offline
    }
    final store = DemonstrationDonationStore.instance;
    for (final record in records.reversed) {
      DonationPledge? local;
      for (final p in store.pledges) {
        if (p.donationId == record.id) {
          local = p;
          break;
        }
      }
      if (local == null) {
        store.upsertPledge(DonationPledge.fromServer(record, area: widget.area));
      } else if (record.isFinal || local.submissionStatus == 'Submitted') {
        store.upsertPledge(local.copyWithStatus(record.label));
      }
    }
    if (mounted) setState(() {});
  }

  List<DonationPledge> get _pledges {
    final source =
        widget.customPledges ?? DemonstrationDonationStore.instance.pledges;
    final seen = <String>{};
    return [
      for (final p in source)
        if (seen.add(p.referenceId)) p,
    ];
  }

  bool _isHistoryPledge(DonationPledge pledge) {
    final statusLower = pledge.submissionStatus.toLowerCase();
    final isCancelled = statusLower.contains('cancel');
    final isDeliveredOrCompleted =
        (statusLower.contains('deliver') &&
            !statusLower.contains('not deliver')) ||
        statusLower.contains('complet');
    return isCancelled || isDeliveredOrCompleted;
  }

  List<DonationPledge> get _filteredPledges {
    final all = _pledges;
    return switch (_selectedTab) {
      1 => all.where((p) => !_isHistoryPledge(p)).toList(),
      2 => all.where(_isHistoryPledge).toList(),
      _ => all,
    };
  }

  String _formatDate(DateTime dt) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  String _cleanReliefCentre(String raw) {
    return raw
        .replaceAll(
          RegExp(
            r'\s*\((?:Demonstration|Sample)\s+Centre\)\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }

  void _openOfferSupplies() {
    if (widget.onOfferSupplies != null) {
      widget.onOfferSupplies!();
      return;
    }
    Navigator.of(context)
        .push(
          instantDonorRoute(
            (context) => OfferSuppliesScreen(
              area: widget.area,
              onNotifications: widget.onNotifications,
              onProfile: widget.onProfile,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  void _openBrowseNeeds() {
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _trackDonation(DonationPledge pledge) {
    if (pledge.fulfillmentType == DonationFulfillmentType.pickup) {
      final state = PickupWorkflowStore.instance.stateFor(pledge);
      final target = state.stage == PickupStage.pendingConfirmation
          ? PickupRequestStatusScreen(pledge: pledge)
          : PickupVerificationScreen(pledge: pledge);
      Navigator.of(context)
          .push(instantDonorRoute((context) => target))
          .then((_) {
            if (mounted) setState(() {});
          });
      return;
    }
    Navigator.of(context)
        .push(
          instantDonorRoute(
            (context) => DonationConfirmationScreen(pledge: pledge),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  void _showSavedCollectionPhoto(Uint8List bytes, String referenceId) {
    showDialog<void>(
      context: context,
      builder: (ctx) => DonorModuleTheme(
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: DText(
            'Collection Photo • $referenceId',
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const DText(
                'Close',
                style: TextStyle(color: _teal, fontWeight: FontWeight.w700),
              ),
            ),
          ],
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
          area: widget.area,
          onNotifications: widget.onNotifications,
          onDonations: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiblePledges = _filteredPledges;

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
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  110 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 12),
                    _buildTabSwitcher(),
                    const SizedBox(height: 14),
                    if (visiblePledges.isEmpty)
                      _buildEmptyState()
                    else
                      _buildRecordsList(visiblePledges),
                  ],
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

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD6EEF0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E081344),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildTabButton(label: 'Active', index: 1),
          _buildTabButton(label: 'History', index: 2),
        ],
      ),
    );
  }

  Widget _buildTabButton({required String label, required int index}) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: Material(
        color: isSelected ? _teal : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (_selectedTab != index) {
              setState(() => _selectedTab = index);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: DText(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? Colors.white : _navy,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Back',
                child: Material(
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
                            color: _navy.withValues(alpha: 0.1),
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
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RescueLinkHeaderLogo(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const DText(
            'My Donations',
            style: TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final emptyTitle = switch (_selectedTab) {
      1 => 'No Active Donations',
      2 => 'No donation history yet.',
      _ => 'No Donation Records Yet',
    };
    final emptySubtitle = switch (_selectedTab) {
      1 => 'Pending requests, awaiting pickup, and in-transit donations appear here.',
      2 => 'Completed, delivered, and cancelled donations will appear here.',
      _ => 'You haven\'t pledged any donations or offered supplies during this session.',
    };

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
                DText(
                  emptyTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                DText(
                  emptySubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _secondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                // Only an offline (not signed-in) donor sees the demo note.
                if (!DonorProfileData.current.isAuthenticated) ...[
                  const SizedBox(height: 8),
                  const DText(
                    'Offline demo mode — drafts are marked "Not Submitted".',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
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
                    child: const DText(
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
                      DText(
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
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final pledge in pledges) ...[
            _buildDonationCard(pledge),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildDonationCard(DonationPledge pledge) {
    final isPickup = pledge.fulfillmentType == DonationFulfillmentType.pickup;
    final pickupState = isPickup
        ? PickupWorkflowStore.instance.findState(pledge.referenceId)
        : null;

    final cleanCentre = _cleanReliefCentre(pledge.reliefCentre);
    final destinationText = cleanCentre.isNotEmpty
        ? cleanCentre
        : '${pledge.area} Relief Centre';

    final readinessText = pledge.supplyReadiness.trim().isNotEmpty
        ? pledge.supplyReadiness.trim()
        : pledge.scheduledSlot;

    final handoverText = isPickup
        ? 'Volunteer Pick-up'
        : 'Drop-off at Relief Centre';

    final statusLower = pledge.submissionStatus.toLowerCase();
    final isDelivered =
        statusLower.contains('deliver') && !statusLower.contains('not deliver');
    final deliveryText = isPickup
        ? (pickupState?.deliveryStatusLabel ??
              (isDelivered ? 'Delivered' : 'Not Delivered'))
        : (isDelivered ? 'Delivered' : 'Not Delivered');

    final showCompactDemoTag = !pledge.isSubmittedToBackend;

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
            children: [
              Expanded(
                child: DText(
                  pledge.referenceId,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: _navy,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (showCompactDemoTag) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const DText(
                    'Offline Demo',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, color: _teal, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: DText(
                  _formatDate(pledge.createdAt),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: _teal, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: DText(
                  destinationText,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F9FC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                for (int i = 0; i < pledge.items.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 14, color: Color(0xFFE1EEF4)),
                  _buildItemSummaryRow(pledge.items[i]),
                ],
              ],
            ),
          ),
          const Divider(height: 22, color: Color(0xFFE6F2F4)),
          _buildAlignedMetricRow(
            icon: isPickup
                ? Icons.local_shipping_outlined
                : Icons.storefront_outlined,
            label: 'Handover Method',
            value: handoverText,
            valueColor: _navy,
            valueWeight: FontWeight.w700,
          ),
          if (isPickup && (pledge.pickupAddress ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.home_outlined,
              label: 'Pickup Address',
              value: pledge.pickupAddress!.trim(),
              valueColor: _navy,
              valueWeight: FontWeight.w600,
            ),
          ],
          if (isPickup && pickupState != null) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.person_outline_rounded,
              label: 'Assigned Volunteer',
              value: pickupState.volunteer.name,
              valueColor: _navy,
              valueWeight: FontWeight.w600,
            ),
            if (pickupState.stage == PickupStage.collected) ...[
              const SizedBox(height: 8),
              _buildAlignedMetricRow(
                icon: Icons.verified_outlined,
                label: 'Verification',
                value: 'Verified',
                valueColor: _teal,
                valueWeight: FontWeight.w700,
              ),
              if (_selectedTab != 2 && pickupState.collectedAt != null) ...[
                const SizedBox(height: 8),
                _buildAlignedMetricRow(
                  icon: Icons.schedule_rounded,
                  label: 'Collected At',
                  value: _formatDate(pickupState.collectedAt!),
                  valueColor: _secondary,
                  valueWeight: FontWeight.w600,
                ),
              ],
            ],
            if (pickupState.collectionPhotoConsent &&
                pickupState.collectionPhotoBytes != null) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _showSavedCollectionPhoto(
                  pickupState.collectionPhotoBytes!,
                  pledge.referenceId,
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF9F8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBCEBE5)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          pickupState.collectionPhotoBytes!,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: DText(
                          'Collection Photo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                          ),
                        ),
                      ),
                      const DText(
                        'View Photo',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _teal,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: _teal,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
          if (_selectedTab != 2) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.inventory_2_outlined,
              label: 'Supply Readiness',
              value: readinessText,
              valueColor: _teal,
              valueWeight: FontWeight.w700,
            ),
          ],
          if (_selectedTab == 1) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.sync_outlined,
              label: isPickup ? 'Pickup Status' : 'Collection Status',
              value: isPickup
                  ? (pickupState?.collectionStatusLabel ??
                        'Pending Volunteer Confirmation')
                  : (pledge.isSubmittedToBackend
                        ? pledge.submissionStatus
                        : 'Awaiting Drop-off (Offline Demo)'),
              valueColor: _navy,
              valueWeight: FontWeight.w600,
            ),
          ],
          if (_selectedTab != 2) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.event_note_outlined,
              label: 'Delivery',
              value: deliveryText,
              valueColor: _secondary,
              valueWeight: FontWeight.w600,
            ),
          ],
          if (_selectedTab == 2) ...[
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.check_circle_outline_rounded,
              label: 'Final Status',
              value: pledge.isSubmittedToBackend
                  ? pledge.submissionStatus
                  : '${pledge.submissionStatus} (Simulated)',
              valueColor: _navy,
              valueWeight: FontWeight.w700,
            ),
            const SizedBox(height: 8),
            _buildAlignedMetricRow(
              icon: Icons.event_available_outlined,
              label: 'Completed',
              value: _formatDate(pickupState?.collectedAt ?? pledge.createdAt),
              valueColor: _secondary,
              valueWeight: FontWeight.w600,
            ),
          ],
          if (isPickup &&
              pickupState != null &&
              pickupState.stage == PickupStage.collected &&
              pickupState.otpUsed) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF098F96), _teal],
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
                  onPressed: _downloadingRefId == pledge.referenceId
                      ? null
                      : () => _downloadPickupSummaryPdf(pledge, pickupState),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_downloadingRefId == pledge.referenceId)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      else
                        const Icon(
                          Icons.download_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: DText(
                          'Download Donation Summary',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (_selectedTab == 1) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _trackDonation(pledge),
                icon: const Icon(Icons.track_changes_rounded, size: 17),
                label: const DText(
                  'Track Donation',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemSummaryRow(DonationItemPledge item) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 50,
            height: 50,
            color: Colors.white,
            child: Image.asset(
              item.asset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Center(child: Icon(item.fallback, color: _teal, size: 24)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DText(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 2),
              DText(
                item.condition,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _secondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFCCFBF1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DText(
            '${item.quantity} ${item.unit}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: _teal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlignedMetricRow({
    required IconData icon,
    required String label,
    required String value,
    required Color valueColor,
    required FontWeight valueWeight,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _teal, size: 17),
        const SizedBox(width: 8),
        Expanded(
          flex: 5,
          child: DText(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: _secondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: DText(
            value,
            style: TextStyle(
              fontSize: 12.5,
              color: valueColor,
              fontWeight: valueWeight,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// PHASE 4A: DONOR PROFILE & AUTHENTICATION UI
// ============================================================================

/// Set while the donor screens are opened from the RescueLink profile, so the
/// donor profile can offer "Switch to User" (like switching accounts).
class DonorModeSession {
  DonorModeSession._();

  static VoidCallback? onSwitchToUser;

  /// True while a signed-in donor uses the real (server-backed) donor screens.
  static bool get isLive => onSwitchToUser != null;

  /// Approved relief needs from the server; null until loaded.
  static List<ReliefNeedModel>? liveNeeds;

  /// Loads the approved relief needs (live donor mode only).
  static Future<void> loadNeeds(BuildContext context) async {
    if (!isLive) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      liveNeeds = await container
          .read(donationBackendApiRepositoryProvider)
          .reliefNeeds();
    } catch (_) {
      liveNeeds ??= const [];
    }
  }
}

class DonorProfileData {
  static const String defaultPhotoAsset =
      'assets/images/rescuelink/rescuelink_icon_donors.png';
  static const String joashDemoPhotoAsset =
      'assets/images/rescuelink/joash.png';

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
    photoAsset: joashDemoPhotoAsset,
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
    current.photoAsset = joashDemoPhotoAsset;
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
        .push(instantDonorRoute((context) => const EditDonorProfileScreen()))
        .then((_) {
          if (mounted) setState(() {});
        });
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
      instantDonorRoute(
        (context) => MyDonationsScreen(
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
        return DonorModuleTheme(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DText(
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
                      title: DText(
                        lang,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      trailing:
                          donorProfileLanguage(profile.preferredLanguage) ==
                              donorProfileLanguage(lang)
                          ? const Icon(Icons.check_circle_rounded, color: _teal)
                          : null,
                      onTap: () {
                        setState(() {
                          profile.preferredLanguage = lang;
                        });
                        // One language for all of RescueLink (Donor pages too).
                        RescueProfileRepository.instance.setLanguage(
                          donorProfileLanguage(lang),
                        );
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                ],
              ),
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
        return DonorModuleTheme(
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const DText(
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
                        title: const DText(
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
                        title: const DText(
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
          ),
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
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  120 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RescueLinkHeaderLogo(),
                    const SizedBox(height: 16),
                    const DText(
                      'My Profile',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildProfileHeroRow(profile),
                    const SizedBox(height: 24),
                    _buildProfileCard(
                      icon: Icons.phone_rounded,
                      title: 'Contact number',
                      subtitle: profile.contactPhone.trim().isEmpty
                          ? 'Not added yet'
                          : DonorProfileData.maskPhone(profile.contactPhone),
                    ),
                    const SizedBox(height: 16),
                    _buildProfileCard(
                      icon: Icons.home_rounded,
                      title: 'Personal Address',
                      subtitle: profile.personalAddress,
                    ),
                    const SizedBox(height: 16),
                    _buildProfileCard(
                      icon: Icons.language_rounded,
                      title: 'Language',
                      subtitle: profile.preferredLanguage,
                      showChevron: true,
                      onTap: _openLanguagePicker,
                    ),
                    const SizedBox(height: 16),
                    _buildProfileCard(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notification preferences',
                      subtitle: _notificationSummary(profile),
                      showChevron: true,
                      onTap: _openNotificationPreferences,
                    ),
                    if (DonorModeSession.onSwitchToUser != null) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              DonorModeSession.onSwitchToUser?.call(),
                          icon: const Icon(
                            Icons.swap_horiz_rounded,
                            size: 20,
                            color: Color(0xFF009B89),
                          ),
                          label: const DText(
                            'Switch to User',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF009B89)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: Colors.white, width: 4),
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
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: Color(0xFFD6F0FC),
                  child: Icon(Icons.person_rounded, color: _teal, size: 60),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          DText(
            profile.displayName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _navy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFF009B89),
                size: 16,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: DText(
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
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _openEditProfile,
            icon: const Icon(
              Icons.edit_outlined,
              size: 17,
              color: Color(0xFF009B89),
            ),
            label: const DText(
              'Edit Profile',
              style: TextStyle(
                color: _navy,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF009B89), width: 1.2),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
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
                      DText(
                        title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      DText(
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
    _addressController = TextEditingController(
      text: profile.personalAddress == 'Not added yet'
          ? ''
          : profile.personalAddress,
    );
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

  String? _nameError;
  String? _phoneError;
  String? _addressError;

  bool _saving = false;

  Future<void> _saveProfile() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final typedPhone = _phoneController.text.trim();
    final maskedOriginal = DonorProfileData.maskPhone(_originalPhone);
    final phoneChanged = typedPhone != maskedOriginal;
    final address = _addressController.text.trim();

    // A volunteer pickup needs a reachable phone number, so it is required.
    final nameError = RescueLinkValidators.name(name);
    final phoneError = phoneChanged
        ? RescueLinkValidators.phone(typedPhone)
        : (_originalPhone.trim().isEmpty
              ? RescueLinkValidators.phone('')
              : null);
    final addressError = address == 'Not added yet'
        ? null
        : RescueLinkValidators.address(address);
    if (nameError != null || phoneError != null || addressError != null) {
      setState(() {
        _nameError = nameError;
        _phoneError = phoneError;
        _addressError = addressError;
      });
      return;
    }

    final newPhone = phoneChanged
        ? RescueLinkValidators.compactPhone(typedPhone)
        : _originalPhone;

    // Live donor mode: the name and mobile belong to the signed-in account.
    if (DonorModeSession.isLive) {
      _saving = true;
      final result = await saveRescueDetailsToAccount(
        context,
        name: name,
        mobile: newPhone,
      );
      _saving = false;
      if (!mounted) return;
      if (result == RescueAccountSaveResult.failed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: DText('Could not update your account. Please try again.'),
          ),
        );
        return;
      }
    }

    final profile = DonorProfileData.current;
    profile.displayName = name;
    profile.contactPhone = newPhone;
    profile.district = _selectedDistrict;
    profile.personalAddress = address.isEmpty ? 'Not added yet' : address;

    // Keep the RescueLink profile in step, so the details are there next time.
    if (DonorModeSession.isLive) {
      final current = RescueProfileRepository.instance.currentProfile;
      RescueProfileRepository.instance.updateProfile(
        current.copyWith(
          name: profile.displayName,
          contactNumber: profile.contactPhone,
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
          content: DText(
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
                    const DText(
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
                            label: const DText(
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
                            error: _nameError,
                            onChanged: () => _nameError = null,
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
                            hint: 'e.g. 0771234567',
                            keyboardType: TextInputType.phone,
                            error: _phoneError,
                            onChanged: () => _phoneError = null,
                          ),
                          const SizedBox(height: 4),
                          const DText(
                            'Shared with the volunteer who collects your donation.',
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
                                    child: DText(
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
                            onChanged: (_) {
                              if (_addressError != null) {
                                setState(() => _addressError = null);
                              }
                            },
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              errorText: _addressError,
                              errorMaxLines: 2,
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFC53030),
                                ),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFC53030),
                                  width: 1.5,
                                ),
                              ),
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
                        label: const DText(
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
        DText(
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
    String? error,
    VoidCallback? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: (_) {
        if (error != null && onChanged != null) setState(onChanged);
      },
      style: const TextStyle(
        color: _navy,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        errorText: error,
        errorMaxLines: 2,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFC53030)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFC53030), width: 1.5),
        ),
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
          content: DText(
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
                  DText(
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
                      child: DText(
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
                      label: const Center(child: DText('Sign In')),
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
                      label: const Center(child: DText('Register')),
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
                  labelText: donorTr('Password'),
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
                child: DText(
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
                child: const DText(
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
