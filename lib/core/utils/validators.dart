/// Shared validation utility methods for ARAN form inputs.
class AppValidators {
  AppValidators._();

  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
  );

  static final RegExp _phoneRegExp = RegExp(r'^(?:0|94|\+94)?(?:7[0-9]{8})$');

  static final RegExp _digitsOnlyRegExp = RegExp(r'^[0-9]+$');

  /// Validates required text.
  static String? required(
    String? value, [
    String message = 'This field is required',
  ]) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  /// Validates standard email addresses (backend max length: 254).
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }
    final trimmed = value.trim();
    if (trimmed.length > 254) {
      return 'Email address must be 254 characters or fewer';
    }
    if (!_emailRegExp.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Validates Sri Lankan mobile phone numbers (e.g., 0712345678, +94712345678, 712345678).
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    final sanitized = value.replaceAll(RegExp(r'[\s\-]'), '');
    if (!_phoneRegExp.hasMatch(sanitized)) {
      return 'Please enter a valid 9 or 10-digit mobile number';
    }
    return null;
  }

  /// Validates that an input is either a valid email address or a valid phone number.
  static String? emailOrPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email or phone number';
    }
    final trimmed = value.trim();
    final isEmail = _emailRegExp.hasMatch(trimmed);
    final sanitizedPhone = trimmed.replaceAll(RegExp(r'[\s\-]'), '');
    final isPhone = _phoneRegExp.hasMatch(sanitizedPhone);

    if (!isEmail && !isPhone) {
      return 'Please enter a valid email address or phone number';
    }
    return null;
  }

  /// Validates secure passwords: at least 8 characters, including letter and number.
  static String? password(String? value, {int minLength = 8}) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    final hasLetter = RegExp(r'[a-zA-Z]').hasMatch(value);
    final hasDigit = RegExp(r'[0-9]').hasMatch(value);

    if (!hasLetter || !hasDigit) {
      return 'Password must contain both letters and numbers';
    }
    return null;
  }

  /// Validates registration passwords against the backend 8–128 character policy
  /// without imposing conflicting frontend-only composition rules.
  static String? registrationPassword(
    String? value, {
    int minLength = 8,
    int maxLength = 128,
  }) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    if (value.length > maxLength) {
      return 'Password must be $maxLength characters or fewer';
    }
    return null;
  }

  /// Validates confirmation password match.
  static String? confirmPassword(String? value, String? originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != originalPassword) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Validates full user name (backend DisplayName max length: 100).
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (trimmed.length > 100) {
      return 'Name must be 100 characters or fewer';
    }
    return null;
  }

  /// Validates OTP verification code (defaults to 6 digits).
  static String? otp(String? value, {int length = 6}) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter the verification code';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegExp.hasMatch(trimmed)) {
      return 'Code must contain numbers only';
    }
    if (trimmed.length != length) {
      return 'Code must be exactly $length digits';
    }
    return null;
  }

  /// Validates positive numeric inputs (e.g. transport fee, experience).
  static String? positiveNumber(String? value, {required String fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }
    final number = double.tryParse(value.trim());
    if (number == null || number < 0) {
      return 'Please enter a valid $fieldName';
    }
    return null;
  }

  /// Validates that at least one item has been selected from a list.
  static String? minSelection<T>(
    List<T>? items, {
    int min = 1,
    String? fieldName,
  }) {
    if (items == null || items.length < min) {
      return 'Please select at least $min ${fieldName ?? "option"}';
    }
    return null;
  }
}
