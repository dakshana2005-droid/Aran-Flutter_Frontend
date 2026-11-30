import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Service managing Text-to-Speech (TTS) playback for RescueLink LK.
///
/// Supports multilingual synthesis (English, Tamil, Sinhala), tracks speaking state,
/// handles unsupported device voices gracefully, and exposes testing hooks.
class RescueTtsService {
  RescueTtsService({FlutterTts? ttsInstance})
      : _tts = ttsInstance ?? FlutterTts() {
    _initHandlers();
  }

  final FlutterTts _tts;

  /// Notifier reflecting whether audio playback is currently active.
  final ValueNotifier<bool> isSpeakingNotifier = ValueNotifier<bool>(false);

  /// ID of the instruction currently being read, if any.
  String? currentlySpokenId;

  /// Default speech rate for reading instructions.
  /// 0.55 provides a natural, comfortable, and clear reading cadence
  /// (slightly faster than 0.50 to prevent sounding sluggish while avoiding rushed delivery).
  static const double defaultSpeechRate = 0.55;

  /// Whether speech playback is active.
  bool get isSpeaking => isSpeakingNotifier.value;

  // --- Testing & Mocking Hooks ---
  static bool Function(String langCode)? languageAvailabilityOverride;
  static Future<bool> Function({
    required String text,
    required String langCode,
  })? speakOverride;
  static Future<void> Function()? stopOverride;

  void _initHandlers() {
    try {
      _tts.setStartHandler(() {
        isSpeakingNotifier.value = true;
      });
      _tts.setCompletionHandler(() {
        isSpeakingNotifier.value = false;
        currentlySpokenId = null;
      });
      _tts.setCancelHandler(() {
        isSpeakingNotifier.value = false;
        currentlySpokenId = null;
      });
      _tts.setErrorHandler((dynamic msg) {
        isSpeakingNotifier.value = false;
        currentlySpokenId = null;
      });
    } catch (_) {
      // In tests or unsupported environments, ignore missing platform channels
    }
  }

  /// Maps app preferred language string to standard BCP-47 locale tag.
  String resolveLocaleTag(String preferredLanguage) {
    final lower = preferredLanguage.trim().toLowerCase();
    if (lower == 'tamil' || lower == 'ta' || lower.startsWith('ta-')) {
      return 'ta-IN';
    }
    if (lower == 'sinhala' || lower == 'si' || lower.startsWith('si-')) {
      return 'si-LK';
    }
    return 'en-US';
  }

  /// Checks if the requested language locale is supported by device synthesis engine.
  Future<bool> isLanguageSupported(String localeTag) async {
    if (languageAvailabilityOverride != null) {
      return languageAvailabilityOverride!(localeTag);
    }

    if (speakOverride != null) {
      return true;
    }

    try {
      // 1. Direct check
      final dynamic isAvail = await _tts.isLanguageAvailable(localeTag);
      if (isAvail == 1 || isAvail == true) {
        return true;
      }

      // 2. Query available language list
      final dynamic languages = await _tts.getLanguages;
      if (languages is List) {
        final prefix = localeTag.split('-').first.toLowerCase();
        final match = languages.any((lang) {
          final lStr = lang.toString().toLowerCase().replaceAll('_', '-');
          return lStr == localeTag.toLowerCase() ||
              lStr.startsWith('$prefix-') ||
              lStr == prefix;
        });
        if (match) return true;
      }

      // 3. Check base language code (e.g., 'ta' for 'ta-IN', 'si' for 'si-LK')
      final baseCode = localeTag.split('-').first;
      final dynamic baseAvail = await _tts.isLanguageAvailable(baseCode);
      if (baseAvail == 1 || baseAvail == true) {
        return true;
      }
    } catch (_) {
      // Platform channels missing or unsupported
    }

    return false;
  }

  /// Reads [text] aloud in [preferredLanguage].
  ///
  /// Returns `true` if playback started or was toggled off,
  /// or `false` if the language is unsupported on this device or playback failed.
  Future<bool> speak({
    required String text,
    required String preferredLanguage,
    String? instructionId,
  }) async {
    final localeTag = resolveLocaleTag(preferredLanguage);

    // Stop existing playback first
    await stop();

    final supported = await isLanguageSupported(localeTag);
    if (!supported) {
      return false;
    }

    if (speakOverride != null) {
      final success = await speakOverride!(
        text: text,
        langCode: localeTag,
      );
      if (success) {
        currentlySpokenId = instructionId;
        isSpeakingNotifier.value = true;
      }
      return success;
    }

    try {
      await _tts.setLanguage(localeTag);
      await _tts.setSpeechRate(defaultSpeechRate);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      currentlySpokenId = instructionId;
      isSpeakingNotifier.value = true;

      final dynamic res = await _tts.speak(text);
      if (res == 0) {
        // Platform speak returned failure code
        isSpeakingNotifier.value = false;
        currentlySpokenId = null;
        return false;
      }
      return true;
    } catch (_) {
      isSpeakingNotifier.value = false;
      currentlySpokenId = null;
      return false;
    }
  }

  /// Stops voice playback immediately.
  Future<void> stop() async {
    if (stopOverride != null) {
      await stopOverride!();
      isSpeakingNotifier.value = false;
      currentlySpokenId = null;
      return;
    }

    if (speakOverride != null) {
      isSpeakingNotifier.value = false;
      currentlySpokenId = null;
      return;
    }

    try {
      await _tts.stop();
    } catch (_) {}

    isSpeakingNotifier.value = false;
    currentlySpokenId = null;
  }

  /// Disposes TTS resources.
  void dispose() {
    stop();
    isSpeakingNotifier.dispose();
  }
}
