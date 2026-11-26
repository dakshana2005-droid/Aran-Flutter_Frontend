import 'package:flutter/material.dart';

/// Available disaster categories for the Safety Guide.
enum DisasterType {
  flood('Flood', Icons.water_rounded, true),
  cyclone('Cyclone', Icons.cyclone_rounded, false),
  earthquake('Earthquake', Icons.landslide_rounded, false),
  fire('Fire', Icons.local_fire_department_rounded, false),
  landslide('Landslide', Icons.landscape_rounded, false);

  final String displayName;
  final IconData icon;
  final bool hasGuidance;

  const DisasterType(this.displayName, this.icon, this.hasGuidance);
}

/// The three temporal stages of disaster readiness.
enum SafetyStage {
  before('Before', Icons.hourglass_top_rounded),
  during('During', Icons.bolt_rounded),
  after('After', Icons.check_circle_outline_rounded);

  final String label;
  final IconData icon;

  const SafetyStage(this.label, this.icon);
}

/// Data model representing a single actionable safety instruction.
class SafetyInstruction {
  final String id;
  final String title;
  final String detail;
  final IconData icon;
  final SafetyStage stage;

  const SafetyInstruction({
    required this.id,
    required this.title,
    required this.detail,
    required this.icon,
    required this.stage,
  });

  /// Official verified flood safety instructions for Sri Lanka.
  static const List<SafetyInstruction> floodInstructions = [
    // Before Stage (G.png) - 4 instructions
    SafetyInstruction(
      id: 'flood_before_1',
      title: 'Prepare an emergency kit.',
      detail: 'Pack clean drinking water (3L per person per day), dry rations, first-aid essentials, a battery-powered radio, waterproof torches, power banks, and personal prescription medications for at least 5 days.',
      icon: Icons.medical_services_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'flood_before_2',
      title: 'Follow official flood alerts.',
      detail: 'Actively monitor advisories from the Disaster Management Centre (DMC Hotline 117), Department of Meteorology, and Department of Irrigation. Do not rely on unverified social media claims.',
      icon: Icons.notifications_active_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'flood_before_3',
      title: 'Store documents above floor level.',
      detail: 'Seal national ID cards, birth certificates, deeds, medical histories, and insurance papers in double-layered waterproof bags. Relocate them to upper levels or shelves above expected water height.',
      icon: Icons.folder_special_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'flood_before_4',
      title: 'Plan a route to higher ground.',
      detail: 'Map elevated paths that avoid swollen canals, low-lying culverts, and floodplains. Confirm the location of your nearest designated evacuation shelter and agree on a family meeting point.',
      icon: Icons.alt_route_rounded,
      stage: SafetyStage.before,
    ),

    // During Stage (H.png) - 3 instructions
    SafetyInstruction(
      id: 'flood_during_1',
      title: 'Move to higher ground if water is rising.',
      detail: 'Do not wait until water enters your home. Evacuate calmly to higher ground or upper storeys immediately. Ensure electrical main switches (MCB) and gas cylinders are shut off before moving.',
      icon: Icons.trending_up_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'flood_during_2',
      title: 'Follow official evacuation orders.',
      detail: 'When armed forces, police, or local Grama Niladhari officials issue an evacuation notice, leave immediately using designated safe corridors. Never delay evacuation to protect personal property.',
      icon: Icons.assignment_turned_in_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'flood_during_3',
      title: 'Never walk, swim, or drive through floodwater.',
      detail: 'Just 15 cm (6 inches) of rapidly moving water can knock an adult down, and 30 cm (1 foot) can float a vehicle. Floods conceal open drain holes, downed electrical cables, and sharp debris.',
      icon: Icons.no_transfer_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage (I.png) - 3 instructions
    SafetyInstruction(
      id: 'flood_after_1',
      title: 'Return only when officials say it’s safe.',
      detail: 'Wait for official clearance from local administrative and disaster authorities before entering flooded premises. Weakened foundations, damaged walls, and residual mud may pose collapse risks.',
      icon: Icons.home_work_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'flood_after_2',
      title: 'Stay away from fallen power lines.',
      detail: 'Report fallen power lines, leaning utility poles, or submerged transformers immediately to the Ceylon Electricity Board (1987) or local emergency services. Assume all downed wires are live.',
      icon: Icons.flash_off_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'flood_after_3',
      title: 'Drink only bottled or confirmed safe water.',
      detail: 'Floodwaters contaminate open wells and water pipelines. Boil all drinking and cooking water vigorously for at least 1 minute, or use sealed commercial bottled water until wells are disinfected.',
      icon: Icons.water_drop_rounded,
      stage: SafetyStage.after,
    ),
  ];

  /// Retrieves instructions for a specific disaster and stage.
  static List<SafetyInstruction> getInstructions(
    DisasterType disaster,
    SafetyStage stage,
  ) {
    if (disaster != DisasterType.flood) {
      return const [];
    }
    return floodInstructions.where((item) => item.stage == stage).toList();
  }
}
