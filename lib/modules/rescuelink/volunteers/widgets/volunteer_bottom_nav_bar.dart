import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import 'volunteer_registration_chrome.dart';

/// Destinations in the approved Volunteer bottom navigation bar.
enum VolunteerNavTab { home, myTasks, map, profile }

/// Reusable fixed Volunteer bottom navigation bar matching Volunteer_09.webp:
/// Home | My Tasks | [Red SOS Circle + "Hold 3s"] | Map | Profile.
///
/// The center SOS button contains ONLY the text "SOS" (no phone icon) and
/// requires a continuous 3-second hold before triggering [onSosTriggered].
class VolunteerBottomNavBar extends StatefulWidget {
  final VolunteerNavTab activeTab;
  final bool isSosActive;
  final VolunteerRegistrationL10n l10n;
  final ValueChanged<VolunteerNavTab> onTabSelected;
  final VoidCallback onSosTriggered;
  final VoidCallback? onSosShortTap;

  const VolunteerBottomNavBar({
    super.key,
    required this.activeTab,
    this.isSosActive = false,
    required this.l10n,
    required this.onTabSelected,
    required this.onSosTriggered,
    this.onSosShortTap,
  });

  @override
  State<VolunteerBottomNavBar> createState() => _VolunteerBottomNavBarState();
}

class _VolunteerBottomNavBarState extends State<VolunteerBottomNavBar>
    with SingleTickerProviderStateMixin {
  static const Duration _holdDuration = Duration(seconds: 3);

  late final AnimationController _holdController;
  Timer? _holdTimer;
  bool _isHoldingSos = false;
  bool _triggeredThisHold = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(vsync: this, duration: _holdDuration);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _holdController.dispose();
    super.dispose();
  }

  void _startSosHold() {
    if (_isHoldingSos) return;
    _holdTimer?.cancel();
    setState(() {
      _isHoldingSos = true;
      _triggeredThisHold = false;
    });
    _holdController.forward(from: 0);
    _holdTimer = Timer(_holdDuration, () {
      if (!mounted || !_isHoldingSos) return;
      setState(() {
        _isHoldingSos = false;
        _triggeredThisHold = true;
      });
      _holdController.reset();
      widget.onSosTriggered();
    });
  }

  void _cancelSosHold({required bool wasTapRelease}) {
    if (!_isHoldingSos && !_triggeredThisHold) return;
    final didTrigger = _triggeredThisHold;
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdController.reset();
    setState(() {
      _isHoldingSos = false;
      _triggeredThisHold = false;
    });
    if (!didTrigger && wasTapRelease) {
      widget.onSosShortTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    const activeColor = VolunteerRegPalette.accentTeal;
    const inactiveColor = VolunteerRegPalette.mutedSlate;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: VolunteerRegPalette.navy.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NavBarTabItem(
                    key: const Key('volunteer_nav_home'),
                    icon:
                        !widget.isSosActive &&
                            widget.activeTab == VolunteerNavTab.home
                        ? Icons.home_rounded
                        : Icons.home_outlined,
                    label: l10n.volunteerNavHome,
                    selected:
                        !widget.isSosActive &&
                        widget.activeTab == VolunteerNavTab.home,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () => widget.onTabSelected(VolunteerNavTab.home),
                  ),
                  _NavBarTabItem(
                    key: const Key('volunteer_nav_tasks'),
                    icon: Icons.assignment_outlined,
                    label: l10n.volunteerNavMyTasks,
                    selected:
                        !widget.isSosActive &&
                        widget.activeTab == VolunteerNavTab.myTasks,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () => widget.onTabSelected(VolunteerNavTab.myTasks),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Text(
                          widget.isSosActive
                              ? l10n.volunteerNavActive
                              : l10n.volunteerNavHold3s,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: VolunteerRegPalette.requiredRed,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _NavBarTabItem(
                    key: const Key('volunteer_nav_map'),
                    icon: Icons.location_on_outlined,
                    label: l10n.volunteerNavMap,
                    selected:
                        !widget.isSosActive &&
                        widget.activeTab == VolunteerNavTab.map,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () => widget.onTabSelected(VolunteerNavTab.map),
                  ),
                  _NavBarTabItem(
                    key: const Key('volunteer_nav_profile'),
                    icon: Icons.person_outline_rounded,
                    label: l10n.volunteerNavProfile,
                    selected:
                        !widget.isSosActive &&
                        widget.activeTab == VolunteerNavTab.profile,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () => widget.onTabSelected(VolunteerNavTab.profile),
                  ),
                ],
              ),
              Positioned(
                top: -16,
                child: Semantics(
                  button: true,
                  label: '${l10n.volunteerNavSos}. ${l10n.sosHoldHintMessage}',
                  child: GestureDetector(
                    key: const Key('volunteer_nav_sos_button'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _startSosHold(),
                    onTapUp: (_) => _cancelSosHold(wasTapRelease: true),
                    onTapCancel: () => _cancelSosHold(wasTapRelease: false),
                    child: SizedBox(
                      width: 62,
                      height: 62,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_isHoldingSos)
                            AnimatedBuilder(
                              animation: _holdController,
                              builder: (context, _) {
                                return SizedBox(
                                  width: 62,
                                  height: 62,
                                  child: CircularProgressIndicator(
                                    value: _holdController.value,
                                    strokeWidth: 4,
                                    color: const Color(0xFF991B1B),
                                    backgroundColor: const Color(0xFFFECACA),
                                  ),
                                );
                              },
                            ),
                          if (widget.isSosActive)
                            Container(
                              key: const Key('volunteer_nav_sos_active_ring'),
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                  width: 2.5,
                                ),
                              ),
                            ),
                          AnimatedScale(
                            scale: _isHoldingSos ? 0.94 : 1.0,
                            duration: const Duration(milliseconds: 120),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: VolunteerRegPalette.requiredRed,
                                boxShadow: [
                                  BoxShadow(
                                    color: VolunteerRegPalette.requiredRed
                                        .withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                l10n.volunteerNavSos,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarTabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavBarTabItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 7),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
