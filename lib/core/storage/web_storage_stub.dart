/// Memory storage fallback for non-web environments (unit tests, VM).
class LocalBookingStoragePlatform {
  static final Map<String, String> _memoryStore = {};

  static void saveString(String key, String value) {
    _memoryStore[key] = value;
  }

  static String? readString(String key) {
    return _memoryStore[key];
  }

  static void removeString(String key) {
    _memoryStore.remove(key);
  }
}
