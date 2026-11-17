import 'package:flutter/material.dart';

// ======================================
// OLYMPUS - RESCUELINK LK COLORS
// ======================================

class RescuePalette {
  static const darkTeal = Color(0xFF00A0A0);
  static const mainTeal = Color(0xFF00B0B0);
  static const brightTeal = Color(0xFF00C0B0);
  static const mint = Color(0xFFD0F0F0);
  static const lightMint = Color(0xFFA0F0E0);
  static const navy = Color(0xFF002A50);
}

// ======================================
// PAGE 1 - REQUEST HELP
// ======================================

class RequestHelpScreen extends StatefulWidget {
  const RequestHelpScreen({super.key});

  @override
  State<RequestHelpScreen> createState() => _RequestHelpScreenState();
}

class _RequestHelpScreenState extends State<RequestHelpScreen> {
  final _formKey = GlobalKey<FormState>();

  final _location = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();

  String? _type;
  String _urgency = 'High';
  int _people = 1;

  static const _types = <(String, IconData)>[
    ('Flood', Icons.water),
    ('Landslide', Icons.landscape),
    ('Fire', Icons.local_fire_department),
    ('Medical', Icons.medical_services),
    ('Food & Water', Icons.restaurant),
    ('Other', Icons.more_horiz),
  ];

  @override
  void dispose() {
    _location.dispose();
    _description.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  // No backend is connected yet.
  // Never display successful submission here.
  void _submit() {
    FocusScope.of(context).unfocus();

    if (_type == null) {
      _notice('Please select an emergency type.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    _notice(
      'Not sent. No server connection is configured. '
      'No emergency assistance has been dispatched.',
    );
  }

  // UI demonstration only.
  void _previewStatus() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RequestStatusScreen(
          helpType: _type ?? 'Not selected',
          location: _location.text.trim().isEmpty
              ? 'Not entered'
              : _location.text.trim(),
          people: _people,
          urgency: _urgency,
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 19),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4E4E7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4E4E7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: RescuePalette.darkTeal, width: 2),
      ),
    );
  }

  // ======================================
  // SECTION TITLE
  // ======================================

  Widget _section(String label, IconData icon, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: RescuePalette.darkTeal, size: 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: RescuePalette.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: RescuePalette.navy,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======================================
  // EMERGENCY TYPE TILE
  // ======================================

  Widget _typeTile(String label, IconData icon) {
    final selected = _type == label;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label emergency type',
      child: InkWell(
        onTap: () {
          setState(() {
            _type = label;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 77),
          decoration: BoxDecoration(
            color: selected ? RescuePalette.lightMint : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? RescuePalette.darkTeal
                  : const Color(0xFFD5E7EB),
              width: selected ? 1.7 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: RescuePalette.darkTeal, size: 29),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: RescuePalette.navy,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeOptions() {
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i != 0) const SizedBox(width: 7),
              Expanded(child: _typeTile(_types[i].$1, _types[i].$2)),
            ],
          ],
        ),

        const SizedBox(height: 7),

        Row(
          children: [
            Expanded(child: _typeTile(_types[4].$1, _types[4].$2)),
            const SizedBox(width: 7),
            Expanded(child: _typeTile(_types[5].$1, _types[5].$2)),
          ],
        ),
      ],
    );
  }

  // ======================================
  // VOICE RECORDING UI
  // ======================================

  Widget _voiceCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: RescuePalette.mint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.graphic_eq, color: RescuePalette.darkTeal, size: 29),

          const SizedBox(height: 4),

          FilledButton.icon(
            onPressed: () {
              _notice('Voice recording is not connected yet.');
            },
            style: FilledButton.styleFrom(
              backgroundColor: RescuePalette.darkTeal,
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.mic_none),
            label: const Text('Record (UI preview)'),
          ),

          const Text(
            'Voice messages are not recorded or uploaded yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: RescuePalette.navy, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ======================================
  // BOTTOM NAVIGATION
  // ======================================

  Widget _bottomNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        height: 65,
        color: Colors.white,
        child: Row(
          children: [
            _nav(
              Icons.home_outlined,
              'Home',
              () => Navigator.maybePop(context),
            ),
            _nav(
              Icons.article_outlined,
              'My Requests',
              () => _notice('My Requests screen is not connected yet.'),
            ),
            _nav(
              Icons.person_outline,
              'Profile',
              () => _notice('Profile screen is not connected yet.'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nav(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: RescuePalette.navy, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(color: RescuePalette.navy, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================
  // REQUEST HELP SCREEN BODY
  // ======================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FCFD),
      bottomNavigationBar: _bottomNavigation(),

      body: SafeArea(
        child: Column(
          children: [
            _RescueHeader(onBack: () => Navigator.maybePop(context)),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Request Help',
                        style: TextStyle(
                          fontSize: 27,
                          color: RescuePalette.navy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),

                      const Text(
                        'Provide the details of your emergency request.',
                        style: TextStyle(
                          color: RescuePalette.navy,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Emergency illustration
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/rescuelink_relief_banner.png',
                          height: 92,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: RescuePalette.mint,
                            child: SizedBox(height: 92),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      _section(
                        'Emergency Type',
                        Icons.emergency,
                        subtitle: 'Select the type of assistance you need.',
                      ),

                      _typeOptions(),

                      const SizedBox(height: 14),

                      // Affected people and urgency
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _section(
                                  'People affected',
                                  Icons.people_outline,
                                ),
                                DropdownButtonFormField<int>(
                                  initialValue: _people,
                                  decoration: _fieldDecoration('People'),
                                  items: [1, 2, 3, 4, 5, 10, 20, 50].map((n) {
                                    return DropdownMenuItem(
                                      value: n,
                                      child: Text('$n'),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _people = value;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _section('Urgency', Icons.priority_high),
                                DropdownButtonFormField<String>(
                                  initialValue: _urgency,
                                  decoration: _fieldDecoration('Urgency'),
                                  items: ['Critical', 'High', 'Medium', 'Low']
                                      .map((s) {
                                        return DropdownMenuItem(
                                          value: s,
                                          child: Text(s),
                                        );
                                      })
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _urgency = value;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // LOCATION
                      _section('Your Location', Icons.location_on_outlined),

                      TextFormField(
                        controller: _location,
                        decoration:
                            _fieldDecoration(
                              'Enter location, village or nearby landmark',
                              icon: Icons.place_outlined,
                            ).copyWith(
                              suffixIcon: IconButton(
                                tooltip: 'GPS location not connected',
                                icon: const Icon(
                                  Icons.my_location,
                                  color: RescuePalette.darkTeal,
                                ),
                                onPressed: () {
                                  _notice(
                                    'GPS is not connected. Enter your location manually.',
                                  );
                                },
                              ),
                            ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your location.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 14),

                      // DESCRIPTION
                      _section(
                        'Describe Your Need',
                        Icons.description_outlined,
                      ),

                      TextFormField(
                        controller: _description,
                        maxLength: 300,
                        minLines: 3,
                        maxLines: 4,
                        decoration: _fieldDecoration(
                          'Type your situation and the help you need...',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please describe what help you need.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 3),

                      const Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'or',
                              style: TextStyle(color: RescuePalette.navy),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),

                      _voiceCard(),

                      const SizedBox(height: 14),

                      // CONTACT NUMBER
                      _section('Contact Number', Icons.call_outlined),

                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: _fieldDecoration(
                          'Mobile number',
                          icon: Icons.phone_android,
                        ).copyWith(prefixText: '+94  '),
                        validator: (value) {
                          final digits = (value ?? '').replaceAll(
                            RegExp(r'\D'),
                            '',
                          );

                          if (digits.length < 9) {
                            return 'Enter a valid contact number.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 14),

                      // OPTIONAL PHOTO
                      _section('Add Photo (Optional)', Icons.image_outlined),

                      OutlinedButton.icon(
                        onPressed: () {
                          _notice(
                            'Photo selection and upload are not connected yet.',
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: RescuePalette.mint,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_a_photo_outlined,
                          color: RescuePalette.darkTeal,
                        ),
                        label: const Text(
                          'Take / add photo (UI preview)',
                          style: TextStyle(color: RescuePalette.navy),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // SUBMIT BUTTON
                      FilledButton.icon(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: RescuePalette.darkTeal,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.send_outlined),
                        label: const Text(
                          'Submit Request',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Not sent — this is a UI prototype, not an emergency dispatch service.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: RescuePalette.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      TextButton(
                        onPressed: _previewStatus,
                        child: const Text(
                          'Preview second screen (Demo — Not sent)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================
// PAGE 2 - REQUEST STATUS / RECEIPT
// ======================================

class RequestStatusScreen extends StatelessWidget {
  const RequestStatusScreen({
    super.key,
    required this.helpType,
    required this.location,
    required this.people,
    required this.urgency,
    this.serverReceiptId,
    this.serverReceivedAt,
  });

  final String helpType;
  final String location;
  final int people;
  final String urgency;

  // These values must come from a real
  // acknowledged backend response.
  final String? serverReceiptId;
  final DateTime? serverReceivedAt;

  bool get acknowledged =>
      serverReceiptId != null &&
      serverReceiptId!.trim().isNotEmpty &&
      serverReceivedAt != null;

  // ======================================
  // STATUS DETAIL ROW
  // ======================================

  Widget _detail(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 23, color: RescuePalette.darkTeal),

          const SizedBox(width: 12),

          SizedBox(
            width: 106,
            child: Text(
              title,
              style: const TextStyle(
                color: RescuePalette.navy,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Container(width: 1, height: 29, color: const Color(0xFFD7E6E9)),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: RescuePalette.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final received = acknowledged;

    final dateText = received
        ? '${serverReceivedAt!.year}-'
              '${serverReceivedAt!.month.toString().padLeft(2, '0')}-'
              '${serverReceivedAt!.day.toString().padLeft(2, '0')} '
              '${serverReceivedAt!.hour.toString().padLeft(2, '0')}:'
              '${serverReceivedAt!.minute.toString().padLeft(2, '0')}'
        : 'Not submitted';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FCFD),

      body: SafeArea(
        child: Column(
          children: [
            _RescueHeader(onBack: () => Navigator.maybePop(context)),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),

                child: Column(
                  children: [
                    // STATUS ICON
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: received
                          ? const Color(0xFFD5F4E9)
                          : RescuePalette.mint,
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: received
                            ? const Color(0xFF008A72)
                            : RescuePalette.darkTeal,
                        child: Icon(
                          received ? Icons.check : Icons.info_outline,
                          size: 43,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      received ? 'Request Received!' : 'Not Sent',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: RescuePalette.navy,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 9),

                    Text(
                      received
                          ? 'The server has received your request. This is not a rescue dispatch confirmation.'
                          : 'Demo screen only. Your request has NOT been sent. No responder has been contacted.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: RescuePalette.navy,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // REQUEST DETAILS
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x17002A50),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _detail(
                            Icons.receipt_long_outlined,
                            'Request ID',
                            received ? serverReceiptId! : 'Not assigned',
                          ),

                          const Divider(height: 1),

                          _detail(
                            Icons.medical_services_outlined,
                            'Help Type',
                            helpType,
                          ),

                          const Divider(height: 1),

                          _detail(
                            Icons.people_outline,
                            'People / Urgency',
                            '$people / $urgency',
                          ),

                          const Divider(height: 1),

                          _detail(
                            Icons.event_outlined,
                            'Received At',
                            dateText,
                          ),

                          const Divider(height: 1),

                          _detail(
                            Icons.location_on_outlined,
                            'Location',
                            location,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // BOTTOM BUTTONS
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'My Requests screen is not connected yet.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.article_outlined),
                    label: const Text('View My Requests'),
                    style: FilledButton.styleFrom(
                      backgroundColor: RescuePalette.darkTeal,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to Dashboard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RescuePalette.darkTeal,
                      minimumSize: const Size.fromHeight(50),
                      side: const BorderSide(color: RescuePalette.darkTeal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================
// SHARED TOP HEADER
// ======================================

class _RescueHeader extends StatelessWidget {
  const _RescueHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 63,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/rescuelink_logo.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) {
                    return const Icon(
                      Icons.health_and_safety_outlined,
                      color: RescuePalette.darkTeal,
                      size: 35,
                    );
                  },
                ),

                const SizedBox(width: 7),

                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'RescueLink '),
                      TextSpan(
                        text: 'LK',
                        style: TextStyle(color: RescuePalette.mainTeal),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: RescuePalette.navy,
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            left: 6,
            child: IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, color: RescuePalette.darkTeal),
            ),
          ),
        ],
      ),
    );
  }
}
