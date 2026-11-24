/// Local asset constants for NearFix Provider Dashboard
class NearFixAssets {
  NearFixAssets._();

  /// Clean cropped brand logo for NearFix
  static const String logo = 'assets/images/nearfix/nearfix_logo.png';

  /// Crossed screwdriver and wrench brand icon for NearFix
  static const String toolsLogo =
      'assets/images/nearfix/nearfix_tools_logo.png';

  /// 3D service illustration: shiny silver tap with blue droplet
  static const String serviceTapRepair3D =
      'assets/images/nearfix/service_tap_repair_3d.png';

  /// Legacy alias for Tap Repair illustration, now pointing to the 3D asset.
  static const String serviceTapRepair = serviceTapRepair3D;

  /// 3D service illustration: dark ceiling lamp with brass mount and warm yellow glow
  static const String serviceLightInstallation3D =
      'assets/images/nearfix/service_light_installation_3d.png';

  /// 3D service illustration: white split AC unit with soft blue airflow
  static const String serviceAcService3D =
      'assets/images/nearfix/service_ac_service_3d.png';

  /// Legacy alias for AC Service illustration, now pointing to the 3D asset.
  static const String serviceAcService = serviceAcService3D;

  /// Service illustration: washing machine / appliance repair
  static const String serviceApplianceRepair =
      'assets/images/nearfix/action_appliance.jpg';

  /// Service illustration: door lock repair / locksmith
  static const String serviceLockRepair =
      'assets/images/nearfix/action_locksmith.jpg';

  /// High-resolution circular provider portrait (Rahul Kumar)
  static const String providerAvatar =
      'assets/images/nearfix/provider_avatar.png';

  /// Resolves the 3D service illustration asset path based on service identifier, title, or category.
  static String get3DServiceAsset(String serviceIdentifier) {
    final key = serviceIdentifier.toLowerCase();
    if (key.contains('tap') || key.contains('plumb')) {
      return serviceTapRepair3D;
    } else if (key.contains('light') || key.contains('electr')) {
      return serviceLightInstallation3D;
    } else if (key.contains('ac') || key.contains('air')) {
      return serviceAcService3D;
    } else if (key.contains('wash') || key.contains('appliance')) {
      return serviceApplianceRepair;
    } else if (key.contains('lock') || key.contains('door')) {
      return serviceLockRepair;
    }
    return serviceTapRepair3D;
  }
}

