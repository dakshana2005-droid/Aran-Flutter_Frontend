import 'package:flutter/material.dart';

import 'aran_logo.dart';

/// Legacy placeholder adapter now backed by the original official [AranLogo].
///
/// Retained for backwards compatibility across existing and pending screens.
class AranLogoPlaceholder extends StatelessWidget {
  final double size;
  final bool showBadge;

  const AranLogoPlaceholder({
    super.key,
    this.size = 80.0,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return AranLogo(height: size, fit: BoxFit.contain);
  }
}
