import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/location/device_location_service.dart';
import '../../providers/models/provider_model.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_draft.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../utils/booking_schedule_utils.dart';
import '../widgets/booking_response_dialogs.dart';

/// Screen 7: NearFix Customer Booking Confirmation Screen.
/// Visual source of truth: Booking Confirmation App Screen.
///
/// Displays:
/// - Small rounded orange back arrow on the left, centred navy title
/// - "Please confirm your booking" heading & subtitle
/// - Card 1: Service Card with gear icon to edit services
/// - Card 2: Service Provider Card with Change Provider button and right arrow
/// - Card 3: Service Location Card with Change button and right arrow
/// - Card 4: Scheduled Date & Time Card with right arrow to pick date/time
/// - Wide orange-to-gold "Confirm Booking" button pinned above bottom safe area
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.initialProviderId,
    required this.initialServices,
    required this.initialLocation,
    this.initialScheduledDate,
    this.initialTimeSlot,
    this.initialOtherServiceDescription,
    this.initialEstimatedTotal,
    this.initialLatitude,
    this.initialLongitude,
  });

  final String initialProviderId;
  final List<String> initialServices;
  final String initialLocation;
  final DateTime? initialScheduledDate;
  final String? initialTimeSlot;
  final String? initialOtherServiceDescription;
  final num? initialEstimatedTotal;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  late BookingDraft _draft;
  late NearFixProvider _provider;
  bool _isSubmitting = false;
  String? _uncoveredNotice;
  BookingModel? _submissionResult;

  @visibleForTesting
  BookingModel? get submissionResult => _submissionResult;

  @visibleForTesting
  BookingDraft get currentDraft => _draft;

  @override
  void initState() {
    super.initState();
    final defaultDate =
        widget.initialScheduledDate ??
        DateTime.now().add(const Duration(days: 1));
    var defaultSlot = widget.initialTimeSlot ?? '09:00 AM – 11:00 AM';
    // Never start with a time that has already passed.
    if (!BookingScheduleUtils.isScheduledInFuture(defaultDate, defaultSlot)) {
      defaultSlot = const [
        '09:00 AM – 11:00 AM',
        '11:00 AM – 01:00 PM',
        '02:00 PM – 04:00 PM',
        '04:00 PM – 06:00 PM',
      ].firstWhere(
        (slot) => BookingScheduleUtils.isScheduledInFuture(defaultDate, slot),
        orElse: () => defaultSlot,
      );
    }

    _draft = BookingDraft(
      providerId: widget.initialProviderId,
      serviceNames: List<String>.from(widget.initialServices),
      location: widget.initialLocation,
      scheduledDate: defaultDate,
      timeSlot: defaultSlot,
      otherServiceDescription: widget.initialOtherServiceDescription,
      latitude: widget.initialLatitude,
      longitude: widget.initialLongitude,
    );

    _provider = ProviderRepository.getProviderById(_draft.providerId);
    _checkInitialCoverage();
  }

  void _checkInitialCoverage() {
    final covered = _checkCoverage(_provider, _draft.location);
    if (!covered && _provider.serviceAreas.isNotEmpty) {
      _uncoveredNotice =
          '${_provider.name} may not service ${_draft.location}.';
    } else {
      _uncoveredNotice = null;
    }
  }

  bool _checkCoverage(NearFixProvider provider, String location) {
    if (provider.serviceAreas.isEmpty) return true;
    final locLower = location.toLowerCase();
    for (final area in provider.serviceAreas) {
      if (locLower.contains(area.toLowerCase()) ||
          area.toLowerCase().contains(locLower)) {
        return true;
      }
    }
    // Also consider Colombo area coverage matching
    if (locLower.contains('colombo') &&
        provider.serviceAreas.any((a) => a.toLowerCase().contains('colombo'))) {
      return true;
    }
    return false;
  }

  num _calculateEstimatedTotal() {
    if (_draft.serviceNames.isEmpty) {
      return 0;
    }
    double totalLabour = 0;
    double transportFee = 0;
    for (final s in _draft.serviceNames) {
      final est = ProviderRepository.getEstimate(_draft.providerId, s);
      totalLabour += est.labourCharge;
      if (est.transportFee > transportFee) {
        transportFee = est.transportFee;
      }
    }
    return totalLabour + transportFee;
  }

  String _formatDate(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  String _formatScheduledDateTime(DateTime date, String slot) {
    return '${_formatDate(date)} • $slot';
  }

  String _getServiceCardTitle() {
    if (_draft.serviceNames.isEmpty) {
      return 'Other Service Request';
    }
    final cat = _provider.category;
    if (cat.toLowerCase().contains('ac')) {
      return 'AC Repair & Service';
    } else if (cat.toLowerCase().contains('electr')) {
      return 'Electrical Services';
    } else if (cat.toLowerCase().contains('plumb')) {
      return 'Plumbing & Pipe Repair';
    }
    return _draft.serviceNames.length == 1
        ? _draft.serviceNames.first
        : '$cat Services';
  }

  // ---------------------------------------------------------------------------
  // INTERACTION 1: Edit Services Bottom Sheet
  // ---------------------------------------------------------------------------
  void _openEditServicesSheet() {
    final available = _provider.services;
    final selectedTemp = Set<String>.from(_draft.serviceNames);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sheet Title
                    const NearFixCustomerText(
                      'Edit Services',
                      key: ValueKey('edit_services_sheet_title'),
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select services you need from ${_provider.name}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Services List
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: available.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = available[index];
                          final isSelected = selectedTemp.contains(item.name);

                          return InkWell(
                            key: ValueKey('edit_sheet_tile_${item.name}'),
                            onTap: () {
                              setSheetState(() {
                                if (isSelected) {
                                  selectedTemp.remove(item.name);
                                } else {
                                  selectedTemp.add(item.name);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFF7ED)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryOrange
                                      : const Color(0xFFE2E8F0),
                                  width: isSelected ? 1.6 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: item.dotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppTheme.primaryOrange
                                            : AppTheme.darkNavy,
                                        fontSize: 14.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppTheme.primaryOrange,
                                      size: 18,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Actions Row: Cancel & Save
                    Row(
                      children: [
                        // Cancel
                        Expanded(
                          child: OutlinedButton(
                            key: const ValueKey('cancel_edit_services_button'),
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const NearFixCustomerText(
                              'Cancel',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Save
                        Expanded(
                          child: ElevatedButton(
                            key: const ValueKey('save_services_button'),
                            onPressed: selectedTemp.isEmpty
                                ? null
                                : () {
                                    setState(() {
                                      _draft = _draft.copyWith(
                                        serviceNames: selectedTemp.toList(),
                                      );
                                    });
                                    Navigator.of(context).pop();
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryOrange,
                              disabledBackgroundColor: const Color(0xFFFED7AA),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: const NearFixCustomerText(
                              'Save',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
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

  // ---------------------------------------------------------------------------
  // INTERACTION 2: Change Provider (Top Professionals Picker Mode)
  // ---------------------------------------------------------------------------
  Future<void> _onChangeProviderTapped() async {
    final result = await context.push<String>(
      '/nearfix/providers/top?isPicker=true&category=${Uri.encodeComponent(_provider.category)}&location=${Uri.encodeComponent(_draft.location)}',
      extra: {
        'isPicker': true,
        'category': _provider.category,
        'location': _draft.location,
      },
    );

    if (result != null && result != _provider.id && mounted) {
      final newProv = ProviderRepository.getProviderById(result);

      // Check if the new provider supports all currently selected services
      final missingServices = _draft.serviceNames
          .where(
            (s) => !newProv.services.any(
              (ps) => ps.name.toLowerCase() == s.toLowerCase(),
            ),
          )
          .toList();

      if (missingServices.isNotEmpty) {
        // Ask customer to review selection
        final proceed = await showDialog<bool>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const NearFixCustomerText(
              'Review Service Selection',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            content: Text(
              '${newProv.name} does not offer: ${missingServices.join(", ")}.\n\nWould you like to switch to ${newProv.name} and update your selected services?',
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                key: const ValueKey('dialog_cancel_provider_change'),
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const NearFixCustomerText(
                  'Cancel',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ElevatedButton(
                key: const ValueKey('dialog_confirm_provider_change'),
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const NearFixCustomerText(
                  'Review Selection',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );

        if (proceed == true && mounted) {
          // Keep only overlapping services or default to new provider's first service
          final valid = _draft.serviceNames
              .where(
                (s) => newProv.services.any(
                  (ps) => ps.name.toLowerCase() == s.toLowerCase(),
                ),
              )
              .toList();

          setState(() {
            _provider = newProv;
            _draft = _draft.copyWith(
              providerId: newProv.id,
              serviceNames: valid.isNotEmpty
                  ? valid
                  : [newProv.services.first.name],
            );
            _checkInitialCoverage();
          });

          // Open edit services sheet for customer convenience
          _openEditServicesSheet();
        }
      } else {
        // Supported cleanly
        setState(() {
          _provider = newProv;
          _draft = _draft.copyWith(providerId: newProv.id);
          _checkInitialCoverage();
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // INTERACTION 3: Change Service Location (Your Location Picker Mode)
  // ---------------------------------------------------------------------------
  Future<void> _onChangeLocationTapped() async {
    final result = await context.push<String>(
      '/nearfix/location/set?isPicker=true&category=${Uri.encodeComponent(_provider.category)}&location=${Uri.encodeComponent(_draft.location)}',
      extra: {
        'isPicker': true,
        'category': _provider.category,
        'location': _draft.location,
      },
    );

    if (result != null && result.trim().isNotEmpty && mounted) {
      final newLoc = result.trim();
      final isCovered = _checkCoverage(_provider, newLoc);

      setState(() {
        _draft = _draft.copyWith(location: newLoc);
        if (!isCovered && _provider.serviceAreas.isNotEmpty) {
          _uncoveredNotice =
              '${_provider.name} may not service $newLoc. Choose another provider or edit location.';
        } else {
          _uncoveredNotice = null;
        }
      });

      if (!isCovered && _provider.serviceAreas.isNotEmpty && mounted) {
        // Show clear dialog letting customer choose another provider or edit location
        showDialog<void>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const NearFixCustomerText(
              'Location Coverage Notice',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            content: Text(
              '${_provider.name} does not declaredly service "$newLoc". You can select another provider in this area or edit your address.',
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop();
                  _onChangeLocationTapped();
                },
                child: const NearFixCustomerText('Edit Location'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop();
                  _onChangeProviderTapped();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const NearFixCustomerText(
                  'Change Provider',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // INTERACTION 4: Scheduled Date & Time Picker Bottom Sheet
  // ---------------------------------------------------------------------------
  void _openDateTimePickerSheet() {
    DateTime selectedDate = _draft.scheduledDate;
    String selectedSlot = _draft.timeSlot;

    const slots = [
      '09:00 AM – 11:00 AM',
      '11:00 AM – 01:00 PM',
      '02:00 PM – 04:00 PM',
      '04:00 PM – 06:00 PM',
    ];

    // Bookings may start only within the next 48 hours (rolling window, the
    // backend enforces the same rule). Show only dates with a slot in range.
    final now = DateTime.now();
    final latest = now.add(const Duration(hours: 48));
    bool slotAllowed(DateTime date, String slot) {
      final start = BookingScheduleUtils.parseScheduledStartTime(date, slot);
      return start.isAfter(now) && !start.isAfter(latest);
    }

    final today = DateTime(now.year, now.month, now.day);
    final availableDates = List.generate(
      3,
      (i) => today.add(Duration(days: i)),
    ).where((d) => slots.any((s) => slotAllowed(d, s))).toList();
    if (availableDates.isNotEmpty &&
        !availableDates.any(
          (d) =>
              d.year == selectedDate.year &&
              d.month == selectedDate.month &&
              d.day == selectedDate.day,
        )) {
      selectedDate = availableDates.first;
    }
    if (!slotAllowed(selectedDate, selectedSlot)) {
      selectedSlot = slots.firstWhere(
        (s) => slotAllowed(selectedDate, s),
        orElse: () => selectedSlot,
      );
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const NearFixCustomerText(
                    'Select Preferred Date & Time',
                    key: ValueKey('date_time_picker_title'),
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 18.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const NearFixCustomerText(
                    'Choose your preferred window. The provider will review and confirm.',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Horizontal Date Strip
                  const NearFixCustomerText(
                    'Preferred Date',
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: availableDates.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final d = availableDates[index];
                        final isSel =
                            d.year == selectedDate.year &&
                            d.month == selectedDate.month &&
                            d.day == selectedDate.day;

                        const weekdays = [
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                          'Sun',
                        ];
                        final weekdayStr = weekdays[d.weekday - 1];

                        return InkWell(
                          key: ValueKey('date_chip_${d.day}'),
                          onTap: () {
                            setSheetState(() {
                              selectedDate = d;
                              if (!slotAllowed(d, selectedSlot)) {
                                selectedSlot = slots.firstWhere(
                                  (s) => slotAllowed(d, s),
                                  orElse: () => selectedSlot,
                                );
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 60,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? AppTheme.primaryOrange
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSel
                                    ? AppTheme.primaryOrange
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  weekdayStr,
                                  style: TextStyle(
                                    color: isSel
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${d.day}',
                                  style: TextStyle(
                                    color: isSel
                                        ? Colors.white
                                        : AppTheme.darkNavy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Time Slots List
                  const NearFixCustomerText(
                    'Preferred Time Slot',
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    children: slots.map((slot) {
                      final isSel = selectedSlot == slot;
                      final allowed = slotAllowed(selectedDate, slot);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Opacity(
                          opacity: allowed ? 1 : 0.4,
                          child: InkWell(
                            key: ValueKey('slot_chip_$slot'),
                            onTap: allowed
                                ? () {
                                    setSheetState(() {
                                      selectedSlot = slot;
                                    });
                                  }
                                : null,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: isSel
                                    ? const Color(0xFFFFF7ED)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSel
                                      ? AppTheme.primaryOrange
                                      : const Color(0xFFE2E8F0),
                                  width: isSel ? 1.6 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 16,
                                    color: isSel
                                        ? AppTheme.primaryOrange
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    slot,
                                    style: TextStyle(
                                      color: isSel
                                          ? AppTheme.primaryOrange
                                          : AppTheme.darkNavy,
                                      fontSize: 13.5,
                                      fontWeight: isSel
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const ValueKey('cancel_date_time_button'),
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const NearFixCustomerText(
                            'Cancel',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          key: const ValueKey('apply_date_time_button'),
                          onPressed: () {
                            setState(() {
                              _draft = _draft.copyWith(
                                scheduledDate: selectedDate,
                                timeSlot: selectedSlot,
                              );
                            });
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: const NearFixCustomerText(
                            'Apply',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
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
      },
    );
  }

  // ---------------------------------------------------------------------------
  // CONFIRM BOOKING SUBMISSION
  // ---------------------------------------------------------------------------
  Future<void> _onConfirmBookingTapped() async {
    if (_isSubmitting) return;

    // Safe navigation: if this booking draft was already submitted,
    // display Request Sent Successfully popup directly without duplicating repository records.
    if (_submissionResult != null) {
      showNearFixDialog(
        context: context,
        child: RequestSentDialog(booking: _submissionResult!),
      );
      return;
    }

    final hasServices = _draft.serviceNames.isNotEmpty;
    final hasOther =
        _draft.otherServiceDescription != null &&
        _draft.otherServiceDescription!.trim().isNotEmpty;
    if (!hasServices && !hasOther) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Please select at least one service before booking.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Validate scheduled date/time is in future
    final isFuture = BookingScheduleUtils.isScheduledInFuture(
      _draft.scheduledDate,
      _draft.timeSlot,
      BookingClock.now(),
    );
    if (!isFuture) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Please select a future date and time for your booking.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final total = _calculateEstimatedTotal();
      String? liveBookingId;
      var liveSubmission = false;
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container == null && kReleaseMode) {
        throw StateError('Live booking session is unavailable.');
      }
      if (container != null) {
        if (_draft.latitude == null || _draft.longitude == null) {
          // The route did not carry coordinates (e.g. the customer came from
          // a typed/saved address): capture the device location now.
          try {
            final fix = await DeviceLocationService().getCurrent();
            _draft = _draft.copyWith(
              latitude: fix.latitude,
              longitude: fix.longitude,
            );
          } catch (_) {
            throw StateError(
              'Please allow location access in your browser or phone to book this service.',
            );
          }
        }
        final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
        final bookingApi = container.read(nearFixBookingApiRepositoryProvider);
        final providerServices = await discovery.getProviderServices(
          _draft.providerId,
        );
        final selectedName = _draft.serviceNames.firstOrNull;
        final service = providerServices
            .cast<Map<String, dynamic>>()
            .firstWhere(
              (item) =>
                  item['name']?.toString().trim().toLowerCase() ==
                  selectedName?.trim().toLowerCase(),
              orElse: () => providerServices.length == 1
                  ? Map<String, dynamic>.from(providerServices.first)
                  : const <String, dynamic>{},
            );
        final serviceId = service['serviceId']?.toString();
        final labour = service['fixedLabourChargeLkr'] as num?;
        final labourVersion = service['labourPriceVersionId']?.toString();
        if (serviceId == null || labour == null || labourVersion == null) {
          throw StateError(
            'The selected service has no live authorised price.',
          );
        }
        final timeMatch = RegExp(
          r'^(\d{1,2}):(\d{2})\s*(AM|PM)?',
          caseSensitive: false,
        ).firstMatch(_draft.timeSlot);
        var hour = int.tryParse(timeMatch?.group(1) ?? '') ?? 9;
        final minute = int.tryParse(timeMatch?.group(2) ?? '') ?? 0;
        final meridiem = timeMatch?.group(3)?.toUpperCase();
        if (meridiem == 'PM' && hour < 12) hour += 12;
        if (meridiem == 'AM' && hour == 12) hour = 0;
        final preferred = DateTime(
          _draft.scheduledDate.year,
          _draft.scheduledDate.month,
          _draft.scheduledDate.day,
          hour,
          minute,
        );
        final now = DateTime.now();
        final sameDay =
            preferred.year == now.year &&
            preferred.month == now.month &&
            preferred.day == now.day;
        final bookingType = sameDay ? 'SameDay' : 'Advance';
        final live = await bookingApi.createBooking(
          providerId: _draft.providerId,
          serviceId: serviceId,
          workDescription:
              _draft.otherServiceDescription?.trim().isNotEmpty == true
              ? _draft.otherServiceDescription!.trim()
              : _draft.serviceNames.join(', '),
          customerLatitude: _draft.latitude,
          customerLongitude: _draft.longitude,
          preferredAtUtc: preferred,
          bookingType: bookingType,
          visibleLabourChargeLkr: labour,
          labourPriceVersionId: labourVersion,
        );
        liveBookingId = live['bookingId']?.toString();
        if (liveBookingId == null || liveBookingId.isEmpty) {
          throw StateError('Backend booking confirmation is missing.');
        }
        liveSubmission = true;
      }
      final booking = await BookingRepository.createBookingRequest(
        _draft,
        providerName: _provider.name,
        providerAvatar: _provider.avatarAsset,
        category: _provider.category,
        estimatedTotal: total,
        liveBookingId: liveBookingId,
        isSimulated: !liveSubmission,
      );

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _submissionResult = booking;
      });

      // Show Request Sent Successfully popup immediately after saving
      showNearFixDialog(
        context: context,
        child: RequestSentDialog(booking: booking),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is ArgumentError
                  ? e.message.toString()
                  : e is AppException && e.message.isNotEmpty
                  ? e.message
                  : e is StateError
                  ? e.message
                  : 'Failed to submit booking. Please try again.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ignore: unused_element
  void _showSubmissionResultSheet(BookingModel booking) {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          key: const ValueKey('booking_success_sheet'),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success Badge
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF16A34A),
                    size: 38,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const NearFixCustomerText(
                'Booking Request Sent!',
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Request ID: ${booking.id}',
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Text(
                'Your request has been sent to ${booking.providerName}. They will review and confirm your preferred time slot.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),

              // Demo Mode Label
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: const NearFixCustomerText(
                  'Demo Mode: Booking request simulated',
                  style: TextStyle(
                    color: Color(0xFFC2410C),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Return Home / Done CTA
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey('booking_success_done_button'),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.go('/nearfix/home');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const NearFixCustomerText(
                    'Done',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Outer wrapper for desktop Chrome
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFBFBFB), // Screenshot off-white background
              boxShadow: [
                BoxShadow(
                  color: Color(0x10000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // Scrollable Body
                  Positioned.fill(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),

                          // Top Navigation Bar
                          _buildTopBar(),

                          const SizedBox(height: 20),

                          // Header Text Section
                          _buildHeaderSection(),

                          const SizedBox(height: 18),

                          // Card 1: Service Card
                          _buildServiceCard(),

                          const SizedBox(height: 14),

                          // Card 2: Service Provider Card
                          _buildProviderCard(),

                          const SizedBox(height: 14),

                          // Card 3: Service Location Card
                          _buildLocationCard(),

                          const SizedBox(height: 14),

                          // Card 4: Scheduled Date & Time Card
                          _buildScheduleCard(),

                          // Bottom clearance for floating CTA
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom Button Bar
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildBottomConfirmBar(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Small rounded orange circular back button on left
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const ValueKey('booking_back_button'),
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: AppTheme.primaryOrange,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),

          // Centred Navy Title
          const NearFixCustomerText(
            'Booking Confirmation',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        NearFixCustomerText(
          'Please confirm your booking',
          style: TextStyle(
            color: AppTheme.darkNavy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 6),
        NearFixCustomerText(
          'Review the details below before sending your booking request.',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // CARD 1: Service Card
  // ---------------------------------------------------------------------------
  Widget _buildServiceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Circular Orange Icon Container
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppTheme.primaryOrange,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.build_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 14),

          // Titles Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _getServiceCardTitle(),
                  key: const ValueKey('service_card_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _draft.serviceNames.isNotEmpty
                      ? (_draft.otherServiceDescription != null &&
                                _draft.otherServiceDescription!
                                    .trim()
                                    .isNotEmpty
                            ? '${_draft.serviceNames.join(' • ')} • Other: ${_draft.otherServiceDescription}'
                            : _draft.serviceNames.join(' • '))
                      : 'Other: ${_draft.otherServiceDescription ?? "Custom Request"}',
                  key: const ValueKey('service_card_subtitle'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Gear Icon Button
          InkWell(
            key: const ValueKey('edit_services_button'),
            onTap: _openEditServicesSheet,
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.settings_outlined,
                color: Color(0xFF64748B),
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARD 2: Service Provider Card
  // ---------------------------------------------------------------------------
  Widget _buildProviderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Service Provider label & Change Provider link
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: NearFixCustomerText(
                  'Service Provider',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('change_provider_button'),
                onTap: _onChangeProviderTapped,
                child: const NearFixCustomerText(
                  'Change Provider',
                  style: TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Provider Row
          InkWell(
            key: const ValueKey('provider_card_row'),
            onTap: _onChangeProviderTapped,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                // Avatar with circular border
                NearFixProviderAvatar(
                  providerId: _provider.id,
                  providerName: _provider.name,
                  avatarAsset: _provider.avatarAsset,
                  size: 48,
                  borderWidth: 1.5,
                  borderColor: AppTheme.primaryOrange.withAlpha(80),
                ),
                const SizedBox(width: 12),

                // Name & Rating
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _provider.name,
                        key: const ValueKey('provider_name_text'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFF59E0B),
                            size: 16,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _provider.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${_provider.reviewCount} reviews)',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Right Arrow
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF64748B),
                  size: 24,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARD 3: Service Location Card
  // ---------------------------------------------------------------------------
  Widget _buildLocationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Service Location label & Change link
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: NearFixCustomerText(
                  'Service Location',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('change_location_button'),
                onTap: _onChangeLocationTapped,
                child: const NearFixCustomerText(
                  'Change',
                  style: TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Location Row
          InkWell(
            key: const ValueKey('location_card_row'),
            onTap: _onChangeLocationTapped,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                // Circular pin container
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF7ED),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.location_on_rounded,
                      color: AppTheme.primaryOrange,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Label & Address
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _draft.locationLabel,
                        key: const ValueKey('location_label_text'),
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _draft.location,
                        key: const ValueKey('location_address_text'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Right Arrow
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF64748B),
                  size: 24,
                ),
              ],
            ),
          ),

          // Coverage Warning if applicable
          if (_uncoveredNotice != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _uncoveredNotice!,
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

  // ---------------------------------------------------------------------------
  // CARD 4: Scheduled Date & Time Card
  // ---------------------------------------------------------------------------
  Widget _buildScheduleCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        key: const ValueKey('schedule_card_row'),
        onTap: _openDateTimePickerSheet,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            // Circular Calendar Icon Container
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF7ED),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.calendar_month_outlined,
                  color: AppTheme.primaryOrange,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Title & Value
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const NearFixCustomerText(
                    'Scheduled Date & Time',
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatScheduledDateTime(
                      _draft.scheduledDate,
                      _draft.timeSlot,
                    ),
                    key: const ValueKey('scheduled_datetime_text'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Right Arrow
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF64748B),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BOTTOM CONFIRM BUTTON
  // ---------------------------------------------------------------------------
  Widget _buildBottomConfirmBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35FE5800),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            key: const ValueKey('confirm_booking_button'),
            onPressed: _isSubmitting ? null : _onConfirmBookingTapped,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const NearFixCustomerText(
                    'Confirm Booking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
