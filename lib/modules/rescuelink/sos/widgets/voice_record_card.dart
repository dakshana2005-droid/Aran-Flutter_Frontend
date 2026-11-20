
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'voice_record_cleanup_native.dart'
    if (dart.library.js_interop)
        'voice_record_cleanup_web.dart' as cleanup;

class VoiceRecordCard extends StatefulWidget {
  final ValueChanged<bool>? onRecordingChanged;

  const VoiceRecordCard({
    super.key,
    this.onRecordingChanged,
  });

  @override
  State<VoiceRecordCard> createState() =>
      _VoiceRecordCardState();
}

class _VoiceRecordCardState extends State<VoiceRecordCard> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  Timer? _timer;
  StreamSubscription<PlayerState>? _subscription;

  bool _recording = false;
  bool _busy = false;
  bool _playing = false;
  bool _ready = false;

  String? _savedPath;
  Duration _duration = Duration.zero;

  static const teal = Color(0xFF00A0A0);
  static const navy = Color(0xFF002A50);

  @override
  void initState() {
    super.initState();

    _subscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;

      setState(() {
        _playing = state.playing &&
            state.processingState != ProcessingState.completed;
      });
    });
  }

  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _startRecording() async {
    if (_busy || _recording) return;

    if (_savedPath != null) {
      _message('Delete the existing recording first.');
      return;
    }

    setState(() => _busy = true);

    try {
      if (!await _recorder.hasPermission()) {
        _message('Please allow microphone permission.');
        return;
      }

      final timestamp =
          DateTime.now().millisecondsSinceEpoch;

      final String path;

      if (kIsWeb) {
        path = 'rescuelink_$timestamp.webm';
      } else {
        final directory = await getTemporaryDirectory();
        path = '${directory.path}/rescuelink_$timestamp.m4a';
      }

      await _recorder.start(
        RecordConfig(
          encoder: kIsWeb
              ? AudioEncoder.opus
              : AudioEncoder.aacLc,
        ),
        path: path,
      );

      if (!mounted) {
        await _recorder.cancel();
        return;
      }

      setState(() {
        _recording = true;
        _duration = Duration.zero;
      });

      widget.onRecordingChanged?.call(true);

      _timer?.cancel();

      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (!mounted || !_recording) return;

          setState(() {
            _duration += const Duration(seconds: 1);
          });
        },
      );
    } catch (e) {
      _message('Recording error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopRecording() async {
    if (_busy || !_recording) return;

    setState(() => _busy = true);
    _timer?.cancel();

    try {
      final path = await _recorder.stop();

      if (!mounted) return;

      setState(() {
        _recording = false;
        _savedPath = path;
        _ready = false;
      });

      if (path == null || path.isEmpty) {
        widget.onRecordingChanged?.call(false);
        _message('Recording could not be saved.');
        return;
      }

      try {
        if (kIsWeb) {
          await _player.setUrl(path);
        } else {
          await _player.setFilePath(path);
        }

        if (mounted) {
          setState(() => _ready = true);
        }
      } catch (e) {
        _message('Playback unavailable: $e');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _recording = false);
      }
      widget.onRecordingChanged?.call(false);
      _message('Stop recording error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playPause() async {
    if (!_ready || _busy) return;

    try {
      if (_player.playing) {
        await _player.pause();
      } else {
        if (_player.processingState ==
            ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }

        unawaited(_playAudio());
      }
    } catch (e) {
      _message('Playback error: $e');
    }
  }

  Future<void> _playAudio() async {
    try {
      await _player.play();
    } catch (e) {
      _message('Playback error: $e');
    }
  }

  Future<void> _deleteRecording() async {
    if (_busy || _savedPath == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording?'),
        content: const Text(
          'Your voice recording will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);

    try {
      await _player.stop();
      await cleanup.deleteSavedAudio(_savedPath!);

      if (!mounted) return;

      setState(() {
        _savedPath = null;
        _duration = Duration.zero;
        _playing = false;
        _ready = false;
      });

      widget.onRecordingChanged?.call(false);
    } catch (e) {
      _message('Delete error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Compact microphone button
        Semantics(
          button: true,
          label: _recording
              ? 'Stop voice recording'
              : 'Start voice recording',
          child: IconButton(
            tooltip: _recording
                ? 'Stop recording'
                : 'Record voice message',
            onPressed: _busy
                ? null
                : () {
                    if (_recording) {
                      unawaited(_stopRecording());
                    } else {
                      unawaited(_startRecording());
                    }
                  },
            style: IconButton.styleFrom(
              backgroundColor: _recording
                  ? Colors.red
                  : navy,
              foregroundColor: Colors.white,
              minimumSize: const Size(40, 40),
              tapTargetSize: MaterialTapTargetSize.padded,
              shape: const CircleBorder(),
            ),
            icon: Icon(
              _recording
                  ? Icons.stop_rounded
                  : Icons.mic_rounded,
              size: 21,
            ),
          ),
        ),

        if (_recording)
          Text(
            'Recording ${_formatTime(_duration)}',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.red,
              fontWeight: FontWeight.w600,
            ),
          ),

        // Show player only after recording
        if (_savedPath != null) ...[
          const SizedBox(height: 6),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 5,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F9FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: _playing ? 'Pause' : 'Play',
                  onPressed: _ready && !_busy
                      ? () => unawaited(_playPause())
                      : null,
                  icon: Icon(
                    _playing
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: teal,
                    size: 29,
                  ),
                ),

                Text(
                  _formatTime(_duration),
                  style: const TextStyle(
                    fontSize: 12,
                    color: navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                IconButton(
                  tooltip: 'Delete recording',
                  onPressed: _busy
                      ? null
                      : () => unawaited(_deleteRecording()),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                    size: 23,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _cleanup() async {
    try {
      if (_recording) {
        await _recorder.cancel();
      }

      await _recorder.dispose();
      await _player.dispose();

      if (_savedPath != null) {
        await cleanup.deleteSavedAudio(_savedPath!);
      }
    } catch (e) {
      debugPrint('Voice cleanup error: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    unawaited(_cleanup());
    super.dispose();
  }
}
