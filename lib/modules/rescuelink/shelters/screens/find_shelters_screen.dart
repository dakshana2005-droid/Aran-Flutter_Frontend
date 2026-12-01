import 'package:flutter/material.dart';

import 'package:aran/core/constants/app_constants.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../models/shelter_model.dart';

// ============================================================================
// FIND SHELTERS SCREEN
// ============================================================================

/// Screen displaying active safe zones and emergency shelters near the user.
class FindSheltersScreen extends StatefulWidget {
  const FindSheltersScreen({super.key});

  @override
  State<FindSheltersScreen> createState() => _FindSheltersScreenState();
}

class _FindSheltersScreenState extends State<FindSheltersScreen> {
  final TextEditingController _searchController = TextEditingController();
  late List<ShelterModel> _filteredShelters;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _filteredShelters = _getSortedShelters(ShelterModel.demoShelters);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<ShelterModel> _getSortedShelters(List<ShelterModel> list) {
    return List<ShelterModel>.from(list)
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredShelters = _getSortedShelters(ShelterModel.demoShelters);
      } else {
        final matches = ShelterModel.demoShelters.where((shelter) {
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
        _filteredShelters = _getSortedShelters(matches);
      }
    });
  }

  void _showShelterDetails(ShelterModel shelter, RescueLinkLocalizations l10n) {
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
                    width: 74,
                    height: 64,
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
                          '${l10n.shelterCategory(shelter.category)} • ${shelter.locationArea}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF5A6B82),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 14,
                              color: RescueLinkColors.teal,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.shelterDistance(shelter.distanceKm, shelter.sampleDistance),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5A6B82),
                              ),
                            ),
                          ],
                        ),
                        if (shelter.photoDescription.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                shelter.isVerifiedPhoto
                                    ? Icons.verified_rounded
                                    : Icons.info_outline_rounded,
                                size: 13,
                                color: shelter.isVerifiedPhoto
                                    ? RescueLinkColors.teal
                                    : const Color(0xFF5A6B82),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  l10n.shelterPhotoDescription(shelter.photoDescription, shelter.isVerifiedPhoto),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: shelter.isVerifiedPhoto
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: shelter.isVerifiedPhoto
                                        ? RescueLinkColors.teal
                                        : const Color(0xFF5A6B82),
                                    fontStyle: shelter.isVerifiedPhoto
                                        ? FontStyle.normal
                                        : FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(l10n.closeButton),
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
                          SnackBar(
                            content: Text(
                              l10n.openingDirections(shelter.name),
                            ),
                            backgroundColor: RescueLinkColors.navy,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: Text(l10n.directionsButton),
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

  void _openFullMapDialog(RescueLinkLocalizations l10n) {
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
                      Row(
                        children: [
                          const Icon(
                            Icons.map_rounded,
                            color: RescueLinkColors.teal,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.shelterLocationsMapTitle,
                            style: const TextStyle(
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
                  const SizedBox(height: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _SheltersMapPainter()),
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: RescueLinkColors.teal,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.safeZoneMarkerLegend,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: RescueLinkColors.navy,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: Color(0xFF1E88E5),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.yourLocationLegend,
                                        style: const TextStyle(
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
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n =
            RescueLinkLocalizations.fromLanguage(profile.preferredLanguage);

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
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _introSection(l10n),
                            const SizedBox(height: 18),
                            _searchBar(l10n),
                            const SizedBox(height: 18),
                            _mapContainer(l10n),
                            const SizedBox(height: 24),
                            _safeZonesHeader(l10n),
                            const SizedBox(height: 14),
                            if (_filteredShelters.isEmpty)
                              _emptySearchResults(l10n)
                            else
                              ..._filteredShelters.map(
                                (shelter) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _shelterCard(shelter, l10n),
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
      },
    );
  }

  // ==========================================================================
  // TOP NAVIGATION HEADER
  // ==========================================================================

  Widget _topHeader() {
    return Container(
      color: RescueLinkColors.background,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: SizedBox(
        height: 44,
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
                          color: const Color(0xFF071B4D)
                              .withValues(alpha: 0.04),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // FIND SHELTERS INTRODUCTION SECTION (MATCHING E.PNG)
  // ==========================================================================

  Widget _introSection(RescueLinkLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final isCompact = availableWidth < 350;

        // Mint icon container: 68x68 on standard mobile viewports, 58x58 on compact
        final iconBoxSize = isCompact ? 58.0 : 68.0;
        final iconRadius = isCompact ? 16.0 : 18.0;

        // Right-side medical tent artwork responsive sizing (aspect ratio 1.74: 1024x588)
        final tentWidth = (availableWidth * 0.27).clamp(88.0, 116.0);
        final tentHeight = tentWidth / 1.74;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Mint rounded square containing enlarged teal location pin illustration
              Container(
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: const Color(0xFFD2F1E9),
                  borderRadius: BorderRadius.circular(iconRadius),
                ),
                padding: const EdgeInsets.all(5),
                child: Center(
                  child: Image.asset(
                    RescueLinkAssets.findSheltersLocationPin,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF007D83),
                        size: 34,
                      );
                    },
                  ),
                ),
              ),
              SizedBox(width: isCompact ? 10 : 12),

              // Title & Subtitle (prominent, bold navy, clean line height)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.findSheltersTitle,
                      style: TextStyle(
                        fontSize: isCompact ? 20.0 : 22.0,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: RescueLinkColors.navy,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.findSheltersSubtitle,
                      style: TextStyle(
                        fontSize: isCompact ? 11.5 : 12.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF5A6B82),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(width: isCompact ? 6 : 8),

              // Right-side teal medical relief tent illustration
              SizedBox(
                width: tentWidth,
                height: tentHeight,
                child: Image.asset(
                  RescueLinkAssets.findSheltersMedicalTent,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerRight,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.holiday_village_rounded,
                      size: 48,
                      color: RescueLinkColors.teal,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // SEARCH SECTION (PILL INPUT + TEAL ACTION BUTTON)
  // ==========================================================================

  Widget _searchBar(RescueLinkLocalizations l10n) {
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
                      hintText: l10n.shelterSearchPlaceholder,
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
  // MAP CONTAINER (MATCHING E.PNG)
  // ==========================================================================

  Widget _mapContainer(RescueLinkLocalizations l10n) {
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
            Positioned.fill(child: CustomPaint(painter: _SheltersMapPainter())),

            // Expand / Fullscreen map button at top-right
            Positioned(
              right: 12,
              top: 10,
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openFullMapDialog(l10n),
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
  // SHELTER LOCATIONS HEADER
  // ==========================================================================

  Widget _safeZonesHeader(RescueLinkLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.shelterLocationsHeading(_filteredShelters.length),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.shelterReferenceDistanceNotice,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF5A6B82),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // SHELTER CARD WIDGET BUILDER
  // ==========================================================================

  Widget _shelterCard(ShelterModel shelter, RescueLinkLocalizations l10n) {
    return _ShelterCardWidget(
      key: ValueKey(shelter.id),
      shelter: shelter,
      l10n: l10n,
      onTap: (s) => _showShelterDetails(s, l10n),
      thumbnail: _buildShelterThumbnail(shelter),
    );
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
          color: const Color(0xFFF0F7FB),
          border: Border.all(color: const Color(0xFFE2E9F0)),
        ),
        child: shelter.photoAsset != null
            ? Image.asset(
                shelter.photoAsset!,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Icon(
                      shelter.categoryIcon,
                      size: 28,
                      color: RescueLinkColors.teal,
                    ),
                  );
                },
              )
            : Center(
                child: Icon(
                  shelter.categoryIcon,
                  size: 28,
                  color: RescueLinkColors.teal,
                ),
              ),
      ),
    );
  }

  Widget _emptySearchResults(RescueLinkLocalizations l10n) {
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
            l10n.noSheltersFound(_searchQuery),
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: RescueLinkColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.shelterSearchHelpHint,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// REUSABLE HOVERABLE SHELTER CARD WIDGET
// ============================================================================

/// Reusable shelter card featuring identical clean white styling across all
/// records and smooth 200ms easeOut hover micro-animations (3px upward
/// translation, subtle teal border accent, and soft shadow elevation) without
/// shifting surrounding layout.
class _ShelterCardWidget extends StatefulWidget {
  final ShelterModel shelter;
  final ValueChanged<ShelterModel> onTap;
  final Widget thumbnail;
  final RescueLinkLocalizations l10n;

  const _ShelterCardWidget({
    super.key,
    required this.shelter,
    required this.onTap,
    required this.thumbnail,
    required this.l10n,
  });

  @override
  State<_ShelterCardWidget> createState() => _ShelterCardWidgetState();
}

class _ShelterCardWidgetState extends State<_ShelterCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    // 1. Border: light grey (#DCE4EC) 1px default -> subtle teal (#007D83 @ 45%) on hover
    final borderColor = _isHovered
        ? const Color(0xFF007D83).withValues(alpha: 0.45)
        : const Color(0xFFDCE4EC);

    // 2. Shadow: soft navy shadow (0.05, 10 blur, 3 Y) -> elevated (0.10, 16 blur, 6 Y) on hover
    final shadowColor = const Color(0xFF071B4D)
        .withValues(alpha: _isHovered ? 0.10 : 0.05);
    final shadowBlur = _isHovered ? 16.0 : 10.0;
    final shadowOffset = Offset(0, _isHovered ? 6.0 : 3.0);

    // 3. Translation: smooth 3px upward lift on hover without layout reflow
    final translationY = (_isHovered && !reduceMotion) ? -3.0 : 0.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (mounted) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (mounted) setState(() => _isHovered = false);
      },
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0.0, translationY, 0.0),
        decoration: BoxDecoration(
          color: Colors.white, // Pure white (#FFFFFF) for all cards
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: shadowBlur,
              offset: shadowOffset,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            splashColor: const Color(0xFF007D83).withValues(alpha: 0.08),
            highlightColor: const Color(0xFF007D83).withValues(alpha: 0.04),
            onTap: () => widget.onTap(widget.shelter),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left thumbnail (consistent 88 x 74 px for all cards)
                  SizedBox(width: 88, height: 74, child: widget.thumbnail),
                  const SizedBox(width: 14),

                  // Right details:
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top: Title and Chevron
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                widget.shelter.name,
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
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: RescueLinkColors.teal,
                              size: 24,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        // Category pill (Text-only, no leading icon, readable teal)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F7FB),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.l10n.shelterCategory(widget.shelter.category),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: RescueLinkColors.darkTeal,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Distance row (clean, no tilde, location-pin icon unchanged)
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 14,
                              color: RescueLinkColors.teal,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                widget.l10n.shelterDistance(
                                  widget.shelter.distanceKm,
                                  widget.shelter.sampleDistance,
                                ),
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
                      ],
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
// VECTOR ARTWORK PAINTERS (MATCHING E.PNG)
// ============================================================================

/// Paints the clean map illustration matching E.png:
/// Soft beige road base, pale white roadways, curving light blue river,
/// organic green park patches, three teal shelter pins, and a blue user radar dot.
class _SheltersMapPainter extends CustomPainter {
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
