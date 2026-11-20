import '../widgets/voice_record_card.dart';
import 'package:flutter/material.dart';

import '../widgets/voice_record_card.dart';

// ========================================
// RESCUELINK LK - COLOURS
// ========================================

class RescueColors {
  static const navy = Color(0xFF002A50);
  static const teal = Color(0xFF00A0A0);
  static const brightTeal = Color(0xFF00C0B0);
  static const mint = Color(0xFFD0F0F0);
  static const paleMint = Color(0xFFE9FAFA);
  static const background = Color(0xFFF8FCFD);
  static const border = Color(0xFFD4E5E9);
}

// ========================================
// REQUEST HELP SCREEN
// ========================================

class RequestHelpScreen extends StatefulWidget {
  const RequestHelpScreen({super.key});

  @override
  State<RequestHelpScreen> createState() =>
      _RequestHelpScreenState();
}

class _RequestHelpScreenState
    extends State<RequestHelpScreen> {
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedEmergency = 'Flood';
  bool _hasVoice = false;

  static const String _logo =
      'assets/images/rescuelink/rescuelink_logo.png';

  static const String _banner =
      'assets/images/rescuelink/rescuelink_relief_banner.png';

  @override
  void dispose() {
    _locationController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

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

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      _message(
        'Open this page from RescueLink LK Home.',
      );
    }
  }

  void _submitRequest() {
    FocusScope.of(context).unfocus();

    // Prototype only.
    // Do not show "Submitted" without server ACK.
    _message(
      'Not sent. This is a UI prototype. '
      'No emergency service has received your request.',
    );
  }

  // ========================================
  // MAIN SCREEN
  // ========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: RescueColors.background,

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
                // Header stays at top.
                _header(),

                // Form scrolls without overflow.
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior
                            .onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      12, 0, 12, 16,
                    ),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                      children: [
                        _heroBanner(),

                        const SizedBox(height: 12),

                        _sectionTitle(
                          'Emergency Type',
                          Icons.emergency_rounded,
                          subtitle:
                              'Select the type of assistance you need.',
                        ),

                        const SizedBox(height: 7),

                        _emergencyGrid(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Your Location',
                          Icons.location_on_rounded,
                        ),

                        const SizedBox(height: 7),

                        _locationField(),

                        const SizedBox(height: 15),

                        _sectionTitle(
                          'Describe Your Need',
                          Icons.description_outlined,
                        ),

                        const SizedBox(height: 7),

                        _descriptionField(),

                        const SizedBox(height: 7),

                        _orDivider(),

                        const SizedBox(height: 7),

                        // Real voice recording widget
                        VoiceRecordCard(
                          onRecordingChanged: (saved) {
                            if (!mounted) return;

                            setState(() {
                              _hasVoice = saved;
                            });
                          },
                        ),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Contact Number',
                          Icons.call_rounded,
                        ),

                        const SizedBox(height: 7),

                        _contactField(),

                        const SizedBox(height: 16),

                        _sectionTitle(
                          'Add Photo (Optional)',
                          Icons.image_outlined,
                        ),

                        const SizedBox(height: 7),

                        _photoButton(),

                        const SizedBox(height: 18),

                        _submitButton(),

                        const SizedBox(height: 9),

                        Text(
                          _hasVoice
                              ? 'Not sent - Voice saved locally. '
                                  'No server acknowledgment.'
                              : 'Not sent - UI prototype. '
                                  'No rescue dispatch.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: RescueColors.navy,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),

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

  // ========================================
  // HEADER
  // ========================================

  Widget _header() {
    return SizedBox(
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                _logo,
                width: 45,
                height: 45,
                fit: BoxFit.contain,
                errorBuilder:
                    (context, error, stackTrace) {
                  return const Icon(
                    Icons.health_and_safety,
                    color: RescueColors.teal,
                    size: 38,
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
                  style: TextStyle(
                    color: RescueColors.navy,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          Positioned(
            left: 5,
            child: IconButton(
              tooltip: 'Back to Home',
              onPressed: _goBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: RescueColors.teal,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // REQUEST HELP TITLE + RESCUE IMAGE
  // ========================================

  Widget _heroBanner() {
    return SizedBox(
      height: 165,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 126,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                _banner,
                width: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                filterQuality: FilterQuality.high,
                errorBuilder:
                    (context, error, stackTrace) {
                  return const ColoredBox(
                    color: RescueColors.mint,
                  );
                },
              ),
            ),
          ),

          Positioned(
            top: 0,
            left: 3,
            right: 95,
            child: Container(
              padding: const EdgeInsets.only(
                bottom: 12,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    RescueColors.background,
                    RescueColors.background
                        .withValues(alpha: 0.95),
                    RescueColors.background
                        .withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: const Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Request Help',
                    style: TextStyle(
                      color: RescueColors.navy,
                      fontWeight: FontWeight.w900,
                      fontSize: 27,
                      height: 1.1,
                    ),
                  ),

                  SizedBox(height: 4),

                  Text(
                    'Provide the details of your\n'
                    'emergency request.',
                    style: TextStyle(
                      color: RescueColors.navy,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // SECTION TITLE
  // ========================================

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
          size: 23,
          color: RescueColors.teal,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: RescueColors.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),

              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: RescueColors.navy,
                    fontSize: 11.5,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ========================================
  // EMERGENCY TYPE CARD
  // ========================================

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
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 2,
                  ),
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        color: RescueColors.teal,
                        size: 26,
                      ),

                      const SizedBox(height: 4),

                      Text(
                        title,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: RescueColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (selected)
                const Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.check_circle,
                    color: RescueColors.teal,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ========================================
  // SIX EMERGENCY TYPES
  // ========================================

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
                Icons.local_fire_department,
                height: 82,
              ),
            ),

            const SizedBox(width: 7),

            Expanded(
              child: _emergencyCard(
                'Medical',
                Icons.medical_services,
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

  // ========================================
  // FIELD DECORATION
  // ========================================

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
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: RescueColors.border,
        ),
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

  // ========================================
  // LOCATION FIELD
  // ========================================

  Widget _locationField() {
    return TextField(
      controller: _locationController,
      textInputAction: TextInputAction.next,
      style: const TextStyle(
        color: RescueColors.navy,
        fontSize: 13,
      ),

      decoration: _fieldStyle(
        'Enter location, village or landmark',
      ).copyWith(
        prefixIcon: const Icon(
          Icons.my_location_outlined,
          color: Color(0xFF66758D),
          size: 21,
        ),

        suffixIcon: IconButton(
          tooltip: 'Use GPS location',
          onPressed: () {
            _message(
              'GPS is not connected yet. '
              'Please enter your location.',
            );
          },
          icon: const Icon(
            Icons.gps_fixed_rounded,
            color: RescueColors.teal,
            size: 22,
          ),
        ),
      ),
    );
  }

  // ========================================
  // DESCRIPTION FIELD
  // ========================================

  Widget _descriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextField(
          controller: _descriptionController,
          maxLength: 300,
          minLines: 3,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          textCapitalization:
              TextCapitalization.sentences,
          style: const TextStyle(
            color: RescueColors.navy,
            fontSize: 13,
          ),

          decoration: _fieldStyle(
            'Type your situation and the help you need...',
          ).copyWith(
            counterText: '',
          ),
        ),

        const SizedBox(height: 4),

        Text(
          '${_descriptionController.text.length}/300',
          style: const TextStyle(
            color: RescueColors.navy,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // ========================================
  // OR DIVIDER
  // ========================================

  Widget _orDivider() {
    return const Row(
      children: [
        Expanded(
          child: Divider(
            color: RescueColors.border,
          ),
        ),

        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
          ),
          child: Text(
            'or',
            style: TextStyle(
              color: RescueColors.navy,
              fontSize: 12,
            ),
          ),
        ),

        Expanded(
          child: Divider(
            color: RescueColors.border,
          ),
        ),
      ],
    );
  }

  // ========================================
  // CONTACT FIELD
  // ========================================

  Widget _contactField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: RescueColors.border,
        ),
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          Container(
            width: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: RescueColors.mint,
              borderRadius:
                  BorderRadius.horizontal(
                left: Radius.circular(11),
              ),
            ),
            child: const Text(
              '+94',
              style: TextStyle(
                color: RescueColors.teal,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                color: RescueColors.navy,
                fontSize: 13,
              ),
              decoration: const InputDecoration(
                hintText: 'Enter your mobile number',
                hintStyle: TextStyle(
                  color: Color(0xFF66758D),
                  fontSize: 12.5,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(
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

  // ========================================
  // ADD PHOTO
  // ========================================

  Widget _photoButton() {
    return SizedBox(
      width: double.infinity,
      height: 70,
      child: OutlinedButton(
        onPressed: () {
          _message(
            'Photo capture is not connected yet.',
          );
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: RescueColors.paleMint,
          side: const BorderSide(
            color: RescueColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),

        child: const Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: RescueColors.teal,
              size: 30,
            ),

            SizedBox(height: 3),

            Text(
              'Take a Photo',
              style: TextStyle(
                color: RescueColors.navy,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========================================
  // SUBMIT BUTTON
  // ========================================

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
          size: 25,
        ),
        label: const Text(
          'Submit Request',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
    );
  }

  // ========================================
  // FIXED BOTTOM NAVIGATION
  // ========================================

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
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: RescueColors.border,
                ),
              ),
            ),
            child: Row(
              children: [
                _navItem(
                  Icons.home_outlined,
                  'Home',
                  _goBack,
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
    String title,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: RescueColors.navy,
              size: 26,
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: const TextStyle(
                color: RescueColors.navy,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
