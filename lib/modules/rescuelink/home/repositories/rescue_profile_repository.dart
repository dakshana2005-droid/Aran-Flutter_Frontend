import 'package:flutter/foundation.dart';

import '../models/rescue_user_profile_model.dart';

/// Central repository managing user profile preferences for RescueLink LK.
///
/// Holds in-memory profile state and notifies listeners of changes.
class RescueProfileRepository {
  RescueProfileRepository._internal();

  static final RescueProfileRepository instance =
      RescueProfileRepository._internal();

  RescueUserProfileModel _profile = const RescueUserProfileModel();

  final ValueNotifier<RescueUserProfileModel> profileNotifier =
      ValueNotifier<RescueUserProfileModel>(const RescueUserProfileModel());

  /// Returns current profile snapshot.
  RescueUserProfileModel get currentProfile => _profile;

  /// Updates profile and notifies active UI listeners.
  void updateProfile(RescueUserProfileModel updated) {
    _profile = updated;
    profileNotifier.value = updated;
  }

  /// Sets preferred language and notifies listeners.
  void setLanguage(String lang) {
    updateProfile(_profile.copyWith(preferredLanguage: lang));
  }

  /// Resets profile to defaults (e.g. on test teardown or logout).
  void reset() {
    _profile = const RescueUserProfileModel();
    profileNotifier.value = _profile;
  }
}
