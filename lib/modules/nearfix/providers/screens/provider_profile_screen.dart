import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/errors/app_exception.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../feedback/models/customer_review.dart';
import '../models/provider_model.dart';
import '../repositories/provider_repository.dart';
import '../widgets/nearfix_provider_avatar.dart';
import 'service_details_screen.dart';

/// Screen 5: NearFix Customer Provider Profile Screen.
/// Visual source of truth: Image 1 of NearFix Customer Workflow.
class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({
    super.key,
    required this.providerId,
    this.initialLocation,
    this.initialCategory,
    this.initialServices,
    this.initialOtherServiceDescription,
    this.initialLatitude,
    this.initialLongitude,
  });

  final String providerId;
  final String? initialLocation;
  final String? initialCategory;
  final List<String>? initialServices;
  final String? initialOtherServiceDescription;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  late NearFixProvider _provider;

  /// True while a real (backend) provider is still being fetched, so the
  /// placeholder profile is never shown for a live provider id.
  bool _awaitingLive = false;

  /// True once the profile shows a real (backend) provider. A live booking is
  /// for exactly one of the services this provider registered.
  bool _isLiveProvider = false;

  static final RegExp _guidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  final Set<String> _selectedServiceNames = <String>{};
  bool _isOthersSelected = false;
  late final TextEditingController _otherDescriptionController;
  String? _otherDescriptionError;

  @override
  void initState() {
    super.initState();
    _provider = ProviderRepository.getProviderById(widget.providerId);
    _awaitingLive =
        !BookingRepository.isDemoMode &&
        _guidPattern.hasMatch(widget.providerId.trim());
    _otherDescriptionController = TextEditingController(
      text: widget.initialOtherServiceDescription ?? '',
    );
    if (widget.initialOtherServiceDescription != null &&
        widget.initialOtherServiceDescription!.trim().isNotEmpty) {
      _isOthersSelected = true;
    }

    if (widget.initialServices != null && widget.initialServices!.isNotEmpty) {
      _selectedServiceNames.addAll(widget.initialServices!);
    } else if (widget.initialCategory != null &&
        widget.initialCategory!.trim().isNotEmpty) {
      final cat = widget.initialCategory!.toLowerCase().trim();
      for (final s in _provider.services) {
        final sName = s.name.toLowerCase();
        if (sName == cat || sName.contains(cat) || cat.contains(sName)) {
          _selectedServiceNames.add(s.name);
          break;
        }
      }
    }
    _loadLiveProvider();
  }

  Future<void> _loadLiveProvider() async {
    if (BookingRepository.isDemoMode) return;
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) {
      if (_awaitingLive) setState(() => _awaitingLive = false);
      return;
    }
    try {
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final details = await discovery.getProviderById(widget.providerId);
      final servicesRows = await discovery.getProviderServices(widget.providerId);
      final availability = await discovery.getProviderAvailability(widget.providerId);
      final reviewsRows = await discovery.getProviderReviews(widget.providerId);
      if (!mounted) return;

      final services = servicesRows
          .map((row) {
            final name = row['name']?.toString().trim() ?? '';
            return ProviderServiceItem(
              name: name,
              dotColor: const Color(0xFF0D9488),
            );
          })
          .where((s) => s.name.isNotEmpty)
          .toList();

      final reviews = reviewsRows.map((row) {
        final reviewer = row['customerName']?.toString().trim() ?? 'Customer';
        final parts = reviewer.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
        final initials = parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : (reviewer.isNotEmpty ? reviewer[0].toUpperCase() : 'C');
        return CustomerReview(
          id: row['ratingId']?.toString() ?? '',
          providerId: widget.providerId,
          reviewerName: reviewer,
          initials: initials,
          rating: (row['stars'] as num?)?.toDouble() ?? 0,
          date: (row['publishedAtUtc'] ?? row['submittedAtUtc'] ?? row['createdAtUtc'])
                  ?.toString()
                  .split('T')
                  .first ??
              'Recent',
          isVerifiedCustomer: true,
          comment: row['reviewText']?.toString() ?? '',
        );
      }).toList();

      // Rating comes from the provider's real published reviews.
      final summary = details['rating'] is Map
          ? Map<String, dynamic>.from(details['rating'] as Map)
          : const <String, dynamic>{};
      final reviewCount =
          (summary['publishedCount'] as num?)?.toInt() ?? reviews.length;
      final avgRating = (summary['averageRating'] as num?)?.toDouble() ??
          (reviews.isNotEmpty
              ? reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                  reviews.length
              : 0.0);
      final positive =
          ((summary['fourStars'] as num?)?.toInt() ?? 0) +
          ((summary['fiveStars'] as num?)?.toInt() ?? 0);
      final positivePercent = reviewCount > 0
          ? '${(positive * 100 / reviewCount).round()}%'
          : '0%';

      // Real distance from the customer's confirmed location.
      double distanceKm = 0;
      if (widget.initialLatitude != null && widget.initialLongitude != null) {
        try {
          final rows = await discovery.searchServices(
            query: details['displayName']?.toString(),
            latitude: widget.initialLatitude,
            longitude: widget.initialLongitude,
          );
          for (final row in rows) {
            if (row['providerId']?.toString() == widget.providerId) {
              final meters = row['approximateDistanceMeters'] as num?;
              if (meters != null) distanceKm = meters.toDouble() / 1000;
              break;
            }
          }
        } catch (_) {}
      }
      if (!mounted) return;

      // The provider's registered district. A live provider never shows the
      // placeholder profile's area.
      final district = details['serviceArea']?.toString().trim() ?? '';
      final serviceArea = district.isNotEmpty
          ? '$district, Sri Lanka'
          : NearFixLocalizations.of(context).providerLocationUnavailable;

      final years = (details['experienceYears'] as num?)?.toInt() ?? 0;
      final isAvailable = availability['isAvailable'] == true ||
          details['isAvailable'] == true ||
          availability['status']?.toString().toLowerCase() == 'available';
      final categories = details['categories'] is List
          ? (details['categories'] as List)
              .whereType<Map>()
              .map((c) => c['name']?.toString() ?? '')
              .where((c) => c.isNotEmpty)
              .toList()
          : const <String>[];

      final liveProvider = NearFixProvider(
        id: widget.providerId,
        name: details['displayName']?.toString() ??
            details['name']?.toString() ??
            _provider.name,
        category: widget.initialCategory ??
            (categories.isNotEmpty ? categories.first : _provider.category),
        avatarAsset: 'assets/images/nearfix/provider_avatar.png',
        rating: avgRating,
        reviewCount: reviewCount,
        distanceKm: distanceKm,
        isAvailable: isAvailable,
        isVerified: details['verificationStatus']?.toString() == 'Verified' ||
            details['isVerified'] == true,
        completedJobs: '${details['completedJobsCount'] ?? 0}',
        experienceYears: _experienceLabel(years),
        positiveReviewsPercent: positivePercent,
        about: details['description']?.toString().trim().isNotEmpty == true
            ? details['description'].toString()
            : (details['professionalDescription']?.toString() ??
                details['about']?.toString() ??
                ''),
        services: services,
        serviceArea: serviceArea,
        serviceAreas: [serviceArea],
        // Never the placeholder's demo number; fetched on Call instead.
        phone: details['phone']?.toString() ?? '',
        sampleReviews: reviews,
      );

      ProviderRepository.cacheLiveProvider(liveProvider);
      setState(() {
        _provider = liveProvider;
        _awaitingLive = false;
        _isLiveProvider = true;
        // Drop placeholder selections the live provider does not offer, and
        // keep one service: a booking is for a single registered service.
        final liveNames = services.map((s) => s.name).toSet();
        _selectedServiceNames.removeWhere((n) => !liveNames.contains(n));
        if (_selectedServiceNames.length > 1) {
          final first = _selectedServiceNames.first;
          _selectedServiceNames
            ..clear()
            ..add(first);
        }
        if (_selectedServiceNames.isEmpty && liveProvider.services.isNotEmpty) {
          _selectedServiceNames.add(liveProvider.services.first.name);
        }
      });
    } catch (_) {
      // Keep screen stable if live lookup fails.
      if (mounted && _awaitingLive) setState(() => _awaitingLive = false);
    }
  }

  /// Shows the same experience the provider chose at registration
  /// (the backend stores the lower bound of the chosen range).
  static String _experienceLabel(int years) {
    switch (years) {
      case 0:
        return '< 1 Yr';
      case 1:
        return '1–2 Yrs';
      case 3:
        return '3–4 Yrs';
      case 5:
        return '5–10 Yrs';
      default:
        return years > 10 ? '10+ Yrs' : (years == 1 ? '1 Yr' : '$years Yrs');
    }
  }

  @override
  void dispose() {
    _otherDescriptionController.dispose();
    super.dispose();
  }

  void _onShareTapped() {
    final servicesText = _provider.services.map((s) => s.name).join(' • ');
    final clipboardText = '${_provider.name}\n$servicesText';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              key: const ValueKey('share_provider_sheet'),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Small grey drag handle
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Centred navy "Share provider" heading
                    const NearFixCustomerText(
                      'Share provider',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Rounded summary card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Circular photo with orange photo border
                          NearFixProviderAvatar(
                            providerId: _provider.id,
                            providerName: _provider.name,
                            avatarAsset: _provider.avatarAsset,
                            size: 54,
                            borderWidth: 2.0,
                          ),
                          const SizedBox(width: 14),

                          // Name and public services separated by dots
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _provider.name,
                                  key: const ValueKey('share_provider_name'),
                                  style: const TextStyle(
                                    color: AppTheme.darkNavy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  servicesText,
                                  key: const ValueKey(
                                    'share_provider_services',
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Full-width orange "Copy provider details" button with white copy icon
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: InkWell(
                        key: const ValueKey('copy_provider_details_button'),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: clipboardText));
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: NearFixCustomerText(
                                'Provider details copied',
                              ),
                              duration: Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(25),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrange,
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x35FE5800),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.copy_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              NearFixCustomerText(
                                'Copy provider details',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Full-width orange-outline "Cancel" button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: InkWell(
                        key: const ValueKey('cancel_share_button'),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                        },
                        borderRadius: BorderRadius.circular(25),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: AppTheme.primaryOrange,
                              width: 1.8,
                            ),
                          ),
                          child: const Center(
                            child: NearFixCustomerText(
                              'Cancel',
                              style: TextStyle(
                                color: AppTheme.primaryOrange,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
      },
    );
  }

  bool _isCalling = false;

  void _showCallMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// Opens the phone dialer with the provider's registered mobile number.
  Future<void> _onCallTapped() async {
    if (_isCalling) return;
    if (!_guidPattern.hasMatch(widget.providerId)) {
      // Sample providers carry made-up numbers that must never be dialled.
      _showCallMessage('Calling is available for registered providers only.');
      return;
    }
    _isCalling = true;
    try {
      var phone = _provider.phone.trim();
      if (phone.isEmpty) {
        final container = ProviderScope.containerOf(context, listen: false);
        phone =
            await container
                .read(nearFixDiscoveryApiRepositoryProvider)
                .getProviderPhone(widget.providerId) ??
            '';
      }
      if (!mounted) return;
      final dialable = phone.replaceAll(RegExp(r'[^0-9+]'), '');
      if (dialable.isEmpty) {
        _showCallMessage('${_provider.name} has not added a phone number yet.');
        return;
      }
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: dialable),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showCallMessage('Could not open the phone app. Call $phone.');
      }
    } on UnauthorizedException {
      if (mounted) {
        _showCallMessage('Sign in to call this provider, then try again.');
      }
    } on NotFoundException {
      if (mounted) {
        _showCallMessage('${_provider.name} has not added a phone number yet.');
      }
    } catch (_) {
      if (mounted) {
        _showCallMessage('Could not get the phone number. Please try again.');
      }
    } finally {
      _isCalling = false;
    }
  }

  void _navigateToServiceDetails(
    List<String> services, {
    String? otherServiceDescription,
  }) {
    final servicesParam = services.join(',');
    final location = widget.initialLocation ?? 'Colombo 03, Colombo';

    final queryParams = <String, String>{
      'providerId': _provider.id,
      'location': location,
    };
    if (services.isNotEmpty) {
      queryParams['services'] = servicesParam;
    }
    if (otherServiceDescription != null && otherServiceDescription.isNotEmpty) {
      queryParams['other'] = otherServiceDescription;
    }

    final uri = Uri(
      path: '/nearfix/services/details',
      queryParameters: queryParams,
    );

    if (GoRouter.maybeOf(context) != null) {
      context.push(
        uri.toString(),
        extra: {
          'providerId': _provider.id,
          'services': services,
          'serviceNames': services,
          'serviceName': services.isNotEmpty
              ? services.first
              : 'Other service request',
          'location': location,
          'otherServiceDescription': otherServiceDescription,
          'latitude': widget.initialLatitude,
          'longitude': widget.initialLongitude,
        },
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailsScreen(
            providerId: _provider.id,
            serviceNames: services,
            serviceName: services.isNotEmpty
                ? services.first
                : 'Other service request',
            location: location,
            otherServiceDescription: otherServiceDescription,
            latitude: widget.initialLatitude,
            longitude: widget.initialLongitude,
          ),
        ),
      );
    }
  }

  void _onRequestServiceTapped() {
    final hasListedSelection = _selectedServiceNames.isNotEmpty;
    final hasOthersSelection = _isOthersSelected;

    // Offline and Busy providers are listed, but only an Available one can
    // take a booking (the backend enforces this too).
    if (_isLiveProvider && !_provider.isAvailable) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const ValueKey('provider_not_available_for_booking'),
          content: Text(
            NearFixLocalizations.of(context).providerNotAvailableForBooking,
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // A live booking needs one of the provider's registered services; Others
    // only adds a description to it.
    if (_isLiveProvider && !hasListedSelection) {
      final l10n = NearFixLocalizations.of(context);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _provider.services.isEmpty
                ? l10n.providerHasNoServicesYet
                : l10n.selectOneProviderService,
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 1. Require at least one selection (either listed services or Others)
    if (!hasListedSelection && !hasOthersSelection) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText('Please select at least one service.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 2. If Others is selected but description is blank, show error and stay on Screen 5
    if (hasOthersSelection) {
      final desc = _otherDescriptionController.text.trim();
      if (desc.isEmpty) {
        setState(() {
          _otherDescriptionError = 'Please describe the service you need';
        });
        return;
      }
    }

    // 3. Valid submission
    final selectedServices = _selectedServiceNames.toList();
    final otherDesc = hasOthersSelection
        ? _otherDescriptionController.text.trim()
        : null;

    _navigateToServiceDetails(
      selectedServices,
      otherServiceDescription: otherDesc,
    );
  }

  void _onSeeAllReviewsTapped() {
    context.push('/nearfix/providers/${_provider.id}/reviews');
  }

  void _onServiceAreaTapped() {
    final areas = _provider.serviceAreas;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              key: const ValueKey('service_areas_sheet'),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Small grey drag handle
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Centred navy "Service Areas" heading
                    const NearFixCustomerText(
                      'Service Areas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // NearFix Orange Accent Bar
                    Container(
                      width: 28,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryOrange,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Provider Name Subtitle
                    Text(
                      _provider.name,
                      key: const ValueKey('service_areas_provider_name'),
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Covered Areas List or Empty State (Scrollable if needed)
                    if (areas.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Column(
                            children: const [
                              Icon(
                                Icons.location_off_outlined,
                                size: 36,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(height: 8),
                              NearFixCustomerText(
                                'Service areas not available.',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.42,
                        ),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: areas.map((area) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEFF6FF),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.location_on_outlined,
                                            color: Color(0xFF2563EB),
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          area,
                                          style: const TextStyle(
                                            color: AppTheme.darkNavy,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.1,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Full-width orange "Done" button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: InkWell(
                        key: const ValueKey('service_areas_done_button'),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                        },
                        borderRadius: BorderRadius.circular(25),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrange,
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x35FE5800),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: NearFixCustomerText(
                              'Done',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_awaitingLive) {
      return const Scaffold(
        backgroundColor: AppTheme.scaffoldBg,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryOrange),
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Desktop preview frame
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.scaffoldBg,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // Scrollable Profile Content
                  Positioned.fill(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),

                          // Top Navigation Bar (Back button, Centred Title, Share icon)
                          _buildTopBar(),

                          const SizedBox(height: 16),

                          // Provider Summary Profile Card
                          _buildProfileCard(),

                          const SizedBox(height: 14),

                          // Three-Column Stats Row
                          _buildStatsRowCard(),

                          const SizedBox(height: 18),

                          // About Section
                          _buildSectionTitle('About'),
                          const SizedBox(height: 8),
                          _buildAboutCard(),

                          const SizedBox(height: 18),

                          // Services Section (Two-column tiles with coloured dots and Others)
                          _buildSectionTitle('Select Services'),
                          const SizedBox(height: 8),
                          _buildServicesTiles(),
                          _buildOtherDescriptionSection(),

                          const SizedBox(height: 18),

                          // Service Area Section (with Sri Lankan locations)
                          _buildSectionTitle('Service Area'),
                          const SizedBox(height: 8),
                          _buildServiceAreaCard(),

                          const SizedBox(height: 18),

                          // Customer Reviews Section with Preview Card and Blue "See All"
                          _buildReviewsSection(),

                          // Bottom clearance for floating action buttons
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),

                  // Pinned / Floating Bottom Bar (Call & Request Service)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildBottomActionBar(),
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
    return Stack(
      alignment: Alignment.center,
      children: [
        // Left-aligned circular white back button
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.darkNavy,
                  size: 20,
                ),
              ),
            ),
          ),
        ),

        // Centred Title: Provider Profile
        const NearFixCustomerText(
          'Provider Profile',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.darkNavy,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),

        // Right-aligned share icon button
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(
            key: const ValueKey('share_profile_button'),
            onTap: _onShareTapped,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.share_outlined,
                  color: AppTheme.darkNavy,
                  size: 19,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Circular Profile Photo with Orange Ring and optional green status dot
          Stack(
            clipBehavior: Clip.none,
            children: [
              NearFixProviderAvatar(
                providerId: _provider.id,
                providerName: _provider.name,
                avatarAsset: _provider.avatarAsset,
                size: 70,
                borderWidth: 2.2,
              ),
              if (_provider.isAvailable)
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),

          // Provider Information Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name
                Text(
                  _provider.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 5),

                // Rating & Review Count
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFF59E0B),
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _provider.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '(${_provider.reviewCount} reviews)',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),

                // Verification and Distance Badges Row
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    // Verified Pro Badge
                    if (_provider.isVerified)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF16A34A),
                              size: 13,
                            ),
                            SizedBox(width: 4),
                            NearFixCustomerText(
                              'Verified Pro',
                              style: TextStyle(
                                color: Color(0xFF15803D),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Distance Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Color(0xFF2563EB),
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_provider.distanceKm.toStringAsFixed(1)} km away',
                            style: const TextStyle(
                              color: Color(0xFF1D4ED8),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRowCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Stat 1: Completed Jobs
          Expanded(
            child: _buildStatItem(
              value: _provider.completedJobs,
              label: 'Completed Jobs',
            ),
          ),

          // Divider
          Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),

          // Stat 2: Experience
          Expanded(
            child: _buildStatItem(
              value: _provider.experienceYears,
              label: 'Experience',
            ),
          ),

          // Divider
          Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),

          // Stat 3: Positive Reviews
          Expanded(
            child: _buildStatItem(
              value: _provider.positiveReviewsPercent,
              label: 'Positive Reviews',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({required String value, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.darkNavy,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppTheme.darkNavy,
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildAboutCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        _provider.about,
        style: const TextStyle(
          color: Color(0xFF334155),
          fontSize: 13.5,
          height: 1.45,
          letterSpacing: -0.1,
        ),
      ),
    );
  }

  Widget _buildServicesTiles() {
    if (_isLiveProvider && _provider.services.isEmpty) {
      return Padding(
        key: const ValueKey('provider_no_services'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          NearFixLocalizations.of(context).providerHasNoServicesYet,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    final serviceTiles = _provider.services
        .map((s) => _buildServiceTile(s))
        .toList();
    final allTiles = <Widget>[...serviceTiles, _buildOthersTile()];

    final half = (allTiles.length / 2).ceil();
    final col1 = allTiles.take(half).toList();
    final col2 = allTiles.skip(half).toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column 1
        Expanded(child: Column(children: col1)),
        const SizedBox(width: 10),
        // Column 2
        Expanded(child: Column(children: col2)),
      ],
    );
  }

  Widget _buildOthersTile() {
    final isSelected = _isOthersSelected;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: const ValueKey('service_tile_others'),
        onTap: () {
          setState(() {
            _isOthersSelected = !_isOthersSelected;
            if (!_isOthersSelected) {
              _otherDescriptionError = null;
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          key: const ValueKey('service_tile_Others'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryOrange
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.6 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              // Colored Dot (slate grey dot for Others)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF64748B),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              // Service Name
              Expanded(
                child: NearFixCustomerText(
                  'Others',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? AppTheme.primaryOrange
                        : AppTheme.darkNavy,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primaryOrange,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtherDescriptionSection() {
    if (!_isOthersSelected) return const SizedBox.shrink();

    final hasError = _otherDescriptionError != null;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NearFixCustomerText(
            'Describe the service you need',
            key: ValueKey('describe_service_label'),
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFE2E8F0),
                width: hasError ? 1.4 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: TextField(
              key: const ValueKey('other_service_description_field'),
              controller: _otherDescriptionController,
              minLines: 3,
              maxLines: 5,
              onChanged: (_) {
                if (_otherDescriptionError != null) {
                  setState(() {
                    _otherDescriptionError = null;
                  });
                }
              },
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: context.customerLabel('Tell us what work you need.'),
                hintStyle: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                ),
                contentPadding: const EdgeInsets.all(12),
                border: InputBorder.none,
              ),
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 14,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _otherDescriptionError!,
                    key: const ValueKey('other_service_error_text'),
                    style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildServiceTile(ProviderServiceItem service) {
    final isSelected = _selectedServiceNames.contains(service.name);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: ValueKey('service_tile_${service.name}'),
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedServiceNames.remove(service.name);
            } else {
              // A live booking is for one service, so choosing another
              // replaces the previous choice.
              if (_isLiveProvider) _selectedServiceNames.clear();
              _selectedServiceNames.add(service.name);
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryOrange
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.6 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              // Colored Dot
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: service.dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              // Service Name
              Expanded(
                child: Text(
                  service.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? AppTheme.primaryOrange
                        : AppTheme.darkNavy,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primaryOrange,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceAreaCard() {
    return InkWell(
      key: const ValueKey('service_area_row_button'),
      onTap: _onServiceAreaTapped,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080F172A),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Blue Pin Circle Icon
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFF2563EB),
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Provider's Actual Sri Lankan Service Area (one-line preview with ellipsis)
            Expanded(
              child: Text(
                _provider.serviceArea,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Chevron Right Icon
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    final reviews = _provider.sampleReviews;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row: "Customer Reviews" and blue "See All"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const NearFixCustomerText(
              'Customer Reviews',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            InkWell(
              key: const ValueKey('see_all_reviews_button'),
              onTap: _onSeeAllReviewsTapped,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: NearFixCustomerText(
                  'See All',
                  style: TextStyle(
                    color: Color(0xFF2563EB), // Blue action
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Preview Review Card (or empty state)
        if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: const Center(
              child: NearFixCustomerText(
                'No reviews yet.',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        else
          _buildReviewPreviewCard(reviews.first),
      ],
    );
  }

  Widget _buildReviewPreviewCard(CustomerReview review) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Initials Avatar, Name & Date, Star Rating
          Row(
            children: [
              // Initials Avatar
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E3A8A), // Navy blue avatar circle
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    review.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Name & Verification/Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      review.isVerifiedCustomer
                          ? 'Verified Customer • ${review.date}'
                          : review.date,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // 5 Star Rating
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  return const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFF59E0B),
                    size: 15,
                  );
                }),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Quoted Review Comment
          Text(
            '“${review.comment}”',
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 13,
              fontStyle: FontStyle.italic,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFF1F5F9))),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Call Button (White with orange border)
          Expanded(
            flex: 2,
            child: InkWell(
              key: const ValueKey('call_provider_button'),
              onTap: _onCallTapped,
              borderRadius: BorderRadius.circular(25),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: AppTheme.primaryOrange, width: 1.8),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.phone_rounded,
                          color: AppTheme.primaryOrange,
                          size: 19,
                        ),
                        SizedBox(width: 8),
                        NearFixCustomerText(
                          'Call',
                          style: TextStyle(
                            color: AppTheme.primaryOrange,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Request Service -> Button (Solid Orange)
          Expanded(
            flex: 3,
            child: InkWell(
              key: const ValueKey('request_service_button'),
              onTap: _onRequestServiceTapped,
              borderRadius: BorderRadius.circular(25),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x35FE5800),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        NearFixCustomerText(
                          'Request Service',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
