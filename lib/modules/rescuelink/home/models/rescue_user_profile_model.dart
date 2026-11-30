/// User profile model for RescueLink LK module.
class RescueUserProfileModel {
  final String name;
  final String contactNumber;
  final String preferredLanguage;

  static const List<String> supportedLanguages = [
    'English',
    'Tamil',
    'Sinhala',
  ];

  const RescueUserProfileModel({
    this.name = '',
    this.contactNumber = '',
    this.preferredLanguage = 'English',
  });

  bool get hasName => name.trim().isNotEmpty;
  bool get hasContactNumber => contactNumber.trim().isNotEmpty;

  String get displayName => hasName ? name.trim() : 'Not added';
  String get displayContactNumber =>
      hasContactNumber ? contactNumber.trim() : 'Not added';

  RescueUserProfileModel copyWith({
    String? name,
    String? contactNumber,
    String? preferredLanguage,
  }) {
    return RescueUserProfileModel(
      name: name ?? this.name,
      contactNumber: contactNumber ?? this.contactNumber,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    );
  }
}
