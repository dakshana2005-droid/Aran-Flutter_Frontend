
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'voice_record_cleanup_native.dart'
    if (dart.library.js_interop)
        'voice_record_cleanup_web.dart' as cleanup;

// ========================================
// RESCUELINK LK - INLINE VOICE RECORDER
// ========================================

class VoiceRecordCard extends StatefulWidget {
  final int characterCount;
  final ValueChanged<bool>? onRecordingChanged;

  const VoiceRecordCard({
    super.key,
    this.characterCount = 0,
    this.onRecordingChanged,
  });

  @override
  State<VoiceRecordCard> createState() =>
      _VoiceRecordCardState();
}

class _VoiceRecordCardState
    extends State<VoiceRecordCard> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  Timer? _timer;
  StreamSubscription<PlayerState>? _playerSubscription;

  bool _isRecording = false;
  bool _isBusy = false;
  bool _isPlaying = false;
  bool _readyToPlay = false;

  String? _savedPath;

  Duration _recordDuration = Duration.zero;

  static const Color teal = Color(0xFF00A0A0);
  static const Color navy = Color(0xFF002A50);
  static const Color mint = Color(0xFFE5F9FA);
  static const Color greyWave = Color(0xFFABB8CC);

  // ========================================
  // INITIALIZATION
  // ========================================

  @override
  void initState() {
    super.initState();

    _playerSubscription =
        _player.playerStateStream.listen((state) {
      if (!mounted) return;

      final playing = state.playing &&
          state.processingState !=
              ProcessingState.completed;

      if (_isPlaying != playing) {
        setState(() {
          _isPlaying = playing;
        });
      }
    });
  }

  // ========================================
  // TIME FORMAT
  // ========================================

  String _time(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ========================================
  // START RECORDING
  // ========================================

  Future<void> _startRecording() async {
    if (_isBusy || _isRecording) return;

    if (_savedPath != null) {
      _message(
        'Delete your previous recording first.',
      );
      return;
    }

    setState(() {
      _isBusy = true;
    });

    try {
      final permission =
          await _recorder.hasPermission();

      if (!permission) {
        _message(
          'Please allow microphone permission.',
        );
        return;
      }

      final timestamp =
          DateTime.now().millisecondsSinceEpoch;

      final String path;

      if (kIsWeb) {
        path = 'rescuelink_$timestamp.webm';
      } else {
        final directory =
            await getTemporaryDirectory();

        path =
            '${directory.path}/rescuelink_$timestamp.m4a';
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
        _isRecording = true;
        _recordDuration = Duration.zero;
      });

      _timer?.cancel();

      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (timer) {
          if (!mounted || !_isRecording) {
            timer.cancel();
            return;
          }

          setState(() {
            _recordDuration +=
                const Duration(seconds: 1);
          });
        },
      );
    } catch (error) {
      _message(
        'Unable to start recording: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ========================================
  // STOP RECORDING
  // ========================================

  Future<void> _stopRecording() async {
    if (_isBusy || !_isRecording) return;

    setState(() {
      _isBusy = true;
    });

    _timer?.cancel();

    try {
      final path = await _recorder.stop();

      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      if (path == null || path.isEmpty) {
        _message(
          'Recording could not be saved.',
        );
        return;
      }

      setState(() {
        _savedPath = path;
        _readyToPlay = false;
      });

      widget.onRecordingChanged?.call(true);

      try {
        if (kIsWeb) {
          await _player.setUrl(path);
        } else {
          await _player.setFilePath(path);
        }

        if (mounted) {
          setState(() {
            _readyToPlay = true;
          });
        }
      } catch (error) {
        _message(
          'Recording saved, but playback failed: $error',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }

      _message(
        'Unable to stop recording: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ========================================
  // PLAY / PAUSE
  // ========================================

  Future<void> _playPause() async {
    if (_isBusy || !_readyToPlay) return;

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
    } catch (error) {
      _message('Playback error: $error');
    }
  }

  Future<void> _playAudio() async {
    try {
      await _player.play();
    } catch (error) {
      _message('Playback error: $error');
    }
  }

  // ========================================
  // DELETE CONFIRMATION
  // ========================================

  Future<void> _confirmDelete() async {
    if (_savedPath == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete recording?',
          ),
          content: const Text(
            'Your voice recording will be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _deleteRecording();
    }
  }

  // ========================================
  // DELETE RECORDING
  // ========================================

  Future<void> _deleteRecording() async {
    final path = _savedPath;

    if (_isBusy || path == null) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await _player.stop();

      await cleanup.deleteSavedAudio(path);

      if (!mounted) return;

      setState(() {
        _savedPath = null;
        _recordDuration = Duration.zero;
        _isPlaying = false;
        _readyToPlay = false;
      });

      widget.onRecordingChanged?.call(false);

      _message('Recording deleted.');
    } catch (error) {
      _message(
        'Unable to delete recording: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // ========================================
  // WAVEFORM DESIGN
  // ========================================

  Widget _waveform() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final barCount =
            (constraints.maxWidth / 6)
                .floor()
                .clamp(8, 38);

        return Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceEvenly,
          children: List.generate(
            barCount,
            (index) {
              final height =
                  (6 + (index * 11) % 22)
                      .toDouble();

              return Container(
                width: 2.5,
                height: height,
                decoration: BoxDecoration(
                  color: index < barCount ~/ 2
                      ? teal
                      : greyWave,
                  borderRadius:
                      BorderRadius.circular(3),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ========================================
  // AUDIO PLAYER INSIDE TEXT BOX
  // ========================================

  Widget _audioPlayerRow() {
    return Container(
      width: double.infinity,
      height: 54,
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
      ),
      decoration: BoxDecoration(
        color: mint,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          // Play / Pause
          IconButton(
            tooltip: _isPlaying
                ? 'Pause recording'
                : 'Play recording',
            onPressed: _readyToPlay && !_isBusy
                ? () {
                    unawaited(_playPause());
                  }
                : null,
            icon: Icon(
              _isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_fill,
              size: 30,
              color: teal,
            ),
          ),

          const SizedBox(width: 4),

          // Audio waveform
          Expanded(
            child: _waveform(),
          ),

          const SizedBox(width: 5),

          // Recording duration
          Text(
            _time(_recordDuration),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: navy,
            ),
          ),

          // Delete button
          IconButton(
            tooltip: 'Delete voice recording',
            onPressed: _isBusy
                ? null
                : () {
                    unawaited(_confirmDelete());
                  },
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 24,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // INLINE RECORDING UI
  // ========================================

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Character counter
            Text(
              '${widget.characterCount}/300',
              style: const TextStyle(
                fontSize: 11,
                color: navy,
              ),
            ),

            const Spacer(),

            // Show timer while recording
            if (_isRecording) ...[
              Text(
                'Recording ${_time(_recordDuration)}',
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(width: 8),
            ],

            // Small mic inside text box
            IconButton.filled(
              tooltip: _isRecording
                  ? 'Stop recording'
                  : 'Start voice recording',
              onPressed: _isBusy
                  ? null
                  : () {
                      if (_isRecording) {
                        unawaited(_stopRecording());
                      } else {
                        unawaited(_startRecording());
                      }
                    },

              style: IconButton.styleFrom(
                backgroundColor: _isRecording
                    ? Colors.red
                    : teal,
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
                shape: const CircleBorder(),
              ),

              icon: Icon(
                _isRecording
                    ? Icons.stop_rounded
                    : Icons.mic_rounded,
                size: 23,
              ),
            ),
          ],
        ),

        // Player appears in same text box
        if (_savedPath != null) ...[
          const SizedBox(height: 8),

          _audioPlayerRow(),
        ],
      ],
    );
  }

  // ========================================
  // CLEANUP WHEN PAGE CLOSES
  // ========================================

  Future<void> _cleanup() async {
    try {
      if (_isRecording) {
        await _recorder.cancel();
      }

      await _recorder.dispose();
      await _player.dispose();

      final path = _savedPath;
      if (path != null) {
        await cleanup.deleteSavedAudio(path);
      }
    } catch (error) {
      debugPrint(
        'Voice cleanup error: $error',
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _playerSubscription?.cancel();

    unawaited(_cleanup());

    super.dispose();
  }
}
