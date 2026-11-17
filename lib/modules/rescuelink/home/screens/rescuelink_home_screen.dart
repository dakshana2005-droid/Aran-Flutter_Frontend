import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

// RescueLink LK prototype. No request is transmitted by this UI alone.
class RescuePalette {
  static const darkTeal = Color(0xFF00A0A0);
  static const mainTeal = Color(0xFF00B0B0);
  static const brightTeal = Color(0xFF00C0B0);
  static const mint = Color(0xFFD0F0F0);
  static const lightMint = Color(0xFFA0F0E0);
  static const navy = Color(0xFF002A50);
}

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

  bool _hasVoice = false;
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

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_type == null) {
      _notice('Please select an emergency type.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    _notice(
      'Not sent. This preview has no server connection. '
      'No emergency assistance has been dispatched.',
    );
  }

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
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }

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
                Text(label,
                    style: const TextStyle(
                        color: RescuePalette.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w800)),
                if (subtitle != null)
                  Text(subtitle,
                      style: const TextStyle(
                          color: RescuePalette.navy, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeTile(String label, IconData icon) {
    final selected = _type == label;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label emergency type',
      child: InkWell(
        onTap: () => setState(() => _type = label),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 77),
          decoration: BoxDecoration(
            color: selected ? RescuePalette.lightMint : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? RescuePalette.darkTeal : const Color(0xFFD5E7EB),
              width: selected ? 1.7 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: RescuePalette.darkTeal, size: 29),
              const SizedBox(height: 3),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: RescuePalette.navy,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeOptions() {
    return Column(
      children: [
        Row(children: [
          for (var i = 0; i < 4; i++) ...[
            if (i != 0) const SizedBox(width: 7),
            Expanded(child: _typeTile(_types[i].$1, _types[i].$2)),
          ],
        ]),
        const SizedBox(height: 7),
        Row(children: [
          Expanded(child: _typeTile(_types[4].$1, _types[4].$2)),
          const SizedBox(width: 7),
          Expanded(child: _typeTile(_types[5].$1, _types[5].$2)),
        ]),
      ],
    );
  }

  Widget _voiceCard() {
    return VoiceRecordCard(
      onRecordingChanged: (hasAudio) {
        if (mounted) setState(() => _hasVoice = hasAudio);
      },
    );
  }

  Widget _bottomNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        height: 65,
        color: Colors.white,
        child: Row(children: [
          _nav(Icons.home_outlined, 'Home', () => Navigator.maybePop(context)),
          _nav(Icons.article_outlined, 'My Requests',
              () => _notice('My Requests screen is not connected yet.')),
          _nav(Icons.person_outline, 'Profile',
              () => _notice('Profile screen is not connected yet.')),
        ]),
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
            Text(label,
                style: const TextStyle(color: RescuePalette.navy, fontSize: 11)),
          ],
        ),
      ),
    );
  }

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
                      const Text('Request Help',
                          style: TextStyle(
                              fontSize: 27,
                              color: RescuePalette.navy,
                              fontWeight: FontWeight.w900)),
                      const Text('Provide the details of your emergency request.',
                          style: TextStyle(color: RescuePalette.navy, fontSize: 13)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/rescuelink_relief_banner.png',
                          height: 92,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const ColoredBox(color: RescuePalette.mint,
                                child: SizedBox(height: 92)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _section('Emergency Type', Icons.emergency,
                          subtitle: 'Select the type of assistance you need.'),
                      _typeOptions(),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _section('People affected', Icons.people_outline),
                              DropdownButtonFormField<int>(
                                initialValue: _people,
                                decoration: _fieldDecoration('People'),
                                items: [1, 2, 3, 4, 5, 10, 20, 50]
                                    .map((n) => DropdownMenuItem(
                                          value: n, child: Text('$n')))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) setState(() => _people = value);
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
                                    .map((s) => DropdownMenuItem(
                                          value: s, child: Text(s)))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) setState(() => _urgency = value);
                                },
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      _section('Your Location', Icons.location_on_outlined),
                      TextFormField(
                        controller: _location,
                        decoration: _fieldDecoration(
                          'Enter location, village or nearby landmark',
                          icon: Icons.place_outlined,
                        ).copyWith(
                          suffixIcon: IconButton(
                            tooltip: 'GPS location not connected',
                            icon: const Icon(Icons.my_location,
                                color: RescuePalette.darkTeal),
                            onPressed: () => _notice(
                              'GPS is not connected. Enter your location manually.',
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.trim().isEmpty
                            ? 'Please enter your location.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _section('Describe Your Need', Icons.description_outlined),
                      TextFormField(
                        controller: _description,
                        maxLength: 300,
                        minLines: 3,
                        maxLines: 4,
                        decoration: _fieldDecoration(
                          'Type your situation and the help you need...',
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty) && !_hasVoice
                                ? 'Describe your need or record a voice message.'
                                : null,
                      ),
                      const SizedBox(height: 3),
                      const Row(children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('or', style: TextStyle(color: RescuePalette.navy)),
                        ),
                        Expanded(child: Divider()),
                      ]),
                      _voiceCard(),
                      const SizedBox(height: 14),
                      _section('Contact Number', Icons.call_outlined),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: _fieldDecoration('Mobile number',
                          icon: Icons.phone_android).copyWith(prefixText: '+94  '),
                        validator: (value) {
                          final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                          return digits.length < 9
                              ? 'Enter a valid contact number.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _section('Add Photo (Optional)', Icons.image_outlined),
                      OutlinedButton.icon(
                        onPressed: () => _notice(
                          'Photo selection and upload are not connected yet.',
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: RescuePalette.mint,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.add_a_photo_outlined,
                          color: RescuePalette.darkTeal),
                        label: const Text('Take / add photo (UI preview)',
                          style: TextStyle(color: RescuePalette.navy)),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: RescuePalette.darkTeal,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Submit Request',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Not sent — this is a UI prototype, not an emergency dispatch service.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: RescuePalette.navy, fontSize: 12,
                          fontWeight: FontWeight.w600),
                      ),
                      TextButton(
                        onPressed: _previewStatus,
                        child: const Text('Preview second screen (Demo — Not sent)'),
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

// =====================================
// SECOND SCREEN: ACKNOWLEDGMENT-BASED STATUS
// =====================================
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
  // Supply these two values ONLY from an actual acknowledged server response.
  final String? serverReceiptId;
  final DateTime? serverReceivedAt;

  bool get acknowledged =>
      serverReceiptId != null &&
      serverReceiptId!.trim().isNotEmpty &&
      serverReceivedAt != null;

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
            child: Text(title,
              style: const TextStyle(color: RescuePalette.navy,
                fontWeight: FontWeight.w500)),
          ),
          Container(width: 1, height: 29, color: const Color(0xFFD7E6E9)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
              style: const TextStyle(color: RescuePalette.navy,
                fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final received = acknowledged;
    final dateText = received
        ? '${serverReceivedAt!.year}-${serverReceivedAt!.month.toString().padLeft(2, '0')}-${serverReceivedAt!.day.toString().padLeft(2, '0')} '
          '${serverReceivedAt!.hour.toString().padLeft(2, '0')}:${serverReceivedAt!.minute.toString().padLeft(2, '0')}'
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
                        child: Icon(received ? Icons.check : Icons.info_outline,
                            size: 43, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      received ? 'Request Received!' : 'Not Sent',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: RescuePalette.navy,
                        fontSize: 28, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      received
                          ? 'The server has received your request. This is not a rescue dispatch confirmation.'
                          : 'Demo screen only. Your request has NOT been sent. No responder has been contacted.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: RescuePalette.navy,
                        fontSize: 14, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(color: Color(0x17002A50), blurRadius: 12,
                              offset: Offset(0, 4)),
                        ],
                      ),
                      child: Column(
                        children: [
                          _detail(Icons.receipt_long_outlined,
                            'Request ID', received ? serverReceiptId! : 'Not assigned'),
                          const Divider(height: 1),
                          _detail(Icons.medical_services_outlined,
                            'Help Type', helpType),
                          const Divider(height: 1),
                          _detail(Icons.people_outline,
                            'People / Urgency', '$people / $urgency'),
                          const Divider(height: 1),
                          _detail(Icons.event_outlined, 'Received At', dateText),
                          const Divider(height: 1),
                          _detail(Icons.location_on_outlined, 'Location', location),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(
                        'My Requests screen is not connected yet.')),
                    ),
                    icon: const Icon(Icons.article_outlined),
                    label: const Text('View My Requests'),
                    style: FilledButton.styleFrom(
                      backgroundColor: RescuePalette.darkTeal,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context)
                        .popUntil((route) => route.isFirst),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to Dashboard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RescuePalette.darkTeal,
                      minimumSize: const Size.fromHeight(50),
                      side: const BorderSide(color: RescuePalette.darkTeal),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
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
                Image.asset('assets/images/rescuelink_logo.png',
                    width: 44, height: 44, fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.health_and_safety_outlined,
                      color: RescuePalette.darkTeal, size: 35,
                    )),
                const SizedBox(width: 7),
                const Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'RescueLink '),
                    TextSpan(text: 'LK', style: TextStyle(
                      color: RescuePalette.mainTeal)),
                  ]),
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900,
                      color: RescuePalette.navy),
                ),
              ],
            ),
          ),
          Positioned(
            left: 6,
            child: IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back,
                  color: RescuePalette.darkTeal),
            ),
          ),
        ],
      ),
    );
  }
}

// ================================
// VOICE RECORDING: LOCAL ONLY
// ================================

/// RescueLink LK: record, preview and delete one *local* voice note.
/// No upload / SOS dispatch happens in this widget.
class VoiceRecordCard extends StatefulWidget {
  const VoiceRecordCard({super.key, this.onRecordingChanged});

  final ValueChanged<bool>? onRecordingChanged;

  @override
  State<VoiceRecordCard> createState() => _VoiceRecordCardState();
}

class _VoiceRecordCardState extends State<VoiceRecordCard> {
  static const Color teal = Color(0xFF00A0A0);
  static const Color navy = Color(0xFF002A50);
  static const Color mint = Color(0xFFD0F0F0);

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _playerSubscription;
  Timer? _timer;

  bool _isRecording = false;
  bool _isBusy = false;
  bool _isPlaying = false;
  int _elapsedSeconds = 0;
  String? _savedPath;
  String? _activePath;
  Duration _recordedDuration = Duration.zero;
  Duration _position = Duration.zero;
  List<double> _wave = List<double>.filled(32, 0.18);

  @override
  void initState() {
    super.initState();
    _positionSubscription = _player.positionStream.listen((position) {
      if (mounted) setState(() => _position = position);
    });
    _playerSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _isPlaying = state.playing &&
          state.processingState != ProcessingState.completed);
    });
  }

  String _format(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _startRecording() async {
    if (_isBusy || _isRecording) return;
    if (_savedPath != null) {
      _message('Delete the saved voice note before recording another one.');
      return;
    }
    setState(() => _isBusy = true);
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        _message('Microphone permission is needed to record a voice message.');
        return;
      }

      if (!mounted) return;
      final directory = await getTemporaryDirectory();
      if (!mounted) return;
      final path = '${directory.path}/rescuelink_voice_'
          '${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _activePath = path;
      _wave = List<double>.filled(32, 0.18);
      _elapsedSeconds = 0;

      _amplitudeSubscription = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 140))
          .listen((amplitude) {
        if (!mounted) return;
        // Current amplitude is in dBFS. Convert to 0.08...1.0 for bars.
        final value = ((amplitude.current + 55.0) / 55.0)
            .clamp(0.08, 1.0)
            .toDouble();
        setState(() {
          _wave.removeAt(0);
          _wave.add(value);
        });
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() => _elapsedSeconds++);
        if (_elapsedSeconds >= 120) {
          unawaited(_stopRecording());
        }
      });
      if (mounted) setState(() => _isRecording = true);
    } catch (_) {
      _message('Could not start recording. Check the microphone and permission.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _stopRecording() async {
    if (_isBusy || !_isRecording) return;
    setState(() => _isBusy = true);
    _timer?.cancel();
    _timer = null;
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    try {
      final path = await _recorder.stop();
      if (path == null || !await File(path).exists()) {
        _message('No recording was saved. Please try again.');
        return;
      }
      final length = await _player.setFilePath(path);
      if (!mounted) return;
      setState(() {
        _savedPath = path;
        _activePath = null;
        _recordedDuration = length ?? Duration(seconds: _elapsedSeconds);
        _position = Duration.zero;
      });
      widget.onRecordingChanged?.call(true);
    } catch (_) {
      _message('Could not finish the voice recording. Please retry.');
    } finally {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _togglePlay() async {
    if (_savedPath == null || _isBusy) return;
    try {
      if (_player.playing) {
        await _player.pause();
      } else {
        if (_player.processingState == ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }
        unawaited(_player.play());
      }
    } catch (_) {
      _message('Playback could not start.');
    }
  }

  Future<void> _deleteRecording() async {
    final path = _savedPath;
    if (path == null || _isBusy) return;
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete voice message?'),
        content: const Text('This will remove the recording from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (delete != true || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await _player.stop();
      final file = File(path);
      if (await file.exists()) await file.delete();
      if (!mounted) return;
      setState(() {
        _savedPath = null;
        _recordedDuration = Duration.zero;
        _position = Duration.zero;
        _elapsedSeconds = 0;
        _isPlaying = false;
        _wave = List<double>.filled(32, 0.18);
      });
      widget.onRecordingChanged?.call(false);
    } catch (_) {
      _message('Could not delete recording.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// On leaving the demo, remove any recording left in temporary storage.
  Future<void> _cleanUp() async {
    try {
      if (_isRecording) await _recorder.stop();
    } catch (_) {}
    await _amplitudeSubscription?.cancel();
    await _positionSubscription?.cancel();
    await _playerSubscription?.cancel();
    await _player.dispose();
    await _recorder.dispose();
    for (final path in <String?>[_savedPath, _activePath]) {
      if (path == null) continue;
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_cleanUp());
    super.dispose();
  }

  Widget _waveform({bool playback = false}) {
    final fraction = _recordedDuration.inMilliseconds == 0
        ? 0.0
        : (_position.inMilliseconds / _recordedDuration.inMilliseconds)
            .clamp(0.0, 1.0);
    return SizedBox(
      height: 34,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_wave.length, (i) {
          final progress = i / _wave.length;
          final active = !playback || progress <= fraction;
          return Container(
            width: 2.5,
            height: 6 + _wave[i] * 28,
            decoration: BoxDecoration(
              color: active ? teal : const Color(0xFFB5C4D3),
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasRecording = _savedPath != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: mint),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.graphic_eq, color: teal, size: 27),
              const SizedBox(width: 20),
              InkWell(
                onTap: _isBusy
                    ? null
                    : (_isRecording ? _stopRecording : _startRecording),
                borderRadius: BorderRadius.circular(50),
                child: CircleAvatar(
                  radius: 27,
                  backgroundColor: teal,
                  child: Icon(
                    _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              const Icon(Icons.graphic_eq, color: teal, size: 27),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _isRecording ? 'Recording... Tap to stop' : 'Record',
            style: const TextStyle(
              color: navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            _isRecording
                ? '$_elapsedSeconds seconds • max 2 minutes'
                : hasRecording
                    ? 'Voice message saved on this device (Not sent)'
                    : 'Tap to record your voice message',
            textAlign: TextAlign.center,
            style: const TextStyle(color: navy, fontSize: 12),
          ),
          if (_isRecording) ...[
            const SizedBox(height: 8),
            _waveform(),
            const SizedBox(height: 4),
            Text(_format(Duration(seconds: _elapsedSeconds)),
                style: const TextStyle(color: navy)),
          ],
          if (hasRecording && !_isRecording) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD8E7E8)),
              ),
              child: Row(
                children: [
                  IconButton.filled(
                    tooltip: _isPlaying ? 'Pause recording' : 'Play recording',
                    onPressed: _isBusy ? null : _togglePlay,
                    style: IconButton.styleFrom(backgroundColor: teal),
                    icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: _waveform(playback: true)),
                  const SizedBox(width: 8),
                  Text(
                    _format(_recordedDuration),
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete recording',
                    onPressed: _isBusy ? null : _deleteRecording,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
