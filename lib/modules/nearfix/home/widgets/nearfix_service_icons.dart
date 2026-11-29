import 'package:flutter/material.dart';

/// Reusable service icon mapping based on service identifiers, titles, or categories.
class NearFixServiceIcons {
  NearFixServiceIcons._();

  /// Resolves the specific IconData for a given service title or category name.
  static IconData getServiceIcon(String? serviceOrCategory) {
    if (serviceOrCategory == null || serviceOrCategory.trim().isEmpty) {
      return Icons.build_rounded;
    }

    final key = serviceOrCategory.toLowerCase();

    // 1. Washing Machine Repair — Washing machine icon
    if (key.contains('washing') ||
        key.contains('laundry') ||
        key.contains('washer') ||
        key.contains('appliance')) {
      return Icons.local_laundry_service_rounded;
    }

    // 2. Refrigerator Repair — Refrigerator icon
    if (key.contains('refrigerator') ||
        key.contains('fridge') ||
        key.contains('freezer')) {
      return Icons.kitchen_rounded;
    }

    // 3. Light Installation — Light bulb icon
    if (key.contains('light') ||
        key.contains('lamp') ||
        key.contains('bulb') ||
        key.contains('lighting') ||
        key.contains('fixture')) {
      return Icons.lightbulb_outline_rounded;
    }

    // 4. Tap Repair — Water tap or water drop icon
    if (key.contains('tap') ||
        key.contains('faucet') ||
        key.contains('water drop') ||
        key.contains('pipe leak') ||
        key.contains('leak repair') ||
        key.contains('water')) {
      return Icons.water_drop_rounded;
    }

    // 5. AC Service / AC Repair — Air conditioner icon
    if (key.contains('ac ') ||
        key.contains('ac repair') ||
        key.contains('ac service') ||
        key.startsWith('ac') ||
        key.contains('air condition') ||
        key.contains('cooling') ||
        key.contains('filter cleaning')) {
      return Icons.ac_unit_rounded;
    }

    // 6. Electrical Repair — Electrical icon
    if (key.contains('electr') ||
        key.contains('wiring') ||
        key.contains('circuit') ||
        key.contains('breaker') ||
        key.contains('power') ||
        key.contains('socket')) {
      return Icons.bolt_rounded;
    }

    // 7. Plumbing — Plumbing icon
    if (key.contains('plumb') ||
        key.contains('pipe') ||
        key.contains('drain') ||
        key.contains('sewer')) {
      return Icons.plumbing_rounded;
    }

    // 8. Painting / House Painting — Paint roller icon
    if (key.contains('paint') ||
        key.contains('roller') ||
        key.contains('wall color') ||
        key.contains('whitewash')) {
      return Icons.format_paint_rounded;
    }

    // 9. Cleaning — Cleaning icon
    if (key.contains('clean') ||
        key.contains('maid') ||
        key.contains('sofa') ||
        key.contains('carpet') ||
        key.contains('housekeeping')) {
      return Icons.cleaning_services_rounded;
    }

    // 10. Carpentry / Furniture Assembly — Hammer / furniture icon
    if (key.contains('furniture') ||
        key.contains('assembly') ||
        key.contains('chair') ||
        key.contains('table') ||
        key.contains('carpent') ||
        key.contains('wood') ||
        key.contains('door lock') ||
        key.contains('lock') ||
        key.contains('door') ||
        key.contains('timber') ||
        key.contains('handyman')) {
      return Icons.chair_rounded;
    }

    // 11. Garden Maintenance — Garden or plant icon
    if (key.contains('garden') ||
        key.contains('plant') ||
        key.contains('grass') ||
        key.contains('lawn') ||
        key.contains('yard') ||
        key.contains('landscap')) {
      return Icons.yard_rounded;
    }

    // Suitable fallback icon for unknown services
    return Icons.build_rounded;
  }
}
