import '../../authentication/models/registration_draft.dart';

import 'package:characters/characters.dart';

/// Service option specification for Screen 09 offered services.
class ProviderServiceOption {
  final String id;
  final String title;
  final String nearfixCategory;

  const ProviderServiceOption({
    required this.id,
    required this.title,
    required this.nearfixCategory,
  });
}

/// Catalog of standard selectable offered services for Screen 09.
class ProviderServiceCatalog {
  ProviderServiceCatalog._();

  static const List<ProviderServiceOption> options = [
    ProviderServiceOption(
      id: 'electrical',
      title: 'Electrical',
      nearfixCategory: 'Electrical',
    ),
    ProviderServiceOption(
      id: 'plumbing',
      title: 'Plumbing',
      nearfixCategory: 'Plumbing',
    ),
    ProviderServiceOption(
      id: 'appliance_repair',
      title: 'Appliance Repair',
      nearfixCategory: 'Appliance Repair',
    ),
    ProviderServiceOption(
      id: 'home_repairs',
      title: 'Home Repairs',
      nearfixCategory: 'Home Repairs',
    ),
    ProviderServiceOption(
      id: 'cleaning',
      title: 'Cleaning',
      nearfixCategory: 'Cleaning',
    ),
    ProviderServiceOption(
      id: 'carpentry',
      title: 'Carpentry',
      nearfixCategory: 'Carpentry',
    ),
    ProviderServiceOption(
      id: 'painting',
      title: 'Painting',
      nearfixCategory: 'Painting',
    ),
  ];

  /// Nine primary specialization categories for ARAN Service Provider registration,
  /// aligned with NearFix Customer service categories in ChooseServiceScreen.
  static const List<ProviderServiceOption> specializationOptions = [
    ProviderServiceOption(
      id: 'electrical',
      title: 'Electrical',
      nearfixCategory: 'Electrical',
    ),
    ProviderServiceOption(
      id: 'plumbing',
      title: 'Plumbing',
      nearfixCategory: 'Plumbing',
    ),
    ProviderServiceOption(
      id: 'vehicle_service',
      title: 'Vehicle Service',
      nearfixCategory: 'Vehicle Service',
    ),
    ProviderServiceOption(
      id: 'ac_repair',
      title: 'AC Repair',
      nearfixCategory: 'AC Repair',
    ),
    ProviderServiceOption(
      id: 'painting',
      title: 'Painting',
      nearfixCategory: 'Painting',
    ),
    ProviderServiceOption(
      id: 'appliance_repair',
      title: 'Appliance Repair',
      nearfixCategory: 'Appliance Repair',
    ),
    ProviderServiceOption(
      id: 'cleaning_service',
      title: 'Cleaning Service',
      nearfixCategory: 'Cleaning Service',
    ),
    ProviderServiceOption(
      id: 'pest_control',
      title: 'Pest Control',
      nearfixCategory: 'Pest Control',
    ),
    ProviderServiceOption(
      id: 'locksmith',
      title: 'Locksmith',
      nearfixCategory: 'Locksmith',
    ),
  ];

  static const List<String> experienceRanges = [
    'Less than 1 year',
    '1–2 years',
    '3–4 years',
    '5–10 years',
    'More than 10 years',
  ];

  static const List<String> sriLankaDistricts = [
    'Ampara',
    'Anuradhapura',
    'Badulla',
    'Batticaloa',
    'Colombo',
    'Galle',
    'Gampaha',
    'Hambantota',
    'Jaffna',
    'Kalutara',
    'Kandy',
    'Kegalle',
    'Kilinochchi',
    'Kurunegala',
    'Mannar',
    'Matale',
    'Matara',
    'Monaragala',
    'Mullaitivu',
    'Nuwara Eliya',
    'Polonnaruwa',
    'Puttalam',
    'Ratnapura',
    'Trincomalee',
    'Vavuniya',
  ];
}

/// In-memory provider profile draft holding service details entered during onboarding.
///
/// Keeps provider profile data strictly separate from login credentials,
/// OTP challenge states, and private residential locations.
class ProviderProfileDraft {
  final Set<String> selectedServices;
  final String? experienceYears;
  final double? transportFee;
  final String? serviceArea;
  final String aboutYou;
  final RegistrationDraft? registrationDraft;

  const ProviderProfileDraft({
    this.selectedServices = const {},
    this.experienceYears,
    this.transportFee,
    this.serviceArea,
    this.aboutYou = '',
    this.registrationDraft,
  });

  bool get hasValidServices => selectedServices.isNotEmpty;

  bool get hasValidExperience =>
      experienceYears != null && experienceYears!.trim().isNotEmpty;

  bool get hasValidTransportFee =>
      transportFee != null && transportFee! >= 0.0 && !transportFee!.isNaN;

  bool get hasValidAboutYou {
    final trimmed = aboutYou.trim();
    return trimmed.isNotEmpty && trimmed.characters.length <= 300;
  }

  bool get isValid =>
      hasValidServices &&
      hasValidExperience &&
      hasValidTransportFee &&
      hasValidAboutYou;

  ProviderProfileDraft copyWith({
    Set<String>? selectedServices,
    String? experienceYears,
    double? transportFee,
    String? serviceArea,
    bool clearServiceArea = false,
    String? aboutYou,
    RegistrationDraft? registrationDraft,
  }) {
    return ProviderProfileDraft(
      selectedServices: selectedServices ?? this.selectedServices,
      experienceYears: experienceYears ?? this.experienceYears,
      transportFee: transportFee ?? this.transportFee,
      serviceArea: clearServiceArea ? null : (serviceArea ?? this.serviceArea),
      aboutYou: aboutYou ?? this.aboutYou,
      registrationDraft: registrationDraft ?? this.registrationDraft,
    );
  }

  Map<String, dynamic> toJson() => {
    'selectedServices': selectedServices.toList(),
    'experienceYears': experienceYears,
    'transportFee': transportFee,
    'serviceArea': serviceArea,
    'aboutYou': aboutYou,
    if (registrationDraft != null)
      'registration': registrationDraft!.sanitized().toString(),
  };

  @override
  String toString() {
    return 'ProviderProfileDraft(services: ${selectedServices.length}, experience: $experienceYears, transportFee: $transportFee, serviceArea: $serviceArea, aboutLen: ${aboutYou.length})';
  }
}
