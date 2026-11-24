import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';

/// Availability status for a safe zone shelter.
enum ShelterAvailability { available, limited }

/// Data model representing a shelter / safe zone.
class ShelterModel {
  /// Unique identifier
  final String id;

  /// Shelter name (e.g. "Vadamarachchi Hindu Girls’ College")
  final String name;

  /// Facility category (e.g. "Evacuation Center", "Relief Center", "Temporary Stay")
  final String category;

  /// Distance string (e.g. "30 km away")
  final String sampleDistance;

  /// Operational availability badge status
  final ShelterAvailability availability;

  /// Descriptive icon representing the facility type
  final IconData categoryIcon;

  /// Approximate geographic area name
  final String locationArea;

  /// Theme accent colour
  final Color themeColor;

  /// Optional path to photographic thumbnail asset
  final String? photoAsset;

  const ShelterModel({
    required this.id,
    required this.name,
    required this.category,
    required this.sampleDistance,
    required this.availability,
    required this.categoryIcon,
    required this.locationArea,
    this.themeColor = const Color(0xFF007D83),
    this.photoAsset,
  });

  bool get isAvailable => availability == ShelterAvailability.available;
  bool get isLimited => availability == ShelterAvailability.limited;

  String get availabilityText => isAvailable ? 'Available' : 'Limited';

  /// Default safe zone shelter records.
  static const List<ShelterModel> demoShelters = [
    ShelterModel(
      id: 'shelter_1',
      name: 'Vadamarachchi Hindu Girls’ College',
      category: 'Evacuation Center',
      sampleDistance: '30 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.apartment_rounded,
      locationArea: 'Vadamarachchi, Jaffna',
      themeColor: Color(0xFF007D83),
      photoAsset: RescueLinkAssets.shelterVadamarachchiCollege,
    ),
    ShelterModel(
      id: 'shelter_2',
      name: 'Vaddukoddai Hindu College',
      category: 'Relief Center',
      sampleDistance: '13 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.holiday_village_rounded,
      locationArea: 'Vaddukoddai, Jaffna',
      themeColor: Color(0xFF009F9F),
      photoAsset: RescueLinkAssets.shelterVaddukoddaiCollege,
    ),
    ShelterModel(
      id: 'shelter_3',
      name: 'St. Antony’s Church',
      category: 'Temporary Stay',
      sampleDistance: '10 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.church_rounded,
      locationArea: 'Jaffna',
      themeColor: Color(0xFF071B4D),
      photoAsset: RescueLinkAssets.shelterStAntonysChurch,
    ),
  ];
}
