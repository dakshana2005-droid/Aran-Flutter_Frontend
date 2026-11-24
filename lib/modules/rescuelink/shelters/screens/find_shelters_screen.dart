import 'package:flutter/material.dart';

import 'package:aran/core/constants/app_constants.dart';

import '../models/shelter_model.dart';

// ============================================================================
// FIND SHELTERS SCREEN
// ============================================================================

/// Screen displaying active safe zones and emergency shelters near the user.
///
/// NOTE: In accordance with project safety guidelines, the shelters displayed
/// are sample reference records from design reference E.png. They are prominently
/// labeled as demo data to avoid misrepresenting unverified facilities during disasters.
class FindSheltersScreen extends StatefulWidget {
  const FindSheltersScreen({super.key});

  @override
  State<FindSheltersScreen> createState() => _FindSheltersScreenState();
}

class _FindSheltersScreenState extends State<FindSheltersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ShelterModel> _filteredShelters = ShelterModel.demoShelters;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredShelters = ShelterModel.demoShelters;
      } else {
        _filteredShelters = ShelterModel.demoShelters.where((shelter) {
          final nameMatch = shelter.name.toLowerCase().contains(query);
          final locationMatch = shelter.locationArea.toLowerCase().contains(
            query,
          );
          final categoryMatch = shelter.category.toLowerCase().contains(query);
          final statusMatch = shelter.availabilityText.toLowerCase().contains(
            query,
          );
          return nameMatch || locationMatch || categoryMatch || statusMatch;
        }).toList();
      }
    });
  }

  void _showShelterDetails(ShelterModel shelter) {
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
                  SizedBox(
                    width: 70,
                    height: 60,
                    child: _buildShelterThumbnail(shelter),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shelter.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: RescueLinkColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${shelter.category} • ${shelter.locationArea}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF5A6B82),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildAvailabilityBadge(shelter),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFB45309),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Demo record for user interface reference. Not a confirmed emergency shelter.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Close'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RescueLinkColors.navy,
                        side: const BorderSide(color: Color(0xFFD4E5E9)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Sample route navigation simulated for demo shelter.',
                            ),
                            backgroundColor: RescueLinkColors.navy,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: const Text('Directions'),
                      style: FilledButton.styleFrom(
                        backgroundColor: RescueLinkColors.darkTeal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openFullMapDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 600),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.map_rounded,
                            color: RescueLinkColors.teal,
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Safe Zones Demo Map',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: RescueLinkColors.navy,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Text(
                      'Sample coordinates for interface demonstration only.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF92400E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _DemoMapPainter()),
                          ),
                          Positioned(
                            bottom: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: RescueLinkColors.teal,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Safe Zone Marker',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: RescueLinkColors.navy,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: Color(0xFF1E88E5),
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Simulated Location',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: RescueLinkColors.navy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _introSection(),
                        const SizedBox(height: 16),
                        _searchBar(),
                        const SizedBox(height: 16),
                        _mapContainer(),
                        const SizedBox(height: 22),
                        _safeZonesHeader(),
                        const SizedBox(height: 8),
                        _safetyDisclaimerBanner(),
                        const SizedBox(height: 14),
                        if (_filteredShelters.isEmpty)
                          _emptySearchResults()
                        else
                          ..._filteredShelters.map(
                            (shelter) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _shelterCard(shelter),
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
      ),
    );
  }

  // ==========================================================================
  // TOP NAVIGATION HEADER
  // ==========================================================================

  Widget _topHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // White rounded back button with teal arrow
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              elevation: 0,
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
                        color: const Color(0xFF071B4D).withValues(alpha: 0.04),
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
          Row(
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
        ],
      ),
    );
  }

  // ==========================================================================
  // FIND SHELTERS INTRODUCTION SECTION (MATCHING E.PNG)
  // ==========================================================================

  Widget _introSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Mint rounded square with teal pin containing white house
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFD2F1E9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFF007D83),
                    size: 38,
                  ),
                  Positioned(
                    top: 6,
                    child: Icon(
                      Icons.home_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Title & Subtitle
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Find Shelters',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: RescueLinkColors.navy,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Locate active safe zones near you.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A6B82),
                  ),
                ),
              ],
            ),
          ),

          // Right-side teal shelter illustration (HD transparent asset matching E.png)
          SizedBox(
            width: 95,
            height: 75,
            child: Image.asset(
              RescueLinkAssets.findShelters,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.holiday_village_rounded,
                  size: 52,
                  color: RescueLinkColors.teal,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SEARCH SECTION (PILL INPUT + TEAL ACTION BUTTON)
  // ==========================================================================

  Widget _searchBar() {
    return Row(
      children: [
        // Large rounded white search field with pill shape
        Expanded(
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: const Color(0xFFDDE7F0), width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF071B4D).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF7A8B9E),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(
                      fontSize: 14,
                      color: RescueLinkColors.navy,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by location or shelter name',
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF8A9BAE),
                        fontWeight: FontWeight.normal,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.clear_rounded,
                                size: 18,
                                color: Color(0xFF7A8B9E),
                              ),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Prominent rounded teal search button matching E.png
        Material(
          color: const Color(0xFF007D83),
          borderRadius: BorderRadius.circular(16),
          elevation: 0,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF007D83).withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // MAP CONTAINER (DEMO MAP MATCHING E.PNG)
  // ==========================================================================

  Widget _mapContainer() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F2EB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2EBE5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071B4D).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Detailed Road, River, and Park Vector Map Canvas
            Positioned.fill(child: CustomPaint(painter: _DemoMapPainter())),

            // Demo Map badge at top-left
            Positioned(
              left: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFD4E5E9)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: 13,
                      color: RescueLinkColors.darkTeal,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Demo Map',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: RescueLinkColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Expand / Fullscreen map button at top-right
            Positioned(
              right: 12,
              top: 10,
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _openFullMapDialog,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD4E5E9)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.crop_free_rounded,
                      color: RescueLinkColors.navy,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // ACTIVE SAFE ZONES HEADER & SAFETY DISCLAIMER
  // ==========================================================================

  Widget _safeZonesHeader() {
    return Text(
      'Active Safe Zones (${_filteredShelters.length})',
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: RescueLinkColors.navy,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _safetyDisclaimerBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Sample data from design reference — not verified active shelter availability.',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // SHELTER CARD WIDGET (SPACIOUS, UNTRUNCATED, MATCHING E.PNG)
  // ==========================================================================

  Widget _shelterCard(ShelterModel shelter) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showShelterDetails(shelter),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE8EFF5), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left thumbnail (spacious 92 x 74 px)
              SizedBox(
                width: 92,
                height: 74,
                child: _buildShelterThumbnail(shelter),
              ),
              const SizedBox(width: 14),

              // Right details:
              // Line 1: Title and Chevron
              // Line 2: Category Pill
              // Line 3: Distance and Availability Badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top: Title and Chevron
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            shelter.name,
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                              height: 1.2,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: RescueLinkColors.teal,
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Category pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F7FB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            shelter.categoryIcon,
                            size: 13,
                            color: RescueLinkColors.darkTeal,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              shelter.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: RescueLinkColors.darkTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Distance and Availability Badge row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: RescueLinkColors.teal,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  shelter.sampleDistance,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF5A6B82),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildAvailabilityBadge(shelter),
                      ],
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

  Widget _buildAvailabilityBadge(ShelterModel shelter) {
    if (shelter.isAvailable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F9F0),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: Color(0xFF107C41),
            ),
            SizedBox(width: 4),
            Text(
              'Available',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF107C41),
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_rounded, size: 15, color: Color(0xFFD97706)),
            SizedBox(width: 4),
            Text(
              'Limited',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD97706),
              ),
            ),
          ],
        ),
      );
    }
  }

  // ==========================================================================
  // SHELTER THUMBNAIL BUILDER (MATCHING SCENERY IN E.PNG)
  // ==========================================================================

  Widget _buildShelterThumbnail(ShelterModel shelter) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E9F0)),
        ),
        child: CustomPaint(
          size: const Size(92, 74),
          painter: _ShelterThumbnailPainter(shelter.id),
        ),
      ),
    );
  }

  Widget _emptySearchResults() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 42,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 10),
          Text(
            'No safe zones found for "$_searchQuery"',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try searching for "Kottawa", "Bokundara", or "Homagama".',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// VECTOR ARTWORK PAINTERS (MATCHING E.PNG)
// ============================================================================

/// Paints the clean map illustration matching E.png:
/// Soft beige road base, pale white roadways, curving light blue river,
/// organic green park patches, three teal shelter pins, and a blue user radar dot.
class _DemoMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft beige / warm off-white road terrain background
    final bgPaint = Paint()..color = const Color(0xFFF5F2EB);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Light green park zones (organic rounded shapes matching E.png)
    final parkPaint = Paint()
      ..color = const Color(0xFFE5F2DF)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.10, w * 0.24, h * 0.32),
        const Radius.circular(12),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.68, h * 0.44, w * 0.26, h * 0.34),
        const Radius.circular(12),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.72, h * 0.12, w * 0.20, h * 0.22),
        const Radius.circular(10),
      ),
      parkPaint,
    );

    // 3. Grid roadway networks (clean pale white roads)
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final thinRoadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    // Main horizontal & diagonal road arteries
    canvas.drawLine(Offset(-10, h * 0.38), Offset(w + 10, h * 0.42), roadPaint);
    canvas.drawLine(Offset(-10, h * 0.70), Offset(w + 10, h * 0.66), roadPaint);
    canvas.drawLine(Offset(w * 0.28, -10), Offset(w * 0.30, h + 10), roadPaint);
    canvas.drawLine(Offset(w * 0.78, -10), Offset(w * 0.74, h + 10), roadPaint);

    // Secondary connecting road paths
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

    // 4. Curving River (soft sky blue) flowing gracefully down matching E.png
    final riverPaint = Paint()
      ..color = const Color(0xFF86CDFA)
      ..strokeWidth = 7.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final riverPath = Path()
      ..moveTo(w * 0.46, -10)
      ..cubicTo(w * 0.48, h * 0.22, w * 0.54, h * 0.34, w * 0.50, h * 0.48)
      ..cubicTo(w * 0.45, h * 0.64, w * 0.28, h * 0.76, w * 0.16, h + 10);
    canvas.drawPath(riverPath, riverPaint);

    // 5. User location radar dot with concentric pulse rings (near river crossing)
    final userX = w * 0.49;
    final userY = h * 0.50;

    final pulsePaintOuter = Paint()
      ..color = const Color(0xFF1E88E5).withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(userX, userY), 24, pulsePaintOuter);

    final pulsePaintInner = Paint()
      ..color = const Color(0xFF1E88E5).withValues(alpha: 0.32)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(userX, userY), 13, pulsePaintInner);

    final userDotPaint = Paint()
      ..color = const Color(0xFF1976D2)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(userX, userY), 7, userDotPaint);

    final userDotBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(Offset(userX, userY), 7, userDotBorder);

    // 6. Three Teal Shelter Location Markers (with white house icon inside)
    _drawShelterMarker(canvas, Offset(w * 0.34, h * 0.42));
    _drawShelterMarker(canvas, Offset(w * 0.67, h * 0.38));
    _drawShelterMarker(canvas, Offset(w * 0.61, h * 0.76));
  }

  void _drawShelterMarker(Canvas canvas, Offset center) {
    // Drop shadow
    final shadowPaint = Paint()
      ..color = const Color(0xFF071B4D).withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(center.dx, center.dy + 2), 14.5, shadowPaint);

    // Teal circle
    final markerPaint = Paint()
      ..color = const Color(0xFF007D83)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 14, markerPaint);

    // White border
    final borderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, 14, borderPaint);

    // House vector icon in white
    final housePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Roof
    final roof = Path()
      ..moveTo(center.dx, center.dy - 7)
      ..lineTo(center.dx + 6, center.dy - 1.5)
      ..lineTo(center.dx - 6, center.dy - 1.5)
      ..close();
    canvas.drawPath(roof, housePaint);

    // Base
    final base = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 2.5),
      width: 8,
      height: 7,
    );
    canvas.drawRect(base, housePaint);

    // Door cutout
    final doorPaint = Paint()
      ..color = const Color(0xFF007D83)
      ..style = PaintingStyle.fill;
    final door = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 3.5),
      width: 3,
      height: 5,
    );
    canvas.drawRect(door, doorPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints visual architectural / scenery representations for each shelter thumbnail
/// closely matching the visual scenes in E.png:
/// - shelter_1: Colonial School building with courtyard and flanking trees
/// - shelter_2: Blue emergency relief tents in an open field
/// - shelter_3: Community hall building with tiled roof, lawn, and trees
class _ShelterThumbnailPainter extends CustomPainter {
  final String shelterId;

  _ShelterThumbnailPainter(this.shelterId);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (shelterId == 'shelter_1') {
      // Kottawa Central School
      // Sky
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h * 0.42),
        Paint()..color = const Color(0xFF81D4FA),
      );

      // Flanking trees
      final treePaint = Paint()..color = const Color(0xFF2E7D32);
      final treeLight = Paint()..color = const Color(0xFF4CAF50);
      canvas.drawCircle(Offset(w * 0.10, h * 0.35), 20, treePaint);
      canvas.drawCircle(Offset(w * 0.14, h * 0.28), 16, treeLight);
      canvas.drawCircle(Offset(w * 0.90, h * 0.35), 20, treePaint);
      canvas.drawCircle(Offset(w * 0.86, h * 0.28), 16, treeLight);

      // Courtyard path
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.42, w, h * 0.58),
        Paint()..color = const Color(0xFFD7CCC8),
      );

      // School building facade (Cream & Terracotta)
      final wallPaint = Paint()..color = const Color(0xFFFFF9E6);
      final roofPaint = Paint()..color = const Color(0xFFC62828);

      // Main center block
      canvas.drawRect(
        Rect.fromLTWH(w * 0.18, h * 0.32, w * 0.64, h * 0.34),
        wallPaint,
      );

      // Pitched terracotta roof
      final roofPath = Path()
        ..moveTo(w * 0.14, h * 0.32)
        ..lineTo(w * 0.50, h * 0.16)
        ..lineTo(w * 0.86, h * 0.32)
        ..close();
      canvas.drawPath(roofPath, roofPaint);

      // Verandah pillars & Windows
      final windowPaint = Paint()..color = const Color(0xFF455A64);
      for (int i = 0; i < 4; i++) {
        final wx = w * 0.24 + i * (w * 0.14);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx, h * 0.38, w * 0.08, h * 0.12),
            const Radius.circular(2),
          ),
          windowPaint,
        );
      }
    } else if (shelterId == 'shelter_2') {
      // Bokundara Relief Center (Blue emergency relief tents in field)
      // Sky & green field
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h * 0.40),
        Paint()..color = const Color(0xFFB3E5FC),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.40, w, h * 0.60),
        Paint()..color = const Color(0xFF81C784),
      );

      // Background dense trees
      final treePaint = Paint()..color = const Color(0xFF1B5E20);
      final treeLight = Paint()..color = const Color(0xFF388E3C);
      canvas.drawCircle(Offset(w * 0.14, h * 0.34), 22, treePaint);
      canvas.drawCircle(Offset(w * 0.20, h * 0.26), 18, treeLight);
      canvas.drawCircle(Offset(w * 0.86, h * 0.34), 22, treePaint);
      canvas.drawCircle(Offset(w * 0.80, h * 0.26), 18, treeLight);

      // Blue Relief Tents
      final tentBlue = Paint()..color = const Color(0xFF1976D2);
      final tentDarkBlue = Paint()..color = const Color(0xFF0D47A1);
      final crossWhite = Paint()..color = Colors.white;

      // Tent 1 (Left main)
      final t1 = Path()
        ..moveTo(w * 0.14, h * 0.78)
        ..lineTo(w * 0.34, h * 0.40)
        ..lineTo(w * 0.62, h * 0.46)
        ..lineTo(w * 0.56, h * 0.80)
        ..close();
      canvas.drawPath(t1, tentBlue);

      // Tent 1 front triangular face
      final t1Front = Path()
        ..moveTo(w * 0.14, h * 0.78)
        ..lineTo(w * 0.34, h * 0.40)
        ..lineTo(w * 0.38, h * 0.80)
        ..close();
      canvas.drawPath(t1Front, tentDarkBlue);

      // Medical cross on tent front
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(w * 0.28, h * 0.62),
          width: 9,
          height: 3,
        ),
        crossWhite,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(w * 0.28, h * 0.62),
          width: 3,
          height: 9,
        ),
        crossWhite,
      );

      // Tent 2 (Right secondary)
      final t2 = Path()
        ..moveTo(w * 0.54, h * 0.76)
        ..lineTo(w * 0.68, h * 0.48)
        ..lineTo(w * 0.88, h * 0.52)
        ..lineTo(w * 0.84, h * 0.78)
        ..close();
      canvas.drawPath(t2, tentBlue);
    } else {
      // Homagama Community Hall
      // Sky
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h * 0.38),
        Paint()..color = const Color(0xFF90CAF9),
      );
      // Trees
      final treePaint = Paint()..color = const Color(0xFF2E7D32);
      canvas.drawCircle(Offset(w * 0.12, h * 0.28), 18, treePaint);
      canvas.drawCircle(Offset(w * 0.88, h * 0.28), 18, treePaint);

      // Ground lawn
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.38, w, h * 0.62),
        Paint()..color = const Color(0xFFAED581),
      );

      // Building wall
      canvas.drawRect(
        Rect.fromLTWH(w * 0.16, h * 0.38, w * 0.68, h * 0.42),
        Paint()..color = const Color(0xFFFFF9C4),
      );

      // Red Tiled Roof
      final hallRoof = Path()
        ..moveTo(w * 0.10, h * 0.38)
        ..lineTo(w * 0.50, h * 0.18)
        ..lineTo(w * 0.90, h * 0.38)
        ..close();
      canvas.drawPath(hallRoof, Paint()..color = const Color(0xFFD32F2F));

      // White pillars
      final pillarPaint = Paint()..color = Colors.white;
      canvas.drawRect(
        Rect.fromLTWH(w * 0.28, h * 0.44, 4.5, h * 0.34),
        pillarPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.68, h * 0.44, 4.5, h * 0.34),
        pillarPaint,
      );

      // Entrance Doorway
      canvas.drawRect(
        Rect.fromLTWH(w * 0.42, h * 0.48, w * 0.16, h * 0.32),
        Paint()..color = const Color(0xFF5D4037),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
