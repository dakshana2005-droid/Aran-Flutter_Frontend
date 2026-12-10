import 'dart:typed_data';
import 'package:flutter/foundation.dart';

/// Profile roles available during ARAN user registration.
enum RegistrationRole {
  customer,
  serviceProvider;

  String get id {
    switch (this) {
      case RegistrationRole.customer:
        return 'customer';
      case RegistrationRole.serviceProvider:
        return 'service_provider';
    }
  }

  String get displayName {
    switch (this) {
      case RegistrationRole.customer:
        return 'Customer';
      case RegistrationRole.serviceProvider:
        return 'Service Provider';
    }
  }

  static RegistrationRole? fromId(String? id) {
    if (id == null) return null;
    final normalized = id.toLowerCase().replaceAll(RegExp(r'[\s\-_]'), '');
    if (normalized == 'customer') return RegistrationRole.customer;
    if (normalized == 'serviceprovider' || normalized == 'provider') {
      return RegistrationRole.serviceProvider;
    }
    return null;
  }
}

/// In-memory registration draft holding user-entered details across
/// the registration steps (Details -> Verify).
///
/// Plain in-memory model that is never serialized to persistent storage,
/// browser local storage, or exposed in URL query parameters.
/// Sensitive identity photos (NIC) are kept in memory only and excluded from toString().
class RegistrationDraft {
  final String fullName;
  final String phoneNumber;
  final String? email;
  final String password;
  final bool agreedToTerms;
  final String? selectedRole;

  // Provider-specific registration fields
  final Set<String> selectedServices;
  final String? experienceYears;
  final String? serviceArea;
  final String? aboutYou;

  // In-memory NIC verification photos (sensitive personal data)
  final Uint8List? nicFrontPhoto;
  final Uint8List? nicBackPhoto;

  const RegistrationDraft({
    required this.fullName,
    required this.phoneNumber,
    this.email,
    required this.password,
    required this.agreedToTerms,
    this.selectedRole,
    this.selectedServices = const {},
    this.experienceYears,
    this.serviceArea,
    this.aboutYou,
    this.nicFrontPhoto,
    this.nicBackPhoto,
  });

  /// Strongly typed profile role parsed from [selectedRole].
  RegistrationRole? get role => RegistrationRole.fromId(selectedRole);

  bool get hasValidNicPhotos =>
      nicFrontPhoto != null &&
      nicFrontPhoto!.isNotEmpty &&
      nicBackPhoto != null &&
      nicBackPhoto!.isNotEmpty;

  RegistrationDraft copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? password,
    bool? agreedToTerms,
    String? selectedRole,
    RegistrationRole? role,
    Set<String>? selectedServices,
    String? experienceYears,
    String? serviceArea,
    bool clearServiceArea = false,
    String? aboutYou,
    Uint8List? nicFrontPhoto,
    Uint8List? nicBackPhoto,
    bool clearNicPhotos = false,
  }) {
    return RegistrationDraft(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      password: password ?? this.password,
      agreedToTerms: agreedToTerms ?? this.agreedToTerms,
      selectedRole:
          role != null ? role.id : (selectedRole ?? this.selectedRole),
      selectedServices: selectedServices ?? this.selectedServices,
      experienceYears: experienceYears ?? this.experienceYears,
      serviceArea: clearServiceArea ? null : (serviceArea ?? this.serviceArea),
      aboutYou: aboutYou ?? this.aboutYou,
      nicFrontPhoto: clearNicPhotos ? null : (nicFrontPhoto ?? this.nicFrontPhoto),
      nicBackPhoto: clearNicPhotos ? null : (nicBackPhoto ?? this.nicBackPhoto),
    );
  }

  /// Returns a sanitized copy of this draft with sensitive credentials and NIC cleared.
  RegistrationDraft sanitized() {
    return RegistrationDraft(
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      password: '',
      agreedToTerms: agreedToTerms,
      selectedRole: selectedRole,
      selectedServices: selectedServices,
      experienceYears: experienceYears,
      serviceArea: serviceArea,
      aboutYou: aboutYou,
      nicFrontPhoto: null,
      nicBackPhoto: null,
    );
  }

  @override
  String toString() {
    final hasFront = nicFrontPhoto != null && nicFrontPhoto!.isNotEmpty;
    final hasBack = nicBackPhoto != null && nicBackPhoto!.isNotEmpty;
    return 'RegistrationDraft(fullName: $fullName, phoneNumber: $phoneNumber, email: $email, agreedToTerms: $agreedToTerms, selectedRole: $selectedRole, services: ${selectedServices.length}, experience: $experienceYears, nicFront: $hasFront, nicBack: $hasBack, password: [PROTECTED])';
  }
}
