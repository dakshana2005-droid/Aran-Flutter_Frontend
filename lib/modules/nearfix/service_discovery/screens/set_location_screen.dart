import 'package:aran/l10n/nearfix_localizations.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';

/// Screen 3: NearFix Your Location (Set Location)
///
/// Visual source of truth: Screen 3 of NearFix Customer Workflow.
/// Allows customer to:
/// - View demo map card with Galle Road, Flower Rd, Beira Lake Park,
///   red crossed-tools pin, blue current location dot, and location controls.
/// - Tap "Use Current Location" or bottom-right location arrow.
/// - Enter location manually in the search field (default "Colombo 03").
/// - View CURRENT LOCATION card with sample address and orange "Edit" action.
/// - Navigate forward via the pinned "Next" gradient button.
class SetLocationScreen extends StatefulWidget {
  const SetLocationScreen({
    super.key,
    required this.selectedCategory,
    this.initialLocation,
    this.isPicker = false,
  });

  final String selectedCategory;
  final String? initialLocation;
  final bool isPicker;

  @override
  State<SetLocationScreen> createState() => _SetLocationScreenState();
}

class _SetLocationScreenState extends State<SetLocationScreen> {
  late final TextEditingController _locationController;
  late final FocusNode _locationFocusNode;
  late String _currentAddress;
  double? _currentLatitude;
  double? _currentLongitude;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initialLocation?.trim();
    if (init != null && init.isNotEmpty) {
      _currentAddress = init;
      _locationController = TextEditingController(
        text: init.split(',').first.trim(),
      );
    } else {
      _currentAddress = 'Colombo 03, Colombo';
      _locationController = TextEditingController(text: 'Colombo 03');
    }
    _locationFocusNode = FocusNode()..addListener(_onLocationFocusChanged);
  }

  void _onLocationFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _locationController.dispose();
    _locationFocusNode
      ..removeListener(_onLocationFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _onManualLocationChanged(String value) {
    setState(() {
      final trimmed = value.trim();
      _currentAddress = trimmed.isEmpty
          ? 'Colombo 03, Colombo'
          : '$trimmed, Colombo';
    });
  }

  void _onManualLocationSubmitted(String value) {
    final trimmed = value.trim();
    setState(() {
      _currentAddress = trimmed.isEmpty
          ? 'Colombo 03, Colombo'
          : '$trimmed, Colombo';
    });
    FocusScope.of(context).unfocus();
  }

  void _onEditTapped() {
    _locationFocusNode.requestFocus();
    _locationController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _locationController.text.length,
    );
  }

  Future<void> _handleUseCurrentLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(milliseconds: 400), onTimeout: () => false);
      if (!serviceEnabled) {
        if (kReleaseMode) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are unavailable.')),
          );
          return;
        }
        _applyDemoLocation(
          'Location service unavailable. Demo mode active: Colombo 03.',
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(
            const Duration(milliseconds: 400),
            onTimeout: () => LocationPermission.denied,
          );
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission().timeout(
          const Duration(milliseconds: 400),
          onTimeout: () => LocationPermission.denied,
        );
        if (permission == LocationPermission.denied) {
          if (kReleaseMode) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permission is required.')),
            );
            return;
          }
          _applyDemoLocation(
            'Location permission denied. Demo mode active: Colombo 03.',
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (kReleaseMode) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission was permanently denied.'),
            ),
          );
          return;
        }
        _applyDemoLocation(
          'Location permission permanently denied. Demo mode active: Colombo 03.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _currentLatitude = position.latitude;
        _currentLongitude = position.longitude;
        _currentAddress = 'Current GPS location';
        _locationController.text = 'Current GPS location';
      });
    } catch (_) {
      if (kReleaseMode) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not obtain an authorized location.'),
          ),
        );
        return;
      }
      _applyDemoLocation(
        'Demo location active: Colombo 03, Colombo (GPS simulation).',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  void _applyDemoLocation(String message) {
    if (!mounted) return;
    setState(() {
      _isLocating = false;
      _locationController.text = 'Colombo 03';
      _currentAddress = 'Colombo 03, Colombo';
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onNextTapped() {
    if (widget.isPicker) {
      context.pop(_currentAddress);
    } else {
      context.push(
        '/nearfix/providers/top?category=${Uri.encodeComponent(widget.selectedCategory)}',
        extra: {
          'category': widget.selectedCategory,
          'location': _currentAddress,
          'latitude': _currentLatitude,
          'longitude': _currentLongitude,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Slate background for web frame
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
              child: Column(
                children: [
                  // Scrollable Main Content
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 6),

                          // Top Navigation Header with small white back button
                          _buildTopHeader(),

                          const SizedBox(height: 20),

                          // Map Card with Galle Road, Flower Rd, Beira Lake Park, pins & controls
                          _buildMapCard(),

                          const SizedBox(height: 18),

                          // OR Divider
                          _buildOrDivider(),

                          const SizedBox(height: 16),

                          // Enter Location Manually Title
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: NearFixCustomerText(
                              'Enter Location Manually',
                              style: TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Manual Location Search Field
                          _buildManualInputField(),

                          const SizedBox(height: 14),

                          // CURRENT LOCATION Card with Orange Pin, Sample Address & Edit Action
                          _buildCurrentLocationCard(),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom "Next" Button
                  _buildBottomNextButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Left-aligned circular white back button
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            key: const ValueKey('location_back_button'),
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/nearfix/home');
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
            children: const [
              NearFixCustomerText(
                'Your Location',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 6),
              NearFixCustomerText(
                'Find nearby professionals in your area. Use your current location or set a different one.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13,
                  height: 1.35,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapCard() {
    return Container(
      height: 230,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            // Custom Painter drawing roads, parks, and water
            Positioned.fill(child: CustomPaint(painter: _DemoMapPainter())),

            // Top Floating Pill: "Use Current Location"
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: InkWell(
                  onTap: _handleUseCurrentLocation,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _isLocating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF2563EB),
                                ),
                              )
                            : const Icon(
                                Icons.my_location_rounded,
                                size: 16,
                                color: Color(0xFF2563EB),
                              ),
                        const SizedBox(width: 8),
                        const NearFixCustomerText(
                          'Use Current Location',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Red Crossed-Tools Map Pin
            const Positioned(top: 70, right: 125, child: _RedToolsPinMarker()),

            // Blue Current Location Dot
            const Positioned(bottom: 82, left: 110, child: _BlueLocationDot()),

            // Bottom-Right Floating Blue Location Arrow Button
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: _handleUseCurrentLocation,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2563EB),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x352563EB),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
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

  Widget _buildOrDivider() {
    return Row(
      children: const [
        Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: NearFixCustomerText(
            'OR',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
      ],
    );
  }

  Widget _buildManualInputField() {
    final isFocused = _locationFocusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused
              ? AppTheme.primaryOrange.withValues(alpha: 0.65)
              : const Color(0xFFE2E8F0),
          width: isFocused ? 1.4 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        key: const ValueKey('set_location_search_field'),
        controller: _locationController,
        focusNode: _locationFocusNode,
        style: const TextStyle(
          color: AppTheme.darkNavy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        onChanged: _onManualLocationChanged,
        onSubmitted: _onManualLocationSubmitted,
        decoration: const InputDecoration(
          isDense: true,
          filled: false,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
          prefixIconConstraints: BoxConstraints(minWidth: 48, minHeight: 48),
          suffixIconConstraints: BoxConstraints(minWidth: 48, minHeight: 48),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Color(0xFF94A3B8),
            size: 20,
          ),
          suffixIcon: Icon(
            Icons.tune_rounded,
            color: Color(0xFF64748B),
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentLocationCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Orange circular pin container
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF7ED),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.location_on_rounded,
                color: AppTheme.primaryOrange,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Current Location label and Address
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NearFixCustomerText(
                  'CURRENT LOCATION',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _currentAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
          // Orange Edit Text Button
          TextButton(
            onPressed: _onEditTapped,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const NearFixCustomerText(
              'Edit',
              style: TextStyle(
                color: AppTheme.primaryOrange,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNextButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFE5800), Color(0xFFFF9500)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35FE5800),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('set_location_next_button'),
              onTap: _onNextTapped,
              borderRadius: BorderRadius.circular(28),
              child: const Center(
                child: NearFixCustomerText(
                  'Next',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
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

/// CustomPainter rendering a crisp demo map illustration with
/// pale grey roads, soft green park zones, and street labels
/// (Galle Road, Flower Rd, Beira Lake Park).
class _DemoMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Map Canvas Background
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Park Areas (Soft greens matching screenshot)
    final parkPaint = Paint()..color = const Color(0xFFDCFCE7);

    // Top-right Park (Viharamahadevi Park / Beira Lake Park)
    final parkPath1 = Path()
      ..moveTo(size.width * 0.58, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.38,
        size.width * 0.58,
        size.height * 0.22,
      )
      ..close();
    canvas.drawPath(parkPath1, parkPaint);

    // Bottom-left Park
    final parkPath2 = Path()
      ..moveTo(0, size.height * 0.65)
      ..lineTo(size.width * 0.38, size.height * 0.70)
      ..lineTo(size.width * 0.42, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(parkPath2, parkPaint);

    // Subtle water lake patch (Beira Lake)
    final lakePaint = Paint()..color = const Color(0xFFE0F2FE);
    final lakePath = Path()
      ..moveTo(size.width * 0.85, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.25)
      ..close();
    canvas.drawPath(lakePath, lakePaint);

    // 3. Road Network: Pale grey roads with crisp white borders
    final roadBorderPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;

    final roadSurfacePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    // Road 1: Diagonal Main Road (Galle Road)
    final mainRoad = Path()
      ..moveTo(-20, size.height * 0.30)
      ..lineTo(size.width * 0.45, size.height * 0.48)
      ..lineTo(size.width + 20, size.height * 0.78);

    canvas.drawPath(mainRoad, roadBorderPaint);
    canvas.drawPath(mainRoad, roadSurfacePaint);

    // Road 2: Cross Road (Flower Rd)
    final crossRoad = Path()
      ..moveTo(size.width * 0.36, -20)
      ..lineTo(size.width * 0.48, size.height * 0.50)
      ..lineTo(size.width * 0.54, size.height + 20);

    canvas.drawPath(crossRoad, roadBorderPaint);
    canvas.drawPath(crossRoad, roadSurfacePaint);

    // Secondary Cross Roads
    final secondaryRoad1 = Path()
      ..moveTo(-10, size.height * 0.60)
      ..lineTo(size.width + 20, size.height * 0.35);

    canvas.drawPath(secondaryRoad1, roadBorderPaint);
    canvas.drawPath(secondaryRoad1, roadSurfacePaint);

    final secondaryRoad2 = Path()
      ..moveTo(size.width * 0.70, -10)
      ..lineTo(size.width * 0.82, size.height + 20);

    canvas.drawPath(secondaryRoad2, roadBorderPaint);
    canvas.drawPath(secondaryRoad2, roadSurfacePaint);

    // 4. Street Labels
    _drawText(
      canvas,
      text: 'Galle Road',
      offset: Offset(size.width * 0.16, size.height * 0.38),
      fontSize: 10.5,
      color: const Color(0xFF1E293B),
      rotation: 0.35,
    );

    _drawText(
      canvas,
      text: 'Flower Rd',
      offset: Offset(size.width * 0.53, size.height * 0.55),
      fontSize: 10,
      color: const Color(0xFF64748B),
      rotation: -0.15,
    );

    _drawText(
      canvas,
      text: 'Beira Lake Park',
      offset: Offset(size.width * 0.66, size.height * 0.15),
      fontSize: 10,
      color: const Color(0xFF166534),
      fontWeight: FontWeight.w700,
    );
  }

  void _drawText(
    Canvas canvas, {
    required String text,
    required Offset offset,
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w600,
    double rotation = 0.0,
  }) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    if (rotation != 0.0) {
      canvas.rotate(rotation);
    }

    final textSpan = TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: -0.2,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Red circular map pin with white crossed tools icon
class _RedToolsPinMarker extends StatelessWidget {
  const _RedToolsPinMarker();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFEF4444),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x40EF4444),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.handyman_rounded, color: Colors.white, size: 16),
          ),
        ),
        CustomPaint(
          size: const Size(8, 5),
          painter: _TrianglePointerPainter(color: const Color(0xFFEF4444)),
        ),
      ],
    );
  }
}

/// Downward triangle pointer for map pin
class _TrianglePointerPainter extends CustomPainter {
  const _TrianglePointerPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pulsing blue current location dot
class _BlueLocationDot extends StatelessWidget {
  const _BlueLocationDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        color: Color(0x352563EB),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x302563EB),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
