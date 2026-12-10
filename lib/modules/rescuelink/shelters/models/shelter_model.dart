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

  /// Facility category (e.g. "Temporary Stay", "Relief Center", "Evacuation Center")
  final String category;

  /// Numeric reference distance in kilometers for sorting (nearest first)
  final double distanceKm;

  /// Distance string (e.g. "10 km away")
  final String sampleDistance;

  /// Operational availability badge status
  final ShelterAvailability availability;

  /// Descriptive icon representing the facility type
  final IconData categoryIcon;

  /// Approximate geographic area name
  final String locationArea;

  final double? latitude;
  final double? longitude;
  final String? contactName;
  final String? contactPhone;

  /// Theme accent colour
  final Color themeColor;

  /// Optional path to photographic thumbnail asset
  final String? photoAsset;

  /// Whether the photo is a verified photograph of the exact building
  final bool isVerifiedPhoto;

  /// Descriptive attribution for the photo (e.g. verified vs representative)
  final String photoDescription;

  const ShelterModel({
    required this.id,
    required this.name,
    required this.category,
    required this.distanceKm,
    required this.sampleDistance,
    required this.availability,
    required this.categoryIcon,
    required this.locationArea,
    this.latitude,
    this.longitude,
    this.contactName,
    this.contactPhone,
    this.themeColor = const Color(0xFF007D83),
    this.photoAsset,
    this.isVerifiedPhoto = false,
    this.photoDescription = '',
  });

  bool get isAvailable => availability == ShelterAvailability.available;
  bool get isLimited => availability == ShelterAvailability.limited;

  String get availabilityText => isAvailable ? 'Available' : 'Limited';

  /// Default safe zone shelter records sorted in ascending distance order:
  /// 1. St. Antony’s Church (10 km)
  /// 2. Vaddukoddai Hindu College (13 km)
  /// 3. Vadamarachchi Hindu Girls’ College (30 km)
  static const List<ShelterModel> demoShelters = [
    ShelterModel(
      id: 'shelter_1',
      name: 'St. Antony’s Church',
      category: 'Temporary Stay',
      distanceKm: 10.0,
      sampleDistance: '10 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.church_rounded,
      locationArea: 'Jaffna',
      latitude: 9.6615,
      longitude: 80.0255,
      themeColor: Color(0xFF071B4D),
      photoAsset: RescueLinkAssets.shelterStAntonysChurch,
      isVerifiedPhoto: false,
      photoDescription: 'Representative church building imagery',
    ),
    ShelterModel(
      id: 'shelter_2',
      name: 'Vaddukoddai Hindu College',
      category: 'Relief Center',
      distanceKm: 13.0,
      sampleDistance: '13 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.holiday_village_rounded,
      locationArea: 'Vaddukoddai, Jaffna',
      latitude: 9.7333,
      longitude: 79.9667,
      themeColor: Color(0xFF009F9F),
      photoAsset: RescueLinkAssets.shelterVaddukoddaiCollege,
      isVerifiedPhoto: false,
      photoDescription: 'Representative college building imagery',
    ),
    ShelterModel(
      id: 'shelter_3',
      name: 'Vadamarachchi Hindu Girls’ College',
      category: 'Evacuation Center',
      distanceKm: 30.0,
      sampleDistance: '30 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.apartment_rounded,
      locationArea: 'Vadamarachchi, Jaffna',
      latitude: 9.8000,
      longitude: 80.1500,
      themeColor: Color(0xFF007D83),
      photoAsset: RescueLinkAssets.shelterVadamarachchiCollege,
      isVerifiedPhoto: true,
      photoDescription: 'Verified location photograph',
    ),
  ];
}
