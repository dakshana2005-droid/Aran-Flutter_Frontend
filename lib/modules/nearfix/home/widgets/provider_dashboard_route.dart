import 'package:flutter/material.dart';

/// Remembers the route the NearFix Provider Dashboard is shown in, so the
/// bottom-nav "Home" tab returns to the dashboard instead of the ARAN home
/// (the first route, which has the SOS button).
class ProviderDashboardRoute {
  ProviderDashboardRoute._();

  static Route<dynamic>? current;

  /// Pops back to the Provider Dashboard (or to the first route if the
  /// dashboard is not in the stack).
  static void popTo(BuildContext context) {
    final target = current;
    Navigator.of(context).popUntil(
      (route) =>
          (target != null && identical(route, target)) || route.isFirst,
    );
  }
}
