/// Field checks shared by RescueLink forms. Each returns the message to show
/// under the input box, or null when the value is fine.
class RescueLinkValidators {
  RescueLinkValidators._();

  static final RegExp _nameChars = RegExp(r"^[\p{L}\p{M} .'\-]+$", unicode: true);

  /// Full name: 2–100 characters, letters, spaces and . ' - only.
  static String? name(String raw, {bool required = true}) {
    final value = raw.trim();
    if (value.isEmpty) return required ? 'Enter your full name.' : null;
    if (value.length < 2) return 'Full name must be at least 2 characters.';
    if (value.length > 100) return 'Full name must be 100 characters or less.';
    if (!_nameChars.hasMatch(value)) {
      return 'Use letters only (spaces, . \' - are allowed).';
    }
    return null;
  }

  /// Digits of a phone number with spaces, dashes and brackets removed
  /// (a leading + is kept).
  static String compactPhone(String raw) =>
      raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');

  /// Sri Lankan mobile number, same rule as the rest of the app
  /// (`AppValidators.phone`): 07XXXXXXXX, 947XXXXXXXX or +947XXXXXXXX.
  static String? phone(String raw, {bool required = true}) {
    final value = compactPhone(raw);
    if (value.isEmpty) return required ? 'Enter your phone number.' : null;
    if (!RegExp(r'^\+?[0-9]+$').hasMatch(value)) {
      return 'Use numbers only, e.g. 0771234567.';
    }
    if (!RegExp(r'^(?:0|94|\+94)?7[0-9]{8}$').hasMatch(value)) {
      return 'Enter a valid Sri Lankan mobile number, e.g. 0771234567.';
    }
    return null;
  }

  /// Address: optional unless [required]; 5–250 characters when given.
  static String? address(String raw, {bool required = false}) {
    final value = raw.trim();
    if (value.isEmpty) return required ? 'Enter the address.' : null;
    if (value.length < 5) return 'Address is too short.';
    if (value.length > 250) return 'Address must be 250 characters or less.';
    return null;
  }

  /// Whole-number quantity between [min] and [max].
  static String? quantity(String raw, {int min = 1, int max = 100000}) {
    final value = raw.trim();
    if (value.isEmpty) return 'Enter a quantity.';
    final n = int.tryParse(value);
    if (n == null) return 'Use a whole number.';
    if (n < min) return 'Quantity must be at least $min.';
    if (n > max) return 'Quantity must be $max or less.';
    return null;
  }
}
