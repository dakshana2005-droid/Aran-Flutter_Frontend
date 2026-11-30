import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/rescue_user_profile_model.dart';

/// Central repository managing user profile preferences for RescueLink LK.
///
/// Holds profile state, persists preferences with SharedPreferences,
/// and notifies listeners of changes.
class RescueProfileRepository {
  static const String _prefLanguageKey = 'rescuelink_preferred_language';
  static const String _prefNameKey = 'rescuelink_user_name';
  static const String _prefContactKey = 'rescuelink_user_contact';

  RescueProfileRepository._internal() {
    _loadFromPreferences().catchError((_) {});
  }

  static final RescueProfileRepository instance =
      RescueProfileRepository._internal();

  RescueUserProfileModel _profile = const RescueUserProfileModel();

  final ValueNotifier<RescueUserProfileModel> profileNotifier =
      ValueNotifier<RescueUserProfileModel>(const RescueUserProfileModel());

  /// Loads persisted profile preferences.
  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lang = prefs.getString(_prefLanguageKey);
      final name = prefs.getString(_prefNameKey);
      final phone = prefs.getString(_prefContactKey);

      if (lang != null || name != null || phone != null) {
        _profile = _profile.copyWith(
          preferredLanguage: lang ?? _profile.preferredLanguage,
          name: name ?? _profile.name,
          contactNumber: phone ?? _profile.contactNumber,
        );
        profileNotifier.value = _profile;
      }
    } catch (_) {
      // Gracefully fall back to in-memory defaults if storage is unavailable (e.g. initial test run)
    }
  }

  /// Returns current profile snapshot.
  RescueUserProfileModel get currentProfile => _profile;

  /// Updates profile and notifies active UI listeners, saving to preferences.
  void updateProfile(RescueUserProfileModel updated) {
    _profile = updated;
    profileNotifier.value = updated;
    _saveToPreferences(updated).catchError((_) {});
  }

  Future<void> _saveToPreferences(RescueUserProfileModel model) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLanguageKey, model.preferredLanguage);
      await prefs.setString(_prefNameKey, model.name);
      await prefs.setString(_prefContactKey, model.contactNumber);
    } catch (_) {}
  }

  /// Sets preferred language and notifies listeners.
  void setLanguage(String lang) {
    updateProfile(_profile.copyWith(preferredLanguage: lang));
  }

  /// Resets profile to defaults (e.g. on test teardown or logout).
  void reset({bool clearPrefs = false}) {
    _profile = const RescueUserProfileModel();
    profileNotifier.value = _profile;
    if (clearPrefs) {
      clearPreferences().catchError((_) {});
    }
  }

  /// Clears stored preferences asynchronously.
  Future<void> clearPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefLanguageKey);
      await prefs.remove(_prefNameKey);
      await prefs.remove(_prefContactKey);
    } catch (_) {}
  }
}
