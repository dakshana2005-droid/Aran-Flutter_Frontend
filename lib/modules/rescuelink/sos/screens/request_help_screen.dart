
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../widgets/voice_record_card.dart';
import 'rescue_camera_screen.dart';

// =====================================
// RESCUELINK LK COLORS
// =====================================

class RescueColors {
  static const navy = Color(0xFF002A50);
  static const teal = Color(0xFF00A0A0);
  static const brightTeal = Color(0xFF00C0B0);
  static const mint = Color(0xFFD0F0F0);
  static const background = Color(0xFFF8FCFD);
  static const border = Color(0xFFD4E5E9);
}

// =====================================
// REQUEST HELP SCREEN
// =====================================

class RequestHelpScreen extends StatefulWidget {
  const RequestHelpScreen({super.key});

  @override
  State<RequestHelpScreen> createState() =>
      _RequestHelpScreenState();
}

class _RequestHelpScreenState extends State<RequestHelpScreen> {
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedEmergency = 'Flood';

  // NEW: Store the captured photo
  Uint8List? _photoBytes;

  // NEW: Prevent multiple camera openings
  bool _cameraOpening = false;

  static const String _logo =
      'assets/images/rescuelink/rescuelink_logo.png';

  static const String _banner =
      'assets/images/rescuelink/rescuelink_relief_banner.png';

  // =====================================
  // NEW: OPEN CAMERA DIRECTLY
  // =====================================

  Future<void> _takePhoto() async {
    if (_cameraOpening) return;

    setState(() {
      _cameraOpening = true;
    });

    try {
      final photo = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (context) => const RescueCameraScreen(),
        ),
      );

      if (!mounted || photo == null) return;

      setState(() {
        _photoBytes = photo;
      });
    } catch (error) {
      _message('Unable to open camera: $error');
    } finally {
      if (mounted) {
        setState(() {
          _cameraOpening = false;
        });
      }
    }
  }

  // =====================================
  // DISPOSE
  // =====================================

  @override
  void dispose() {
    _locationController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // =====================================
  // SHOW MESSAGE
  // =====================================

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: RescueColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // =====================================
  // BACK TO HOME
  // =====================================

  void _goHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _message(
        'Open this page from RescueLink LK Home.',
      );
    }
  }

  // =====================================
  // SUBMIT REQUEST - PROTOTYPE ONLY
  // =====================================

  
void _submitRequest() {
  FocusScope.of(context).unfocus();

  ScaffoldMessenger.of(context).hideCurrentSnackBar();

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Not sent — SOS server connection is not available.',
        textAlign: TextAlign.center,
      ),
      backgroundColor: Color(0xFF002A50),
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: 4),
      margin: EdgeInsets.all(16),
    ),
  );
}


  // =====================================
  // MAIN SCREEN
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RescueColors.background,
      resizeToAvoidBottomInset: true,
      bottomNavigationBar: _bottomNavigation(),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 480,
            ),
            child: Column(
              children: [
                _header(),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      12, 0, 12, 20,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                      children: [
                        _heroBanner(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Emergency Type',
                          Icons.emergency_rounded,
                          subtitle:
                              'Select the type of assistance you need.',
                        ),

                        const SizedBox(height: 8),
                        _emergencyGrid(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Your Location',
                          Icons.location_on_rounded,
                        ),

                        const SizedBox(height: 8),
                        _locationField(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Describe Your Need',
                          Icons.description_outlined,
                        ),

                        const SizedBox(height: 8),
                        _descriptionWithVoice(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Contact Number',
                          Icons.call_rounded,
                        ),

                        const SizedBox(height: 8),
                        _contactField(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Add Photo (Optional)',
                          Icons.image_outlined,
                        ),

                        const SizedBox(height: 8),

                        // NEW: Camera button + photo preview
                        _photoButton(),

                        const SizedBox(height: 18),
                        _submitButton(),
                        const SizedBox(height: 8),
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

  // =====================================
  // HEADER
  // =====================================

  Widget _header() {
    return SizedBox(
      width: double.infinity,
      height: 65,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Back',
              onPressed: _goHome,
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 26,
                color: RescueColors.teal,
              ),
            ),
          ),

          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  _logo,
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      size: 36,
                      color: RescueColors.teal,
                    );
                  },
                ),

                const SizedBox(width: 8),

                const Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'RescueLink '),
                        TextSpan(
                          text: 'LK',
                          style: TextStyle(
                            color: RescueColors.brightTeal,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: RescueColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 48),
        ],
      ),
    );
  }

  // =====================================
  // REQUEST HELP BANNER
  // =====================================

  Widget _heroBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            'Request Help',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              height: 1.15,
              color: RescueColors.navy,
            ),
          ),
        ),

        const SizedBox(height: 5),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            'Provide the details of your\n'
            'emergency request.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: RescueColors.navy,
            ),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 130,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset(
              _banner,
              width: double.infinity,
              height: 130,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stackTrace) {
                return const ColoredBox(
                  color: RescueColors.mint,
                  child: Center(
                    child: Icon(
                      Icons.volunteer_activism_rounded,
                      color: RescueColors.teal,
                      size: 45,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // =====================================
  // SECTION TITLE
  // =====================================

  Widget _sectionTitle(
    String title,
    IconData icon, {
    String? subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 22,
          color: RescueColors.teal,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: RescueColors.navy,
                ),
              ),

              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: RescueColors.navy,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // =====================================
  // EMERGENCY TYPE CARD
  // =====================================

  Widget _emergencyCard(
    String title,
    IconData icon, {
    required double height,
  }) {
    final selected = _selectedEmergency == title;

    return Material(
      color: selected
          ? const Color(0xFFE2F9F8)
          : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _selectedEmergency = title;
          });
        },
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? RescueColors.teal
                  : RescueColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 26,
                      color: RescueColors.teal,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: RescueColors.navy,
                      ),
                    ),
                  ],
                ),
              ),

              if (selected)
                const Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.check_circle,
                    size: 18,
                    color: RescueColors.teal,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // EMERGENCY TYPE GRID
  // =====================================

  Widget _emergencyGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _emergencyCard(
                'Flood',
                Icons.waves_rounded,
                height: 82,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _emergencyCard(
                'Landslide',
                Icons.terrain_rounded,
                height: 82,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _emergencyCard(
                'Fire',
                Icons.local_fire_department_rounded,
                height: 82,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _emergencyCard(
                'Medical',
                Icons.medical_services_rounded,
                height: 82,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: _emergencyCard(
                'Food & Water',
                Icons.restaurant_rounded,
                height: 64,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _emergencyCard(
                'Other',
                Icons.more_horiz_rounded,
                height: 64,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =====================================
  // INPUT FIELD STYLE
  // =====================================

  InputDecoration _fieldStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF66758D),
        fontSize: 12.5,
      ),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: RescueColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: RescueColors.teal,
          width: 1.5,
        ),
      ),
    );
  }

  // =====================================
  // LOCATION FIELD
  // =====================================

  Widget _locationField() {
    return TextField(
      controller: _locationController,
      textInputAction: TextInputAction.next,
      style: const TextStyle(
        fontSize: 13,
        color: RescueColors.navy,
      ),
      decoration: _fieldStyle(
        'Enter location, village or landmark',
      ).copyWith(
        prefixIcon: const Icon(
          Icons.my_location_outlined,
          size: 21,
          color: Color(0xFF66758D),
        ),
        suffixIcon: IconButton(
          tooltip: 'GPS location',
          onPressed: () {
            _message(
              'GPS is not connected yet. '
              'Please enter your location manually.',
            );
          },
          icon: const Icon(
            Icons.gps_fixed_rounded,
            size: 22,
            color: RescueColors.teal,
          ),
        ),
      ),
    );
  }

  // =====================================
  // DESCRIPTION + VOICE RECORDING
  // =====================================

  Widget _descriptionWithVoice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        12, 12, 12, 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: RescueColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 5,
            maxLength: 300,
            textCapitalization:
                TextCapitalization.sentences,
            onChanged: (_) {
              setState(() {});
            },
            style: const TextStyle(
              fontSize: 13,
              color: RescueColors.navy,
            ),
            decoration: const InputDecoration(
              hintText:
                  'Type your situation and the help you need...',
              hintStyle: TextStyle(
                color: Color(0xFF66758D),
                fontSize: 12.5,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
          ),

          const SizedBox(height: 6),

          // Existing microphone and audio player
          VoiceRecordCard(
            characterCount:
                _descriptionController.text.length,
          ),
        ],
      ),
    );
  }

  // =====================================
  // CONTACT NUMBER
  // =====================================

  Widget _contactField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: RescueColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: RescueColors.mint,
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(11),
              ),
            ),
            child: const Text(
              '+94',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: RescueColors.teal,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                fontSize: 13,
                color: RescueColors.navy,
              ),
              decoration: const InputDecoration(
                hintText: 'Enter your mobile number',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF66758D),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // NEW: CAMERA + PHOTO PREVIEW
  // =====================================

  Widget _photoButton() {
    // Display captured photo
    if (_photoBytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.memory(
              _photoBytes!,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              // Retake photo
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cameraOpening ? null : _takePhoto,
                  icon: const Icon(
                    Icons.camera_alt_outlined,
                    color: RescueColors.teal,
                  ),
                  label: const Text(
                    'Retake',
                    style: TextStyle(
                      color: RescueColors.navy,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Remove photo
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cameraOpening
                      ? null
                      : () {
                          setState(() {
                            _photoBytes = null;
                          });
                        },
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Remove',
                    style: TextStyle(
                      color: Colors.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Default Take a Photo button
    return SizedBox(
      width: double.infinity,
      height: 70,
      child: OutlinedButton(
        // Direct camera launch
        onPressed: _cameraOpening ? null : _takePhoto,
        style: OutlinedButton.styleFrom(
          backgroundColor: RescueColors.mint,
          side: const BorderSide(
            color: RescueColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: _cameraOpening
            ? const CircularProgressIndicator(
                color: RescueColors.teal,
              )
            : const Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 29,
                    color: RescueColors.teal,
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Take a Photo',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: RescueColors.navy,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // =====================================
  // SUBMIT BUTTON
  // =====================================

  Widget _submitButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: _submitRequest,
        style: FilledButton.styleFrom(
          backgroundColor: RescueColors.teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(
          Icons.send_rounded,
          size: 24,
        ),
        label: const Text(
          'Submit Request',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  // =====================================
  // BOTTOM NAVIGATION
  // =====================================

  Widget _bottomNavigation() {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 480,
          ),
          child: Container(
            height: 65,
            color: Colors.white,
            child: Row(
              children: [
                _navItem(
                  Icons.home_outlined,
                  'Home',
                  _goHome,
                ),
                _navItem(
                  Icons.article_outlined,
                  'My Requests',
                  () {
                    _message(
                      'My Requests is not connected yet.',
                    );
                  },
                ),
                _navItem(
                  Icons.person_outline_rounded,
                  'Profile',
                  () {
                    _message(
                      'Profile is not connected yet.',
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 26,
              color: RescueColors.navy,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: RescueColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
