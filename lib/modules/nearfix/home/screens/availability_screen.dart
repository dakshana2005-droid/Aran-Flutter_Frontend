import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../../../app/routes/app_router.dart';
import '../repositories/nearfix_provider_api_repository.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// In-memory store for provider availability preview state.
///
/// Keeps working days, hours, vacation mode, vacation dates, and emergency pause
/// local to the current session, persisting changes across screen transitions.
class DemoAvailabilityStore {
  /// Notifier triggered whenever availability settings are updated or reset.
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Returns true if the provider has manually disabled availability.
  static bool get isUnavailable => vacationMode || emergencyPause;

  // Days: 1 = Monday, 2 = Tuesday, 3 = Wednesday, 4 = Thursday,
  // 5 = Friday, 6 = Saturday, 7 = Sunday
  static Set<int> selectedDays = {1, 2, 3, 4, 5, 6};

  static TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  static TimeOfDay endTime = const TimeOfDay(hour: 19, minute: 0);

  static bool vacationMode = false;
  static DateTime? vacationStartDate;
  static DateTime? vacationEndDate;

  static bool emergencyPause = false;

  /// Update the session state with new availability settings.
  static void update({
    required Set<int> newDays,
    required TimeOfDay newStartTime,
    required TimeOfDay newEndTime,
    required bool newVacationMode,
    DateTime? newVacationStartDate,
    DateTime? newVacationEndDate,
    required bool newEmergencyPause,
  }) {
    selectedDays = Set<int>.from(newDays);
    startTime = newStartTime;
    endTime = newEndTime;
    vacationMode = newVacationMode;
    vacationStartDate = newVacationStartDate;
    vacationEndDate = newVacationEndDate;
    emergencyPause = newEmergencyPause;
    notifier.value++;
  }

  /// Reset the availability state to initial preview defaults.
  static void reset() {
    selectedDays = {1, 2, 3, 4, 5, 6};
    startTime = const TimeOfDay(hour: 9, minute: 0);
    endTime = const TimeOfDay(hour: 19, minute: 0);
    vacationMode = false;
    vacationStartDate = null;
    vacationEndDate = null;
    emergencyPause = false;
    notifier.value++;
  }
}

/// Metadata model for a day of the week.
class _DayOption {
  final int id;
  final String label;
  final String fullName;

  const _DayOption({
    required this.id,
    required this.label,
    required this.fullName,
  });
}

/// Screen: Availability (Provider Preview)
///
/// Closely matches the reference design:
/// - Circular back button returning to Provider Profile screen
/// - Centered title "Availability" with decorative top-right corner wave
/// - Working Days card with 7 circular day buttons (M T W T F S S) and active count badge
/// - Working Hours card with Start Time and End Time pickers and 12-hour AM/PM formatting
/// - Vacation Mode card with toggle switch and description
/// - Set Vacation Dates (Optional) card with From and To date pickers
/// - Emergency Pause card with red warning icon, toggle switch, and description
/// - Full-width orange-to-gold gradient Save button with validation
class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  static const Color _primaryOrange = Color(0xFFEA900B);
  static const Color _goldenYellow = Color(0xFFF8B51E);
  static const Color _darkNavy = Color(0xFF161B35);
  static const Color _offWhite = Color(0xFFF9F8F5);
  static const Color _slateGrey = Color(0xFF64748B);

  static const List<_DayOption> _days = [
    _DayOption(id: 1, label: 'M', fullName: 'Monday'),
    _DayOption(id: 2, label: 'T', fullName: 'Tuesday'),
    _DayOption(id: 3, label: 'W', fullName: 'Wednesday'),
    _DayOption(id: 4, label: 'T', fullName: 'Thursday'),
    _DayOption(id: 5, label: 'F', fullName: 'Friday'),
    _DayOption(id: 6, label: 'S', fullName: 'Saturday'),
    _DayOption(id: 7, label: 'S', fullName: 'Sunday'),
  ];

  late Set<int> _selectedDays;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late bool _vacationMode;
  DateTime? _vacationStartDate;
  DateTime? _vacationEndDate;
  late bool _emergencyPause;
  NearFixProviderApiRepository? _api;
  bool _loading = false;
  bool _loadFailed = false;
  bool _saving = false;
  int _version = 0;
  String _timeZone = 'Asia/Colombo';
  String? _sessionUserId;

  bool get _sameSession {
    final state = ProviderScope.containerOf(context, listen: false)
        .read(authSessionServiceProvider).state;
    return state.isAuthenticated && _sessionUserId != null &&
        state.userId == _sessionUserId;
  }

  @override
  void initState() {
    super.initState();
    _selectedDays = Set<int>.from(DemoAvailabilityStore.selectedDays);
    _startTime = DemoAvailabilityStore.startTime;
    _endTime = DemoAvailabilityStore.endTime;
    _vacationMode = DemoAvailabilityStore.vacationMode;
    _vacationStartDate = DemoAvailabilityStore.vacationStartDate;
    _vacationEndDate = DemoAvailabilityStore.vacationEndDate;
    _emergencyPause = DemoAvailabilityStore.emergencyPause;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      // Standalone previews do not have an application session.
    }
    if (container != null) {
      try {
        if (container.read(authSessionServiceProvider).state.isAuthenticated) {
          _sessionUserId = container.read(authSessionServiceProvider).state.userId;
          _selectedDays = {1, 2, 3, 4, 5, 6};
          _startTime = const TimeOfDay(hour: 9, minute: 0);
          _endTime = const TimeOfDay(hour: 19, minute: 0);
          _vacationMode = false;
          _vacationStartDate = null;
          _vacationEndDate = null;
          _emergencyPause = false;
          _api = container.read(nearFixProviderApiRepositoryProvider);
          _loading = true;
          _loadSchedule();
        } else {
          _loadFailed = true;
        }
      } catch (_) {
        _loadFailed = true;
      }
    }
  }

  Future<void> _loadSchedule() async {
    try {
      final data = await _api!.getMySchedule();
      if (!mounted) return;
      if (!_sameSession) throw StateError('Session changed');
      if (data != null) {
        final mask = data['workingDaysMask'] as int;
        TimeOfDay parseTime(String value) {
          final parts = value.split(':');
          return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
        }
        setState(() {
          _selectedDays = {for (var day = 1; day <= 7; day++) if (mask & (1 << (day - 1)) != 0) day};
          _startTime = parseTime(data['startTime'] as String);
          _endTime = parseTime(data['endTime'] as String);
          _timeZone = data['timeZone'] as String;
          _vacationMode = data['vacationEnabled'] as bool;
          _vacationStartDate = DateTime.tryParse(data['vacationStart'] as String? ?? '');
          _vacationEndDate = DateTime.tryParse(data['vacationEnd'] as String? ?? '');
          _emergencyPause = data['emergencyPause'] as bool;
          _version = data['version'] as int;
        });
      }
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _loadFailed = true; });
      _showError('Availability could not be loaded. Please reopen this screen.');
    }
  }

  void _toggleDay(int dayId) {
    setState(() {
      if (_selectedDays.contains(dayId)) {
        _selectedDays.remove(dayId);
      } else {
        _selectedDays.add(dayId);
      }
    });
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select date';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
      });
    }
  }

  Future<void> _pickVacationStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _vacationStartDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _vacationStartDate = picked;
        // If end date is now earlier than start date, clear or adjust it
        if (_vacationEndDate != null && _vacationEndDate!.isBefore(picked)) {
          _vacationEndDate = picked;
        }
      });
    }
  }

  Future<void> _pickVacationEndDate() async {
    final now = DateTime.now();
    final initial = _vacationEndDate ?? _vacationStartDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _vacationStartDate ?? DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _vacationEndDate = picked;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (_loading || _saving) return;
    if (_loadFailed) {
      _showError('Availability is unavailable. Please sign in and reopen this screen.');
      return;
    }
    final l10n = NearFixLocalizations.of(context);
    // 1. Validate working days
    if (_selectedDays.isEmpty) {
      _showError(l10n.errSelectAtLeastOneDay);
      return;
    }

    // 2. Validate working hours (End Time must be later than Start Time)
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      _showError(l10n.errEndTimeLater);
      return;
    }

    // 3. Validate vacation dates if provided
    final hasStart = _vacationStartDate != null;
    final hasEnd = _vacationEndDate != null;
    if ((hasStart && !hasEnd) || (!hasStart && hasEnd)) {
      _showError(l10n.errVacationBothDates);
      return;
    }
    if (hasStart && hasEnd && _vacationEndDate!.isBefore(_vacationStartDate!)) {
      _showError(l10n.errVacationEndBeforeStart);
      return;
    }

    if (_api != null) {
      if (!_sameSession) {
        _showError('Your session changed. Please reopen this screen.');
        return;
      }
      setState(() => _saving = true);
      String time(TimeOfDay value) => '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}:00';
      String? date(DateTime? value) => value == null ? null : '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
      try {
        final result = await _api!.setMySchedule({
          'workingDaysMask': _selectedDays.fold<int>(0, (mask, day) => mask | (1 << (day - 1))),
          'startTime': time(_startTime), 'endTime': time(_endTime), 'timeZone': _timeZone,
          'vacationEnabled': _vacationMode, 'vacationStart': date(_vacationStartDate),
          'vacationEnd': date(_vacationEndDate), 'emergencyPause': _emergencyPause, 'version': _version,
        });
        if (!mounted) return;
        if (!_sameSession) throw StateError('Session changed');
        _version = result['version'] as int;
      } catch (_) {
        if (!mounted) return;
        setState(() => _saving = false);
        _showError('Availability could not be saved. Please reopen and try again.');
        return;
      }
      if (mounted) setState(() => _saving = false);
    }

    // Keep the existing preview store synchronized after a confirmed save.
    if (_api == null) {
      DemoAvailabilityStore.update(
        newDays: _selectedDays,
        newStartTime: _startTime,
        newEndTime: _endTime,
        newVacationMode: _vacationMode,
        newVacationStartDate: _vacationStartDate,
        newVacationEndDate: _vacationEndDate,
        newEmergencyPause: _emergencyPause,
      );
    }

    // 5. Success feedback
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16A34A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.msgAvailabilitySavedSuccess,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.of(context).pop(true);
  }

  @override
  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: _offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Decorative orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 170,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _AvailabilityCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(context, l10n),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildWorkingDaysCard(l10n),
                              const SizedBox(height: 16),
                              _buildWorkingHoursCard(l10n),
                              const SizedBox(height: 16),
                              _buildVacationModeCard(l10n),
                              const SizedBox(height: 16),
                              _buildVacationDatesCard(l10n),
                              const SizedBox(height: 16),
                              _buildEmergencyPauseCard(l10n),
                              const SizedBox(height: 24),
                              _buildSaveButton(context, l10n),
                            ],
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
      ),
    );
  }

  Widget _buildHeader(BuildContext context, NearFixLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Semantics(
            label: l10n.back,
            button: true,
            child: NearFixTapSpotlightTarget(
              borderRadius: 21,
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF5EB),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: _darkNavy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n.availability,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _darkNavy,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkingDaysCard(NearFixLocalizations l10n) {
    final activeCount = _selectedDays.length;
    final activeText = l10n.daysActiveCount(activeCount);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.workingDays,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _darkNavy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.selectDaysAvailable,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _slateGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  activeText,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _darkNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _days.map((day) {
              final isSelected = _selectedDays.contains(day.id);
              final localizedLetter = l10n.dayLetter(day.id);
              final localizedFullName = l10n.dayName(day.id);
              return Semantics(
                key: ValueKey('day_${day.fullName}'),
                label: localizedFullName,
                selected: isSelected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggleDay(day.id),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isSelected ? _primaryOrange : const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: _primaryOrange.withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        localizedLetter.isNotEmpty ? localizedLetter : day.label,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : _darkNavy,
                        ),
                      ),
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

  Widget _buildWorkingHoursCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.workingHours,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _darkNavy,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            l10n.setWorkingHoursHero,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: _slateGrey,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTimePickerField(
                  label: l10n.startTime,
                  timeString: _formatTime(_startTime),
                  onTap: _pickStartTime,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildTimePickerField(
                  label: l10n.endTime,
                  timeString: _formatTime(_endTime),
                  onTap: _pickEndTime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimePickerField({
    required String label,
    required String timeString,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: _slateGrey,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF9F3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDE8D4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  color: _primaryOrange,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    timeString,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: _darkNavy,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _darkNavy,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVacationModeCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.vacationMode,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: _darkNavy,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.vacationModeSubtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _slateGrey,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: _vacationMode,
            activeThumbColor: _primaryOrange,
            activeTrackColor: const Color(0xFFFDE8D4),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFCBD5E1),
            onChanged: (val) {
              setState(() {
                _vacationMode = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVacationDatesCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.setVacationDates,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: _darkNavy,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildDatePickerTile(
                  label: l10n.from,
                  dateString: _vacationStartDate != null
                      ? _formatDate(_vacationStartDate)
                      : l10n.selectDate,
                  onTap: _pickVacationStartDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDatePickerTile(
                  label: l10n.to,
                  dateString: _vacationEndDate != null
                      ? _formatDate(_vacationEndDate)
                      : l10n.selectDate,
                  onTap: _pickVacationEndDate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDatePickerTile({
    required String label,
    required String dateString,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF9F3),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFDE8D4)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              color: _primaryOrange,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _slateGrey,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    dateString,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _darkNavy,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _slateGrey,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyPauseCard(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A161B35),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFEF4444),
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.emergencyPause,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: _darkNavy,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.emergencyPauseSubtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _slateGrey,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: _emergencyPause,
            activeThumbColor: const Color(0xFFEF4444),
            activeTrackColor: const Color(0xFFFEE2E2),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFCBD5E1),
            onChanged: (val) {
              setState(() {
                _emergencyPause = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context, NearFixLocalizations l10n) {
    return NearFixTapSpotlightTarget(
      borderRadius: 16,
      isNavigation: false,
      onTap: _handleSave,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_primaryOrange, _goldenYellow],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _primaryOrange.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            l10n.save,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _AvailabilityCornerWavePainter extends CustomPainter {
  const _AvailabilityCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.15, 0)
      ..cubicTo(
        size.width * 0.40,
        size.height * 0.35,
        size.width * 0.55,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.50,
        size.height * 0.42,
        size.width * 0.65,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
