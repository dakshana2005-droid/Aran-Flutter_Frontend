import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/booking_confirmation_screen.dart';
import '../../quotations/models/service_estimate.dart';
import '../models/provider_model.dart';
import '../repositories/provider_repository.dart';

/// Screen 6: NearFix Customer Service Details Screen.
/// Visual source of truth: Image A of NearFix Customer Workflow.
/// Supports both single service and multi-service selection from Provider Profile (Screen 5).
class ServiceDetailsScreen extends StatefulWidget {
  const ServiceDetailsScreen({
    super.key,
    required this.providerId,
    this.serviceNames = const ['AC Repair'],
    String? serviceName,
    this.location = 'Colombo 03, Colombo',
    this.isReadOnly = false,
    this.openedFromBookingSummary = false,
    this.bookingId,
    this.approvedTotal,
    this.otherServiceDescription,
    this.latitude,
    this.longitude,
  }) : _legacyServiceName = serviceName;

  final String providerId;
  final List<String> serviceNames;
  final String? _legacyServiceName;
  final String location;
  final bool isReadOnly;
  final bool openedFromBookingSummary;
  final String? bookingId;
  final num? approvedTotal;
  final String? otherServiceDescription;
  final double? latitude;
  final double? longitude;

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  late NearFixProvider _provider;
  late final List<String> _services;

  @override
  void initState() {
    super.initState();
    _provider = ProviderRepository.getProviderById(widget.providerId);

    if (widget.serviceNames.isNotEmpty) {
      _services = List<String>.from(widget.serviceNames);
    } else if (widget._legacyServiceName != null &&
        widget._legacyServiceName != 'Other service request') {
      _services = [widget._legacyServiceName!];
    } else if (widget.otherServiceDescription != null &&
        widget.otherServiceDescription!.trim().isNotEmpty) {
      // Others alone was selected
      _services = [];
    } else {
      _services = ['AC Repair'];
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
    if (container == null) return;
    try {
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final details = await discovery.getProviderById(widget.providerId);
      final servicesRows = await discovery.getProviderServices(widget.providerId);
      if (!mounted) return;
      final services = servicesRows
          .map((row) => ProviderServiceItem(
                name: row['name']?.toString().trim() ?? '',
                dotColor: const Color(0xFF0D9488),
              ))
          .where((s) => s.name.isNotEmpty)
          .toList();
      setState(() {
        _provider = NearFixProvider(
          id: widget.providerId,
          name: details['displayName']?.toString() ??
              details['name']?.toString() ??
              _provider.name,
          category: details['primaryCategory']?.toString() ?? _provider.category,
          avatarAsset: 'assets/images/nearfix/provider_avatar.png',
          rating: _provider.rating,
          reviewCount: _provider.reviewCount,
          distanceKm: _provider.distanceKm,
          isAvailable: details['isAvailable'] == true,
          isVerified: details['verificationStatus']?.toString() == 'Verified' ||
              details['isVerified'] == true,
          completedJobs: '${details['completedJobsCount'] ?? 0}',
          experienceYears: _provider.experienceYears,
          positiveReviewsPercent: _provider.positiveReviewsPercent,
          about: details['professionalDescription']?.toString() ?? _provider.about,
          services: services.isNotEmpty ? services : _provider.services,
          serviceArea: details['serviceArea']?.toString() ?? _provider.serviceArea,
          serviceAreas: _provider.serviceAreas,
          phone: _provider.phone,
          sampleReviews: _provider.sampleReviews,
        );
      });
    } catch (_) {
      // Keep UI stable if live lookup fails.
    }
  }

  String _formatCurrency(num amount) {
    final whole = amount.toInt();
    final s = whole.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return s.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  bool _isAcService(String serviceName, String category) {
    final cat = category.toLowerCase();
    if (cat.contains('electr') ||
        cat.contains('plumb') ||
        cat.contains('appliance') ||
        cat.contains('paint') ||
        cat.contains('clean') ||
        cat.contains('lock') ||
        cat.contains('vehicle') ||
        cat.contains('pest')) {
      return false;
    }
    final s = serviceName.toLowerCase();
    if (cat.contains('ac') || cat.contains('air cond')) {
      return true;
    }
    final acRegex = RegExp(
      r'\b(ac|aircon|air conditioner|air conditioning|cooling)\b',
    );
    return acRegex.hasMatch(s);
  }

  IconData _getCategoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('electr') ||
        c.contains('wire') ||
        c.contains('power') ||
        c.contains('circuit') ||
        c.contains('light')) {
      return Icons.bolt_rounded;
    } else if (c.contains('plumb') ||
        c.contains('pipe') ||
        c.contains('drain') ||
        c.contains('leak') ||
        c.contains('tap')) {
      return Icons.water_drop_rounded;
    } else if (c.contains('ac') || c.contains('air')) {
      return Icons.ac_unit_rounded;
    } else if (c.contains('clean')) {
      return Icons.cleaning_services_rounded;
    } else if (c.contains('paint')) {
      return Icons.format_paint_rounded;
    } else if (c.contains('appliance')) {
      return Icons.microwave_rounded;
    } else if (c.contains('vehicle') ||
        c.contains('car') ||
        c.contains('bike')) {
      return Icons.directions_car_rounded;
    } else if (c.contains('lock')) {
      return Icons.lock_rounded;
    } else if (c.contains('pest')) {
      return Icons.pest_control_rounded;
    }
    return Icons.handyman_rounded;
  }

  void _onBookThisServiceTapped() {
    double totalLabour = 0;
    double transportFee = 0;
    for (final s in _services) {
      final est = ProviderRepository.getEstimate(widget.providerId, s);
      totalLabour += est.labourCharge;
      if (est.transportFee > transportFee) {
        transportFee = est.transportFee;
      }
    }
    final grandTotal = _services.isNotEmpty ? (totalLabour + transportFee) : 0;

    if (GoRouter.maybeOf(context) != null) {
      final queryParams = <String, String>{
        'providerId': widget.providerId,
        'location': widget.location,
      };
      if (_services.isNotEmpty) {
        queryParams['services'] = _services.join(',');
        queryParams['estimatedTotal'] = grandTotal.toString();
      }
      if (widget.otherServiceDescription != null &&
          widget.otherServiceDescription!.trim().isNotEmpty) {
        queryParams['other'] = widget.otherServiceDescription!;
      }

      final uri = Uri(
        path: '/nearfix/bookings/confirmation',
        queryParameters: queryParams,
      );

      context.push(
        uri.toString(),
        extra: {
          'providerId': widget.providerId,
          'services': List<String>.from(_services),
          'location': widget.location,
          'otherServiceDescription': widget.otherServiceDescription,
          'estimatedTotal': grandTotal,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingConfirmationScreen(
            initialProviderId: widget.providerId,
            initialServices: List<String>.from(_services),
            initialLocation: widget.location,
            initialOtherServiceDescription: widget.otherServiceDescription,
            initialEstimatedTotal: grandTotal,
            initialLatitude: widget.latitude,
            initialLongitude: widget.longitude,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMulti = _services.length > 1;

    // Calculate total summary figures across all selected services
    double totalLabour = 0;
    double transportFee = 0;
    for (final s in _services) {
      final est = ProviderRepository.getEstimate(widget.providerId, s);
      totalLabour += est.labourCharge;
      if (est.transportFee > transportFee) {
        transportFee = est.transportFee;
      }
    }
    final grandTotal = totalLabour + transportFee;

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
                  // Scrollable Content
                  Positioned.fill(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),

                          // Top Navigation Bar
                          _buildTopBar(isMulti),

                          const SizedBox(height: 18),

                          // Render a detailed block for each selected service
                          for (int i = 0; i < _services.length; i++) ...[
                            _buildServiceBlock(_services[i]),
                            if (i < _services.length - 1)
                              const SizedBox(height: 22),
                          ],

                          // Other Service Request Card (if customer entered custom request)
                          if (widget.otherServiceDescription != null &&
                              widget.otherServiceDescription!
                                  .trim()
                                  .isNotEmpty) ...[
                            if (_services.isNotEmpty)
                              const SizedBox(height: 20),
                            _buildOtherServiceRequestCard(),
                          ],

                          // Grand Total Booking Summary when multiple services or listed + custom chosen
                          if (isMulti ||
                              (_services.isNotEmpty &&
                                  widget.otherServiceDescription != null &&
                                  widget.otherServiceDescription!
                                      .trim()
                                      .isNotEmpty)) ...[
                            const SizedBox(height: 20),
                            _buildGrandTotalSummaryCard(
                              totalLabour: totalLabour,
                              transportFee: transportFee,
                              grandTotal: grandTotal,
                            ),
                          ],

                          // Bottom clearance for floating action button if not read-only
                          SizedBox(height: widget.isReadOnly ? 32 : 100),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Pinned Booking Button (only if not read-only)
                  if (!widget.isReadOnly)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildBottomBookingBar(isMulti),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isMulti) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Left-aligned circular white back button
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            key: const ValueKey('service_details_back_button'),
            onTap: () {
              if (widget.openedFromBookingSummary) {
                if (context.canPop()) {
                  context.pop();
                } else {
                  final booking = widget.bookingId != null
                      ? BookingRepository.getBookingById(widget.bookingId!)
                      : null;
                  context.go('/nearfix/bookings/summary', extra: booking);
                }
                return;
              }

              if (context.canPop()) {
                context.pop();
              } else {
                context.go(
                  '/nearfix/providers/${widget.providerId}?location=${Uri.encodeComponent(widget.location)}',
                  extra: {
                    'providerId': widget.providerId,
                    'location': widget.location,
                    'selectedServices': _services,
                    'otherServiceDescription': widget.otherServiceDescription,
                  },
                );
              }
            },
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

        // Centred Title and Subtitle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 46),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NearFixCustomerText(
                'Service Details',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.openedFromBookingSummary && widget.bookingId != null
                    ? 'Booking #${widget.bookingId!.replaceAll('#', '').replaceAll('REQ-', '')} • Details'
                    : (widget.isReadOnly
                          ? 'Viewing service details (Read-only)'
                          : (_services.isEmpty
                                ? 'Custom service request • Review request'
                                : (widget.otherServiceDescription != null &&
                                          widget.otherServiceDescription!
                                              .trim()
                                              .isNotEmpty
                                      ? '${_services.length} services + 1 custom request • Review estimates'
                                      : (isMulti
                                            ? '${_services.length} services selected • Review estimates'
                                            : 'Review the service and estimated cost.')))),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12.5,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServiceBlock(String serviceName) {
    final estimate = ProviderRepository.getEstimate(
      widget.providerId,
      serviceName,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Service Hero Card with dedicated relevant visual
        _buildServiceCard(serviceName),

        const SizedBox(height: 14),

        // 2. Sample Estimate Card (Heading INSIDE card, line items, cream total strip)
        _buildEstimateCard(estimate),

        const SizedBox(height: 12),

        // 3. Separate Blue Strip BELOW Estimate Card: Approval notice
        _buildApprovalStrip(),
      ],
    );
  }

  Widget _buildServiceCard(String serviceName) {
    final categoryIcon = _getCategoryIcon(_provider.category);

    return Container(
      padding: const EdgeInsets.all(14),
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Large Rounded Service Photo on Left (~110w x ~95h, 14px radius)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 110,
              height: 95,
              child: _buildServiceArtwork(serviceName, _provider.category),
            ),
          ),
          const SizedBox(width: 14),

          // Service Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Service Name
                Text(
                  serviceName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),

                // Rating & Review Count
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFF59E0B),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _provider.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '(${_provider.reviewCount} reviews)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // Provider Name
                Text(
                  _provider.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),

                // Cream Category Badge with Category Icon + Name
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        categoryIcon,
                        size: 13,
                        color: const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _provider.category,
                        style: const TextStyle(
                          color: Color(0xFFB45309),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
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

  /// Builds a dedicated, job-related, realistic action image for every service.
  /// Shows actual work being done (not portrait photos of smiling people).
  /// Never reuses AC imagery for electrical or plumbing services.
  Widget _buildServiceArtwork(String serviceName, String category) {
    final s = serviceName.toLowerCase();
    final cat = category.toLowerCase();

    // 1. AC Repair & Servicing -> Technician actively repairing indoor AC unit with tools
    if (_isAcService(serviceName, category)) {
      return Image.asset(
        'assets/images/nearfix/action_ac_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'assets/images/nearfix/technician_banner_fallback.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: const Color(0xFFEFF6FF),
            child: const Center(
              child: Icon(
                Icons.ac_unit_rounded,
                color: AppTheme.primaryOrange,
                size: 38,
              ),
            ),
          ),
        ),
      );
    }

    // 2. Wiring Repair -> Electrician actively repairing electrical wiring with tools
    if (s.contains('wiring') ||
        s.contains('rewiring') ||
        s.contains('short circuit')) {
      return Image.asset(
        'assets/images/nearfix/action_wiring_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF3C7),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/electrical.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.bolt_rounded,
                color: Color(0xFFD97706),
                size: 32,
              ),
            ),
          ),
        ),
      );
    }

    // 3. Lighting Setup -> Technician on stepladder actively installing ceiling recessed light
    if (s.contains('light') ||
        s.contains('lamp') ||
        s.contains('chandelier') ||
        s.contains('fixture')) {
      return Image.asset(
        'assets/images/nearfix/action_lighting_setup.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF9C3),
          child: const Center(
            child: Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFFD97706),
              size: 36,
            ),
          ),
        ),
      );
    }

    // 4. Circuit Breaker -> Technician working on electrical panel / Breaker box
    if (s.contains('breaker') ||
        s.contains('switchboard') ||
        s.contains('mcb') ||
        s.contains('panel')) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Container(
            width: 86,
            height: 74,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF475569), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x30000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Text(
                      'BREAKER PANEL',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFE5800),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Center(
                        child: Text(
                          '|',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Center(
                        child: Text(
                          'o',
                          style: TextStyle(color: Colors.white70, fontSize: 8),
                        ),
                      ),
                    ),
                    Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFE5800),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Center(
                        child: Text(
                          '|',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 5. Appliance Setup & Appliance Repair -> Technician servicing home appliance / washing machine with tools
    if (s.contains('appliance') ||
        s.contains('washing') ||
        s.contains('fridge') ||
        cat.contains('appliance')) {
      return Image.asset(
        'assets/images/nearfix/action_appliance.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFEFF6FF),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/appliance_repair.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.kitchen_rounded,
                color: Color(0xFF2563EB),
                size: 32,
              ),
            ),
          ),
        ),
      );
    }

    // 6. Plumbing / Tap Repair / Pipe Repair / Leak Detection / Drain Cleaning
    if (s.contains('plumb') ||
        s.contains('pipe') ||
        s.contains('tap') ||
        s.contains('leak') ||
        s.contains('drain') ||
        cat.contains('plumb')) {
      return Image.asset(
        'assets/images/nearfix/action_plumbing.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFE0F2FE),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/plumbing.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.water_drop_rounded,
                color: Color(0xFF0284C7),
                size: 32,
              ),
            ),
          ),
        ),
      );
    }

    // 7. Painting -> Painter applying paint to interior wall with roller
    if (s.contains('paint') || cat.contains('paint')) {
      return Image.asset(
        'assets/images/nearfix/action_painting.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFFF7ED),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/painting.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    // 8. Cleaning Service -> Cleaner actively deep cleaning countertop with equipment
    if (s.contains('clean') || cat.contains('clean')) {
      return Image.asset(
        'assets/images/nearfix/action_cleaning.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF0FDF4),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/cleaning_service.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    // 9. Locksmith -> Locksmith actively repairing and assembling deadbolt lock
    if (s.contains('lock') || cat.contains('lock')) {
      return Image.asset(
        'assets/images/nearfix/action_locksmith.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFF8FAFC),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/locksmith.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    // 10. Vehicle Service / Mechanic
    if (s.contains('vehicle') ||
        s.contains('car') ||
        s.contains('mechanic') ||
        cat.contains('vehicle')) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Image.asset(
            'assets/icons/nearfix/vehicle_service.png',
            width: 52,
            height: 52,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.directions_car_rounded,
              color: Color(0xFFD97706),
              size: 34,
            ),
          ),
        ),
      );
    }

    // 11. Pest Control
    if (s.contains('pest') || cat.contains('pest')) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Image.asset(
            'assets/icons/nearfix/pest_control.png',
            width: 52,
            height: 52,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.bug_report_rounded,
              color: Color(0xFF16A34A),
              size: 34,
            ),
          ),
        ),
      );
    }

    // 12. General Electrical fallback
    if (cat.contains('electr')) {
      return Image.asset(
        'assets/images/nearfix/action_wiring_repair.jpg',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFEF3C7),
          child: Center(
            child: Image.asset(
              'assets/icons/nearfix/electrical.png',
              width: 44,
              height: 44,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    // Default category visual fallback
    return Container(
      decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
      child: Center(
        child: Icon(
          _getCategoryIcon(category),
          color: AppTheme.primaryOrange,
          size: 38,
        ),
      ),
    );
  }

  Widget _buildEstimateCard(ServiceEstimate estimate) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sample Estimate Heading INSIDE the card (Image A)
          const NearFixCustomerText(
            'Sample Estimate',
            style: TextStyle(
              color: AppTheme.darkNavy,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),

          // Row 1: Service charge (labour)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.handyman_outlined,
                color: AppTheme.primaryOrange,
                size: 18,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: NearFixCustomerText(
                  'Service charge (labour)',
                  style: TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LKR ${_formatCurrency(estimate.labourCharge)}',
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Transport fee
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.directions_car_outlined,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Transport fee',
                      style: TextStyle(
                        color: Color(0xFF334155),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (estimate.distanceKm != null &&
                        estimate.ratePerKm != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${estimate.distanceKm!.toStringAsFixed(1)} km (one way) × LKR ${estimate.ratePerKm!.toInt()}/km',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LKR ${_formatCurrency(estimate.transportFee)}',
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Blue Info Strip 1: Parts notice (INSIDE white card)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: const [
                Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF2563EB),
                  size: 16,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: NearFixCustomerText(
                    'Parts, if needed, are listed separately in the final quote.',
                    style: TextStyle(
                      color: Color(0xFF1E40AF),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Cream Estimated Total Strip (INSIDE white card at bottom)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: NearFixCustomerText(
                    'Estimated total',
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'LKR ${_formatCurrency(estimate.total)}',
                  key: ValueKey('estimated_total_${estimate.serviceName}'),
                  style: const TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalStrip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: const [
          Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB), size: 18),
          SizedBox(width: 10),
          Expanded(
            child: NearFixCustomerText(
              'Review and approve the final quote before work starts.',
              style: TextStyle(
                color: Color(0xFF1E40AF),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherServiceRequestCard() {
    return Container(
      key: const ValueKey('other_service_request_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: Color(0xFF2563EB),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NearFixCustomerText(
                      'Other service request',
                      key: ValueKey('other_service_request_title'),
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const NearFixCustomerText(
                        'Subject to provider review and quote.',
                        key: ValueKey('other_service_request_badge'),
                        style: TextStyle(
                          color: Color(0xFFB45309),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),
          const NearFixCustomerText(
            'Requested Work Description',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              widget.otherServiceDescription ?? '',
              key: const ValueKey('other_service_description_display'),
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: Color(0xFF16A34A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No price invented — ${_provider.name} will inspect and provide an itemized quote before work starts.',
                    style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Summary card displayed when multiple services are selected
  Widget _buildGrandTotalSummaryCard({
    required double totalLabour,
    required double transportFee,
    required double grandTotal,
  }) {
    final hasOther =
        widget.otherServiceDescription != null &&
        widget.otherServiceDescription!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 12,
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
              const Expanded(
                child: NearFixCustomerText(
                  'Booking Summary',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Text(
                  hasOther
                      ? '${_services.length} + 1 Custom'
                      : '${_services.length} Services',
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Itemized labour charges for each selected service
          for (final s in _services) ...[
            Builder(
              builder: (context) {
                final est = ProviderRepository.getEstimate(
                  widget.providerId,
                  s,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$s labour',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'LKR ${_formatCurrency(est.labourCharge)}',
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          // Other custom request item (quote pending)
          if (hasOther) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF64748B),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: NearFixCustomerText(
                      'Other service request',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF334155),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const NearFixCustomerText(
                      'Quote pending',
                      style: TextStyle(
                        color: Color(0xFFB45309),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Shared Transport Fee row
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF64748B),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: NearFixCustomerText(
                    'Transport fee (shared visit)',
                    style: TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'LKR ${_formatCurrency(transportFee)}',
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0xFFE2E8F0)),
          const SizedBox(height: 12),

          // Grand Total Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFED7AA)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: NearFixCustomerText(
                    'Grand Total',
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'LKR ${_formatCurrency(grandTotal)}',
                  key: const ValueKey('grand_total_text'),
                  style: const TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBookingBar(bool isMulti) {
    final label = isMulti
        ? 'Book ${_services.length} Services'
        : 'Book this Service';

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
      child: InkWell(
        key: const ValueKey('book_this_service_button'),
        onTap: _onBookThisServiceTapped,
        borderRadius: BorderRadius.circular(25),
        child: Container(
          height: 50,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(25),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35FE5800),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
