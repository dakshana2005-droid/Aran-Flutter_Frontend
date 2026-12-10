import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show VolunteerDeliveryConnectivityPill;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;
import 'volunteer_task_details_screen.dart';

/// Screens 38 & 39: State-driven Volunteer Live Map.
///
/// Screen 38 renders the live/cached map, filter pills with actual counts,
/// distinct markers + legend, and distance-sorted nearby list.
/// Screen 39 highlights the selected marker, optionally draws an authorized
/// route preview (never exposing exact donor addresses before acceptance),
/// and renders the selection detail card with an X dismiss button and
/// "View details" action.
class VolunteerLiveMapScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLiveMapSnapshot snapshot;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final bool showBackButton;
  final ValueChanged<VolunteerLiveMapItem>? onOpenDonationDetails;
  final ValueChanged<VolunteerLiveMapItem>? onOpenHubDetails;
  final ValueChanged<VolunteerLiveMapItem>? onOpenIncidentDetails;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;
  final Future<void> Function(VolunteerOfflineMapDownloadInfo info)?
      onDownloadOfflineMap;

  const VolunteerLiveMapScreen({
    super.key,
    required this.applicationRecord,
    required this.snapshot,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.showBackButton = false,
    this.onOpenDonationDetails,
    this.onOpenHubDetails,
    this.onOpenIncidentDetails,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.onDownloadOfflineMap,
  });

  @override
  State<VolunteerLiveMapScreen> createState() => _VolunteerLiveMapScreenState();
}

class _VolunteerLiveMapScreenState extends State<VolunteerLiveMapScreen> {
  VolunteerMapFilter _activeFilter = VolunteerMapFilter.all;
  VolunteerLiveMapItem? _selectedItem;
  bool _isOpeningSos = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _isAuthorized => widget.applicationRecord.canAccessVolunteerDashboard;

  List<VolunteerLiveMapItem> get _allItems => widget.snapshot.items;

  int _countFor(VolunteerMapFilter filter) {
    return switch (filter) {
      VolunteerMapFilter.all => _allItems.length,
      VolunteerMapFilter.donations => _allItems
          .where((e) => e.kind == VolunteerMapLocationKind.donation)
          .length,
      VolunteerMapFilter.hubs =>
        _allItems.where((e) => e.kind == VolunteerMapLocationKind.hub).length,
      VolunteerMapFilter.incidents => _allItems
          .where((e) => e.kind == VolunteerMapLocationKind.incident)
          .length,
    };
  }

  List<VolunteerLiveMapItem> get _filteredSortedItems {
    final filtered = switch (_activeFilter) {
      VolunteerMapFilter.all => List<VolunteerLiveMapItem>.from(_allItems),
      VolunteerMapFilter.donations => _allItems
          .where((e) => e.kind == VolunteerMapLocationKind.donation)
          .toList(),
      VolunteerMapFilter.hubs => _allItems
          .where((e) => e.kind == VolunteerMapLocationKind.hub)
          .toList(),
      VolunteerMapFilter.incidents => _allItems
          .where((e) => e.kind == VolunteerMapLocationKind.incident)
          .toList(),
    };
    filtered.sort((a, b) {
      final da = a.distanceKm;
      final db = b.distanceKm;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    return filtered;
  }

  String? _formatLastUpdated(DateTime? dt) {
    if (dt == null) return null;
    final hour24 = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return '$hour12:$minute $period';
  }

  void _selectFilter(VolunteerMapFilter filter) {
    setState(() {
      _activeFilter = filter;
      if (_selectedItem != null) {
        final stillVisible = _filteredSortedItems.any(
          (e) => e.id == _selectedItem!.id,
        );
        if (!stillVisible) {
          _selectedItem = null;
        }
      }
    });
  }

  void _handleViewDetails(VolunteerLiveMapItem item) {
    final l10n = _l10n;
    switch (item.kind) {
      case VolunteerMapLocationKind.donation:
        if (widget.onOpenDonationDetails != null) {
          widget.onOpenDonationDetails!(item);
          return;
        }
        if (item.taskItem != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/volunteer-task-details'),
              builder: (_) => VolunteerTaskDetailsScreen(
                applicationRecord: widget.applicationRecord,
                task: item.taskItem!,
                initialLanguage: widget.initialLanguage,
                unreadNotificationCount: widget.unreadNotificationCount,
                hasInternetConnection: widget.hasInternetConnection,
                onNotificationsPressed: widget.onNotificationsPressed,
                onTabSelected: widget.onTabSelected,
                onSosTriggered: widget.onSosTriggered != null
                    ? () async => widget.onSosTriggered!()
                    : null,
                isVolunteerAvailable: true,
              ),
            ),
          );
          return;
        }
        _showSnackBar(l10n.mapHubDetailsUnavailable, isError: true);
        return;
      case VolunteerMapLocationKind.hub:
        if (widget.onOpenHubDetails != null) {
          widget.onOpenHubDetails!(item);
          return;
        }
        if ((item.hubAcceptsLabel ?? '').isNotEmpty ||
            (item.hubHoursLabel ?? '').isNotEmpty) {
          showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(item.title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.approximateArea),
                  if ((item.hubAcceptsLabel ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(item.hubAcceptsLabel!),
                  ],
                  if ((item.hubHoursLabel ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(item.hubHoursLabel!),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.closeTooltip),
                ),
              ],
            ),
          );
          return;
        }
        _showSnackBar(l10n.mapHubDetailsUnavailable, isError: true);
        return;
      case VolunteerMapLocationKind.incident:
        if (widget.onOpenIncidentDetails != null) {
          widget.onOpenIncidentDetails!(item);
          return;
        }
        _showSnackBar(l10n.mapIncidentDetailsUnavailable, isError: true);
        return;
    }
  }

  Future<void> _handleSos() async {
    if (_isOpeningSos) return;
    _isOpeningSos = true;
    try {
      if (widget.onSosTriggered != null) {
        await widget.onSosTriggered!();
        return;
      }
      await showVolunteerEmergencySosPopup(
        context: context,
        applicationRecord: widget.applicationRecord,
        l10n: _l10n,
        hasInternetConnection: widget.hasInternetConnection,
      );
    } finally {
      _isOpeningSos = false;
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? VolunteerRegPalette.requiredRed : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final visibleItems = _filteredSortedItems;
    final updatedTime = _formatLastUpdated(widget.snapshot.lastUpdated);

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => Navigator.of(context).maybePop(),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey: const Key('volunteer_live_map_back_button'),
              showLeadingButton: widget.showBackButton,
              alignLeadingInTitleRow: widget.showBackButton,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_live_map_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: widget.onNotificationsPressed ?? () {},
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: !_isAuthorized
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.donorPickupUnauthorizedBody,
                        textAlign: TextAlign.center,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 14,
                            color: VolunteerRegPalette.mutedSlate,
                          ),
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.liveMapTitle,
                                    key: const Key('volunteer_live_map_title'),
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: VolunteerRegPalette.navy,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                  ),
                                  if (updatedTime != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.mapUpdatedAtLabel(updatedTime),
                                      key: const Key(
                                        'volunteer_live_map_updated_at',
                                      ),
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 13,
                                          color: VolunteerRegPalette.mutedSlate,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            VolunteerDeliveryConnectivityPill(
                              isOnline: widget.hasInternetConnection,
                              l10n: l10n,
                            ),
                          ],
                        ),
                        if (!widget.hasInternetConnection) ...[
                          const SizedBox(height: 10),
                          Container(
                            key: const Key('volunteer_live_map_offline_banner'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Text(
                              widget.snapshot.isFromCache &&
                                      _allItems.isNotEmpty
                                  ? l10n.mapCachedWarningLabel
                                  : l10n.mapOfflineUnavailableLabel,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF92400E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (widget.snapshot.isSimulated) ...[
                          const SizedBox(height: 8),
                          Text(
                            l10n.mapSimulatedBanner,
                            key: const Key(
                              'volunteer_live_map_simulated_banner',
                            ),
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 11.5,
                                color: VolunteerRegPalette.mutedSlate,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _buildFilterBar(l10n),
                        const SizedBox(height: 12),
                        if (!widget.hasInternetConnection &&
                            !(widget.snapshot.offlineDownloadInfo?.isDownloaded ??
                                false))
                          _buildMapNotDownloadedCard(l10n)
                        else ...[
                          _buildMapCanvas(l10n, visibleItems),
                          const SizedBox(height: 10),
                          _buildLegend(l10n),
                        ],
                        const SizedBox(height: 14),
                        if (_selectedItem != null)
                          _buildSelectedCard(l10n, _selectedItem!)
                        else
                          _buildNearbyList(l10n, visibleItems),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          VolunteerBottomNavBar(
            l10n: l10n,
            activeTab: VolunteerNavTab.map,
            onTabSelected: (tab) {
              if (tab == VolunteerNavTab.map) return;
              if (widget.onTabSelected != null) {
                widget.onTabSelected!(tab);
                return;
              }
              if (tab == VolunteerNavTab.home) {
                Navigator.of(context).maybePop();
              }
            },
            onSosTriggered: _handleSos,
            onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildFilterBar(VolunteerRegistrationL10n l10n) {
    final filters = [
      (VolunteerMapFilter.all, l10n.mapFilterAll(_countFor(VolunteerMapFilter.all))),
      (
        VolunteerMapFilter.donations,
        l10n.mapFilterDonations(_countFor(VolunteerMapFilter.donations)),
      ),
      (
        VolunteerMapFilter.hubs,
        l10n.mapFilterHubs(_countFor(VolunteerMapFilter.hubs)),
      ),
      (
        VolunteerMapFilter.incidents,
        l10n.mapFilterIncidents(_countFor(VolunteerMapFilter.incidents)),
      ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              key: Key('volunteer_live_map_filter_${filters[i].$1.name}'),
              selected: _activeFilter == filters[i].$1,
              showCheckmark: false,
              onSelected: (_) => _selectFilter(filters[i].$1),
              backgroundColor: Colors.white,
              selectedColor: VolunteerRegPalette.accentTeal,
              side: BorderSide(
                color: _activeFilter == filters[i].$1
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.cardBorder,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_activeFilter == filters[i].$1) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    filters[i].$2,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _activeFilter == filters[i].$1
                            ? Colors.white
                            : VolunteerRegPalette.navy,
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

  Widget _buildMapCanvas(
    VolunteerRegistrationL10n l10n,
    List<VolunteerLiveMapItem> visibleItems,
  ) {
    final volLat = widget.snapshot.volunteerLatitude;
    final volLng = widget.snapshot.volunteerLongitude;

    final allLats = <double>[
      ?volLat,
      ...visibleItems.map((e) => e.latitude),
    ];
    final allLngs = <double>[
      ?volLng,
      ...visibleItems.map((e) => e.longitude),
    ];

    final minLat = allLats.isEmpty ? 9.65 : allLats.reduce(math.min) - 0.006;
    final maxLat = allLats.isEmpty ? 9.68 : allLats.reduce(math.max) + 0.006;
    final minLng = allLngs.isEmpty ? 80.01 : allLngs.reduce(math.min) - 0.006;
    final maxLng = allLngs.isEmpty ? 80.05 : allLngs.reduce(math.max) + 0.006;

    Offset project(double lat, double lng, double w, double h) {
      final nx = (lng - minLng) / math.max(0.001, maxLng - minLng);
      final ny = 1.0 - ((lat - minLat) / math.max(0.001, maxLat - minLat));
      return Offset(
        (nx.clamp(0.12, 0.88)) * w,
        (ny.clamp(0.14, 0.86)) * h,
      );
    }

    final selected = _selectedItem;
    // Route preview is only shown when authorized and for non-private locations
    // (or approximate donation area without exposing exact donor address).
    final canShowRoute = selected != null &&
        volLat != null &&
        volLng != null &&
        (selected.kind != VolunteerMapLocationKind.donation ||
            (selected.taskItem?.isAssigned ?? false) ||
            selected.approximateArea.isNotEmpty);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        key: const Key('volunteer_live_map_canvas'),
        height: 230,
        decoration: BoxDecoration(
          color: const Color(0xFFE7F2F0),
          border: Border.all(color: VolunteerRegPalette.cardBorder),
          borderRadius: BorderRadius.circular(18),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            const h = 230.0;
            final volOffset = (volLat != null && volLng != null)
                ? project(volLat, volLng, w, h)
                : null;
            final selectedOffset = selected != null
                ? project(selected.latitude, selected.longitude, w, h)
                : null;

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LiveMapBackgroundPainter(
                      routeStart: canShowRoute ? volOffset : null,
                      routeEnd: canShowRoute ? selectedOffset : null,
                    ),
                  ),
                ),
                if (volOffset != null)
                  Positioned(
                    left: volOffset.dx - 16,
                    top: volOffset.dy - 16,
                    child: Container(
                      key: const Key('volunteer_live_map_you_marker'),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                for (final item in visibleItems)
                  _buildMarker(
                    item: item,
                    pos: project(item.latitude, item.longitude, w, h),
                    isSelected: selected?.id == item.id,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMarker({
    required VolunteerLiveMapItem item,
    required Offset pos,
    required bool isSelected,
  }) {
    final size = isSelected ? 48.0 : 40.0;
    return Positioned(
      left: pos.dx - (size / 2),
      top: pos.dy - (size / 2),
      child: GestureDetector(
        key: Key('volunteer_live_map_marker_${item.id}'),
        onTap: () => setState(() => _selectedItem = item),
        child: switch (item.kind) {
          VolunteerMapLocationKind.donation => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: VolunteerRegPalette.accentTeal
                    .withValues(alpha: isSelected ? 0.28 : 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: VolunteerRegPalette.accentTeal,
                  width: isSelected ? 2.2 : 1.4,
                ),
              ),
              child: Center(
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: VolunteerRegPalette.accentTeal,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ),
          VolunteerMapLocationKind.hub => Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              child: Container(
                width: isSelected ? 26 : 22,
                height: isSelected ? 26 : 22,
                decoration: BoxDecoration(
                  color: VolunteerRegPalette.navy,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected
                        ? VolunteerRegPalette.accentTeal
                        : Colors.white,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 6,
                    height: 6,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          VolunteerMapLocationKind.incident => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: (item.incidentSeverity == VolunteerIncidentSeverity.high
                        ? VolunteerRegPalette.requiredRed
                        : const Color(0xFFD97706))
                    .withValues(alpha: isSelected ? 0.28 : 0.16),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.error_rounded,
                  color: item.incidentSeverity == VolunteerIncidentSeverity.high
                      ? VolunteerRegPalette.requiredRed
                      : const Color(0xFFD97706),
                  size: isSelected ? 26 : 22,
                ),
              ),
            ),
        },
      ),
    );
  }

  Widget _buildLegend(VolunteerRegistrationL10n l10n) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _LegendDot(
          color: const Color(0xFF2563EB),
          label: l10n.legendYou,
          l10n: l10n,
        ),
        _LegendDot(
          color: VolunteerRegPalette.accentTeal,
          label: l10n.legendDonationApprox,
          outlined: true,
          l10n: l10n,
        ),
        _LegendDot(
          color: VolunteerRegPalette.navy,
          label: l10n.legendHub,
          isSquare: true,
          l10n: l10n,
        ),
        _LegendDot(
          color: VolunteerRegPalette.requiredRed,
          label: l10n.legendIncident,
          l10n: l10n,
        ),
      ],
    );
  }

  Widget _buildMapNotDownloadedCard(VolunteerRegistrationL10n l10n) {
    final downloadInfo = widget.snapshot.offlineDownloadInfo;
    final canShowDownload =
        downloadInfo != null && downloadInfo.supportsOfflineDownload;
    final downloadEnabled = canShowDownload &&
        (!downloadInfo.requiresInternetForDownload ||
            widget.hasInternetConnection) &&
        widget.onDownloadOfflineMap != null;

    return Container(
      key: const Key('volunteer_live_map_not_downloaded_card'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFCD34D),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.mapNotDownloadedHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF92400E),
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.mapNotDownloadedBody,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF78350F),
                height: 1.4,
              ),
            ),
          ),
          if (canShowDownload) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              key: const Key('volunteer_live_map_download_button'),
              onPressed: downloadEnabled
                  ? () => widget.onDownloadOfflineMap!(downloadInfo)
                  : null,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: VolunteerRegPalette.accentTeal,
                disabledForegroundColor: VolunteerRegPalette.mutedSlate,
                side: BorderSide(
                  color: downloadEnabled
                      ? VolunteerRegPalette.accentTeal
                      : VolunteerRegPalette.cardBorder,
                ),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: Text(
                l10n.mapDownloadRegionAction(
                  downloadInfo.regionName,
                  downloadInfo.downloadSizeLabel,
                ),
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (!widget.hasInternetConnection &&
                downloadInfo.requiresInternetForDownload) ...[
              const SizedBox(height: 6),
              Text(
                l10n.mapDownloadRequiresInternet,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildNearbyList(
    VolunteerRegistrationL10n l10n,
    List<VolunteerLiveMapItem> items,
  ) {
    final headingText = !widget.hasInternetConnection
        ? l10n.mapOfflineNearbySavedHeading
        : l10n.mapNearbyHeading(items.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          headingText,
          key: const Key('volunteer_live_map_nearby_heading'),
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.mutedSlate,
              letterSpacing: 0.7,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VolunteerRegPalette.cardBorder),
            ),
            child: Text(
              !widget.hasInternetConnection
                  ? l10n.mapOfflineNoSavedItems
                  : l10n.mapNoNearbyItems,
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildNearbyItemCard(l10n, items[i]),
          ],
      ],
    );
  }

  Widget _buildNearbyItemCard(
    VolunteerRegistrationL10n l10n,
    VolunteerLiveMapItem item,
  ) {
    final iconData = switch (item.kind) {
      VolunteerMapLocationKind.donation => Icons.inventory_2_outlined,
      VolunteerMapLocationKind.hub => Icons.warehouse_outlined,
      VolunteerMapLocationKind.incident => Icons.warning_amber_rounded,
    };
    final iconBg = switch (item.kind) {
      VolunteerMapLocationKind.donation => const Color(0xFFE5F6F4),
      VolunteerMapLocationKind.hub => const Color(0xFFEEF2FF),
      VolunteerMapLocationKind.incident => const Color(0xFFFEF2F2),
    };
    final iconColor = switch (item.kind) {
      VolunteerMapLocationKind.donation => VolunteerRegPalette.accentTeal,
      VolunteerMapLocationKind.hub => VolunteerRegPalette.navy,
      VolunteerMapLocationKind.incident => VolunteerRegPalette.requiredRed,
    };

    return Container(
      key: Key('volunteer_live_map_nearby_card_${item.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090A2248),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _selectedItem = item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(iconData, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (item.distanceKm != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6F8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${item.distanceKm!.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedCard(
    VolunteerRegistrationL10n l10n,
    VolunteerLiveMapItem item,
  ) {
    final distanceLabel = item.distanceKm != null
        ? (item.estimatedMinutes != null
            ? '${item.distanceKm!.toStringAsFixed(1)} km · ${item.estimatedMinutes} min'
            : '${item.distanceKm!.toStringAsFixed(1)} km')
        : null;

    return Container(
      key: const Key('volunteer_live_map_selection_card'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090A2248),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      key: const Key('volunteer_live_map_selection_title'),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 13,
                          color: VolunteerRegPalette.mutedSlate,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('volunteer_live_map_close_selection_button'),
                icon: const Icon(
                  Icons.close_rounded,
                  color: VolunteerRegPalette.mutedSlate,
                  size: 20,
                ),
                onPressed: () => setState(() => _selectedItem = null),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (distanceLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6F8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    distanceLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
              if (item.isUrgent)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    l10n.mapUrgentBadge,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ),
              if (item.kind == VolunteerMapLocationKind.incident)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: item.isVerifiedIncident
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.isVerifiedIncident
                        ? l10n.mapVerifiedIncidentBadge
                        : l10n.mapUnverifiedIncidentBadge,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: item.isVerifiedIncident
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            key: const Key('volunteer_live_map_view_details_button'),
            onPressed: () => _handleViewDetails(item),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: Text(
              l10n.mapViewDetailsButton,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool isSquare;
  final bool outlined;
  final VolunteerRegistrationL10n l10n;

  const _LegendDot({
    required this.color,
    required this.label,
    this.isSquare = false,
    this.outlined = false,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            borderRadius: isSquare ? BorderRadius.circular(2) : null,
            shape: isSquare ? BoxShape.rectangle : BoxShape.circle,
            border: outlined ? Border.all(color: color, width: 1.8) : null,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 11.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LiveMapBackgroundPainter extends CustomPainter {
  final Offset? routeStart;
  final Offset? routeEnd;

  const _LiveMapBackgroundPainter({
    this.routeStart,
    this.routeEnd,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final waterPaint = Paint()
      ..color = const Color(0xFFCDE9EA)
      ..style = PaintingStyle.fill;

    final waterPath = Path()
      ..moveTo(size.width * 0.48, size.height)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.72,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(waterPath, waterPaint);

    // Stylized road grid
    canvas.drawLine(
      Offset(0, size.height * 0.62),
      Offset(size.width, size.height * 0.36),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.36, 0),
      Offset(size.width * 0.44, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.25),
      Offset(size.width, size.height * 0.68),
      roadPaint,
    );

    if (routeStart != null && routeEnd != null) {
      final routePaint = Paint()
        ..color = VolunteerRegPalette.accentTeal
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final mid = Offset(
        (routeStart!.dx + routeEnd!.dx) / 2,
        math.min(routeStart!.dy, routeEnd!.dy) - 18,
      );
      final routePath = Path()
        ..moveTo(routeStart!.dx, routeStart!.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, routeEnd!.dx, routeEnd!.dy);
      canvas.drawPath(routePath, routePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiveMapBackgroundPainter oldDelegate) =>
      oldDelegate.routeStart != routeStart || oldDelegate.routeEnd != routeEnd;
}
