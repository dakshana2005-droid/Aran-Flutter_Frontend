import 'package:flutter/material.dart';

/// Availability status for a safe zone shelter.
enum ShelterAvailability { available, limited }

/// Data model representing a shelter / safe zone.
///
/// NOTE: In accordance with project safety rules, the default records are
/// sample records derived from design reference E.png and do NOT represent
/// verified operational shelters.
class ShelterModel {
  /// Unique identifier
  final String id;

  /// Shelter name (e.g. "Kottawa Central School")
  final String name;

  /// Facility category (e.g. "Evacuation Center", "Relief Center", "Temporary Stay")
  final String category;

  /// Sample distance string from the design reference (e.g. "1.2 km away")
  final String sampleDistance;

  /// Operational availability badge status
  final ShelterAvailability availability;

  /// Descriptive icon representing the facility type
  final IconData categoryIcon;

  /// Approximate geographic area name
  final String locationArea;

  /// Theme accent colour
  final Color themeColor;

  const ShelterModel({
    required this.id,
    required this.name,
    required this.category,
    required this.sampleDistance,
    required this.availability,
    required this.categoryIcon,
    required this.locationArea,
    this.themeColor = const Color(0xFF007D83),
  });

  bool get isAvailable => availability == ShelterAvailability.available;

  String get availabilityText => isAvailable ? 'Available' : 'Limited';

  /// Reference demo records matching design reference E.png.
  /// Clearly labeled in the UI as demo sample data.
  static const List<ShelterModel> demoShelters = [
    ShelterModel(
      id: 'shelter_1',
      name: 'Kottawa Central School',
      category: 'Evacuation Center',
      sampleDistance: '1.2 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.apartment_rounded,
      locationArea: 'Kottawa',
      themeColor: Color(0xFF007D83),
    ),
    ShelterModel(
      id: 'shelter_2',
      name: 'Bokundara Relief Center',
      category: 'Relief Center',
      sampleDistance: '2.8 km away',
      availability: ShelterAvailability.limited,
      categoryIcon: Icons.holiday_village_rounded,
      locationArea: 'Bokundara',
      themeColor: Color(0xFF009F9F),
    ),
    ShelterModel(
      id: 'shelter_3',
      name: 'Homagama Community Hall',
      category: 'Temporary Stay',
      sampleDistance: '3.6 km away',
      availability: ShelterAvailability.available,
      categoryIcon: Icons.single_bed_rounded,
      locationArea: 'Homagama',
      themeColor: Color(0xFF071B4D),
    ),
  ];
}
