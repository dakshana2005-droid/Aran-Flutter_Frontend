import 'package:flutter/material.dart';

/// Available disaster categories for the Safety Guide.
enum DisasterType {
  flood('Flood', Icons.flood_rounded, true),
  cyclone('Cyclone', Icons.cyclone_rounded, true),
  earthquake('Earthquake', Icons.show_chart_rounded, true),
  fire('Fire', Icons.local_fire_department_rounded, true),
  landslide('Landslide', Icons.landslide_rounded, true);

  final String displayName;
  final IconData icon;
  final bool hasGuidance;

  const DisasterType(this.displayName, this.icon, this.hasGuidance);
}

/// The three temporal stages of disaster readiness.
enum SafetyStage {
  before('Before', Icons.event_available_rounded),
  during('During', Icons.directions_run_rounded),
  after('After', Icons.verified_user_outlined);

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

  /// General hazard references reviewed; local thresholds and contact details
  /// still require confirmation from the relevant Sri Lankan authorities.
  static const Map<DisasterType, List<String>> sourceReferences = {
    DisasterType.flood: [
      'https://www.ready.gov/floods',
      'https://www.cdc.gov/water-emergency/about/index.html',
      'https://www.dmc.gov.lk/',
    ],
    DisasterType.cyclone: [
      'https://www.ready.gov/hurricanes',
      'https://www.dmc.gov.lk/',
    ],
    DisasterType.earthquake: ['https://www.ready.gov/earthquakes'],
    DisasterType.fire: [
      'https://www.ready.gov/home-fires',
      'https://www.usfa.fema.gov/prevention/home-fires/',
    ],
    DisasterType.landslide: [
      'https://www.ready.gov/landslides-debris-flow',
      'https://nbri.gov.lk/index.php?option=com_content&view=article&id=747&lang=en',
    ],
  };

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
      icon: Icons.campaign_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'flood_before_3',
      title: 'Store documents above floor level.',
      detail: 'Seal national ID cards, birth certificates, deeds, medical histories, and insurance papers in double-layered waterproof bags. Relocate them to upper levels or shelves above expected water height.',
      icon: Icons.article_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'flood_before_4',
      title: 'Plan a route to higher ground.',
      detail: 'Map elevated paths that avoid swollen canals, low-lying culverts, and floodplains. Confirm the location of your nearest designated evacuation shelter and agree on a family meeting point.',
      icon: Icons.place_rounded,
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
      icon: Icons.campaign_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'flood_during_3',
      title: 'Never walk, swim, or drive through floodwater.',
      detail: 'Just 15 cm (6 inches) of rapidly moving water can knock an adult down, and 30 cm (1 foot) can float a vehicle. Floods conceal open drain holes, downed electrical cables, and sharp debris.',
      icon: Icons.not_interested_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage (I.png) - 3 instructions
    SafetyInstruction(
      id: 'flood_after_1',
      title: 'Return only when officials say it’s safe.',
      detail: 'Wait for official clearance from local administrative and disaster authorities before entering flooded premises. Weakened foundations, damaged walls, and residual mud may pose collapse risks.',
      icon: Icons.check_box_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'flood_after_2',
      title: 'Stay away from fallen power lines.',
      detail: 'Report fallen power lines, leaning utility poles, or submerged transformers immediately to the Ceylon Electricity Board (1987) or local emergency services. Assume all downed wires are live.',
      icon: Icons.bolt_rounded,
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

  /// General preparedness cyclone safety instructions.
  static const List<SafetyInstruction> cycloneInstructions = [
    // Before Stage - 4 instructions
    SafetyInstruction(
      id: 'cyclone_before_1',
      title: 'Prepare an emergency kit.',
      detail: 'Pack clean drinking water, non-perishable dry food, first-aid essentials, a battery-powered radio, waterproof torches, power banks, and personal prescription medications for at least 5 days.',
      icon: Icons.medical_services_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'cyclone_before_2',
      title: 'Follow official cyclone warnings.',
      detail: 'Actively monitor advisories from meteorological authorities and disaster management teams for cyclone paths, wind intensity, and coastal storm surge warnings.',
      icon: Icons.campaign_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'cyclone_before_3',
      title: 'Secure loose outdoor objects and protect windows.',
      detail: 'Bring outdoor furniture, tools, and loose metal sheets indoors or tie them down firmly. Secure roofing structures and board up or tape windows to prevent damage from flying debris.',
      icon: Icons.home_repair_service_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'cyclone_before_4',
      title: 'Plan your evacuation route and safe shelter.',
      detail: 'Identify your nearest designated public cyclone shelter or reinforced concrete building. Map elevated evacuation corridors and agree on a family emergency meeting point.',
      icon: Icons.place_rounded,
      stage: SafetyStage.before,
    ),

    // During Stage - 3 instructions
    SafetyInstruction(
      id: 'cyclone_during_1',
      title: 'Stay indoors and away from windows.',
      detail: 'Remain in the strongest interior room of your home or shelter, away from glass doors and windows. Beware of the calm storm eye: destructive winds will suddenly resume from the opposite direction.',
      icon: Icons.door_front_door_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'cyclone_during_2',
      title: 'Follow official emergency and evacuation instructions.',
      detail: 'When emergency responders or local authorities issue an evacuation order, move immediately along designated safe corridors while avoiding unnecessary travel during dangerous gale-force winds.',
      icon: Icons.campaign_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'cyclone_during_3',
      title: 'Avoid flooded roads, coastal areas and fallen wires.',
      detail: 'Stay completely away from coastlines and storm surge zones. Never drive through flooded roadways or touch snapped utility cables and downed power lines.',
      icon: Icons.not_interested_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage - 3 instructions
    SafetyInstruction(
      id: 'cyclone_after_1',
      title: 'Wait for official confirmation before returning.',
      detail: 'Do not return to evacuated areas until disaster management and municipal authorities declare that the cyclone danger has passed and public corridors are safe.',
      icon: Icons.check_box_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'cyclone_after_2',
      title: 'Stay away from fallen power lines and damaged buildings.',
      detail: 'Report fallen power lines, leaning utility poles, or gas leaks immediately to authorities. Do not enter damaged or structurally compromised buildings until inspected.',
      icon: Icons.bolt_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'cyclone_after_3',
      title: 'Avoid floodwater and use confirmed safe drinking water.',
      detail: 'Floodwater carries dangerous contaminants and debris. Boil all drinking and cooking water vigorously or consume verified bottled water until water lines are tested and declared safe.',
      icon: Icons.water_drop_rounded,
      stage: SafetyStage.after,
    ),
  ];

  /// Earthquake preparedness and response instructions.
  static const List<SafetyInstruction> earthquakeInstructions = [
    // Before Stage - 4 instructions
    SafetyInstruction(
      id: 'earthquake_before_1',
      title: 'Prepare an emergency supply kit.',
      detail: 'Store non-perishable food, clean drinking water, first aid essentials, battery-powered torches, portable power banks, and copies of important family documents in an easily accessible grab bag.',
      icon: Icons.medical_services_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'earthquake_before_2',
      title: 'Secure heavy furniture and loose objects.',
      detail: 'Anchor bookcases, cupboards, heavy electronics, and appliances firmly to walls. Place heavy items on lower shelves and secure overhead lights, ceiling fans, and hanging pictures.',
      icon: Icons.home_repair_service_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'earthquake_before_3',
      title: 'Identify safe places to take cover.',
      detail: 'Locate sturdy desks, strong tables, and interior load-bearing walls in every room. Keep away from exterior walls, large glass windows, and heavy unanchored furniture.',
      icon: Icons.shield_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'earthquake_before_4',
      title: 'Create a family emergency communication plan.',
      detail: 'Agree on an out-of-town emergency contact, memorize key phone numbers, and designate safe open outdoor meeting locations in case family members are separated during the quake.',
      icon: Icons.contact_phone_rounded,
      stage: SafetyStage.before,
    ),

    // During Stage - 3 instructions
    SafetyInstruction(
      id: 'earthquake_during_1',
      title: 'Drop, Cover and Hold On.',
      detail: 'Drop onto your hands and knees. Cover your head and neck under a sturdy table or desk. Hold on firmly to your shelter until all shaking completely ceases.',
      icon: Icons.security_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'earthquake_during_2',
      title: 'Stay away from windows and falling objects.',
      detail: 'Keep clear of glass windows, mirrors, suspended light fittings, and tall shelving units that can shatter or topple during intense ground shaking.',
      icon: Icons.warning_amber_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'earthquake_during_3',
      title: 'Stay inside until shaking stops if you are indoors.',
      detail: 'Do not rush outside or into crowded stairwells while tremor motion continues. Falling exterior masonry, roof tiles, and glass pose major hazards near building exits.',
      icon: Icons.door_front_door_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage - 3 instructions
    SafetyInstruction(
      id: 'earthquake_after_1',
      title: 'Check for injuries and immediate dangers.',
      detail: 'Administer first aid to injured persons without moving severely injured victims unless in danger. Inspect gas valves, electrical circuits, and water lines for leaks or fractures.',
      icon: Icons.healing_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'earthquake_after_2',
      title: 'Expect aftershocks and stay alert.',
      detail: 'Secondary tremors frequently follow the initial earthquake. Be prepared to Drop, Cover and Hold On when aftershocks strike weakened buildings.',
      icon: Icons.notifications_active_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'earthquake_after_3',
      title: 'Avoid damaged buildings and follow official instructions.',
      detail: 'Stay well away from cracked masonry structures and downed power lines. Follow announcements from the Disaster Management Centre and local emergency services.',
      icon: Icons.campaign_rounded,
      stage: SafetyStage.after,
    ),
  ];

  /// Fire prevention and safety instructions.
  static const List<SafetyInstruction> fireInstructions = [
    // Before Stage - 4 instructions
    SafetyInstruction(
      id: 'fire_before_1',
      title: 'Install and check smoke alarms.',
      detail: 'Fit smoke detectors on every floor and near sleeping areas. Test alarm batteries monthly and clean detectors periodically to prevent false alarms and ensure readiness.',
      icon: Icons.notifications_active_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'fire_before_2',
      title: 'Prepare a family fire escape plan.',
      detail: 'Identify at least two clear escape routes from each room in your home. Practice escape drills with all household members and establish an outside assembly point.',
      icon: Icons.alt_route_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'fire_before_3',
      title: 'Keep flammable materials away from heat.',
      detail: 'Store matches, lighters, cooking gas cylinders, petrol, and solvents safely away from stoves, open flames, and electrical heaters. Never overload power sockets.',
      icon: Icons.local_fire_department_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'fire_before_4',
      title: 'Identify safe exits and emergency contacts.',
      detail: 'Ensure security window grilles and exit doors can be unlocked quickly from the inside. Post fire emergency numbers (110 / 119) visibly near home exits.',
      icon: Icons.contact_phone_rounded,
      stage: SafetyStage.before,
    ),

    // During Stage - 3 instructions
    SafetyInstruction(
      id: 'fire_during_1',
      title: 'Evacuate immediately using a safe exit.',
      detail: 'Leave the premises immediately without pausing to gather personal possessions. Feel doors with the back of your hand before opening—if hot, take an alternate route.',
      icon: Icons.directions_run_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'fire_during_2',
      title: 'Stay low if you must move through smoke.',
      detail: 'Smoke and lethal toxic gases rise rapidly toward ceilings. Crawl on your hands and knees where cleaner air stays near floor level, covering your face with a damp cloth.',
      icon: Icons.airline_seat_recline_extra_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'fire_during_3',
      title: 'Avoid elevators and call emergency services when safe.',
      detail: 'Never take lifts during a fire as power outages can trap you inside elevator shafts. Use stairs and dial emergency fire services once safely outside.',
      icon: Icons.phone_in_talk_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage - 3 instructions
    SafetyInstruction(
      id: 'fire_after_1',
      title: 'Do not re-enter until authorities say it is safe.',
      detail: 'Wait for fire brigade officials to declare the structure secure and fully extinguished before entering. Hidden hot spots can flare up and weakened ceilings can collapse.',
      icon: Icons.check_box_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'fire_after_2',
      title: 'Stay away from damaged or unstable areas.',
      detail: 'Keep clear of charred roof trusses, sagging floors, and waterlogged ceilings. Do not connect electrical wiring or gas connections until inspected by licensed technicians.',
      icon: Icons.warning_amber_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'fire_after_3',
      title: 'Seek medical attention for burns or smoke exposure.',
      detail: 'Cool burn areas immediately with clean running water (never ice or butter) and attend a medical clinic. Smoke inhalation damage can progress hours after exposure.',
      icon: Icons.medical_services_rounded,
      stage: SafetyStage.after,
    ),
  ];

  /// Landslide safety and slope readiness instructions.
  static const List<SafetyInstruction> landslideInstructions = [
    // Before Stage - 4 instructions
    SafetyInstruction(
      id: 'landslide_before_1',
      title: 'Learn the landslide risks in your area.',
      detail: 'Check National Building Research Organisation (NBRO) slope hazard classifications and landslide susceptibility maps for your hill country district or hillside location.',
      icon: Icons.landscape_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'landslide_before_2',
      title: 'Watch for cracks and unusual ground movement.',
      detail: 'Inspect slopes, building foundations, and retaining walls for new surface cracks, tilted trees, leaning utility poles, or sudden muddy springs bursting from slopes.',
      icon: Icons.visibility_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'landslide_before_3',
      title: 'Prepare an emergency kit and evacuation plan.',
      detail: 'Keep emergency supplies, dry provisions, torches, first aid, and essential documents packed in a grab bag. Map elevated evacuation routes away from steep gullies.',
      icon: Icons.medical_services_rounded,
      stage: SafetyStage.before,
    ),
    SafetyInstruction(
      id: 'landslide_before_4',
      title: 'Follow official heavy-rainfall and landslide warnings.',
      detail: 'Heed NBRO early warning bulletins (Yellow Watch, Amber Alert, Red Evacuation). If rainfall exceeds 100mm within 24 hours in hilly areas, prepare for immediate relocation.',
      icon: Icons.campaign_rounded,
      stage: SafetyStage.before,
    ),

    // During Stage - 3 instructions
    SafetyInstruction(
      id: 'landslide_during_1',
      title: 'Move away from the landslide path immediately if safe.',
      detail: 'If you hear rumbling earth, cracking trees, or see sudden mud flows, run across the slope perpendicular to the slide path toward stable, elevated ground.',
      icon: Icons.directions_run_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'landslide_during_2',
      title: 'Avoid unstable slopes and blocked roads.',
      detail: 'Do not travel on mountain cut passes or drive across mud-covered road sections. Retaining walls and undermined embankments can collapse without warning.',
      icon: Icons.not_interested_rounded,
      stage: SafetyStage.during,
    ),
    SafetyInstruction(
      id: 'landslide_during_3',
      title: 'Follow official evacuation instructions.',
      detail: 'Evacuate immediately when Grama Niladhari or NBRO field teams issue relocation notices. Do not delay evacuation to protect household goods or livestock.',
      icon: Icons.campaign_rounded,
      stage: SafetyStage.during,
    ),

    // After Stage - 3 instructions
    SafetyInstruction(
      id: 'landslide_after_1',
      title: 'Stay away from the affected area.',
      detail: 'Keep clear of the landslide zone and slope crests. Initial failures destabilize surrounding soil mass, triggering secondary slides during subsequent rains.',
      icon: Icons.dangerous_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'landslide_after_2',
      title: 'Watch for further landslides and flooding.',
      detail: 'Landslide debris often blocks mountain streams and culverts, creating temporary dams that can suddenly burst and cause severe flash floods downstream.',
      icon: Icons.water_rounded,
      stage: SafetyStage.after,
    ),
    SafetyInstruction(
      id: 'landslide_after_3',
      title: 'Return only when authorities confirm it is safe.',
      detail: 'Do not reoccupy hillside dwellings until NBRO geotechnical engineers survey slope stability and declare the surrounding terrain safe for habitation.',
      icon: Icons.check_box_rounded,
      stage: SafetyStage.after,
    ),
  ];

  /// Retrieves instructions for a specific disaster and stage.
  static List<SafetyInstruction> getInstructions(
    DisasterType disaster,
    SafetyStage stage,
  ) {
    switch (disaster) {
      case DisasterType.flood:
        return floodInstructions.where((item) => item.stage == stage).toList();
      case DisasterType.cyclone:
        return cycloneInstructions
            .where((item) => item.stage == stage)
            .toList();
      case DisasterType.earthquake:
        return earthquakeInstructions
            .where((item) => item.stage == stage)
            .toList();
      case DisasterType.fire:
        return fireInstructions.where((item) => item.stage == stage).toList();
      case DisasterType.landslide:
        return landslideInstructions
            .where((item) => item.stage == stage)
            .toList();
    }
  }
}
