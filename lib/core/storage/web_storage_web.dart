// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Browser local storage implementation for Chrome/Web.
/// Data persists across Chrome page refreshes and browser reopens.
class LocalBookingStoragePlatform {
  static void saveString(String key, String value) {
    try {
      html.window.localStorage[key] = value;
    } catch (_) {}
  }

  static String? readString(String key) {
    try {
      return html.window.localStorage[key];
    } catch (_) {
      return null;
    }
  }

  static void removeString(String key) {
    try {
      html.window.localStorage.remove(key);
    } catch (_) {}
  }
}
