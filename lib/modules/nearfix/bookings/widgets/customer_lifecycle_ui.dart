import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

class LifecyclePanel extends StatelessWidget {
  const LifecyclePanel({
    super.key,
    required this.child,
    this.tint = Colors.white,
  });

  final Widget child;
  final Color tint;

  @override
  Widget build(BuildContext context) => Material(
    color: tint,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFEDE8E2)),
    ),
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

class LifecycleHero extends StatelessWidget {
  const LifecycleHero({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.success = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool success;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CircleAvatar(
        radius: 34,
        backgroundColor: success
            ? const Color(0xFFECFDF5)
            : const Color(0xFFFFEDD5),
        child: Icon(
          icon,
          size: 32,
          color: success ? const Color(0xFF15803D) : AppTheme.primaryOrange,
        ),
      ),
      const SizedBox(height: 12),
      NearFixCustomerText(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppTheme.darkNavy,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 6),
      NearFixCustomerText(
        description,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF475569), height: 1.4),
      ),
    ],
  );
}

class LifecycleAction extends StatelessWidget {
  const LifecycleAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? const Color(0xFFB91C1C)
        : AppTheme.primaryOrange;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final text = NearFixCustomerText(label, textAlign: TextAlign.center);
    const typography = TextStyle(fontWeight: FontWeight.w800, fontSize: 15);
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 54),
            foregroundColor: color,
            side: BorderSide(color: onPressed == null ? Colors.black26 : color),
            shape: shape,
            textStyle: typography,
          ),
          child: text,
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: onPressed == null ? const Color(0xFFE2E8F0) : color,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: destructive || onPressed == null
                ? null
                : const LinearGradient(
                    colors: [AppTheme.primaryOrange, Color(0xFFF59E0B)],
                  ),
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 54),
              foregroundColor: Colors.white,
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              elevation: 0,
              shape: shape,
              textStyle: typography,
            ),
            onPressed: onPressed,
            child: text,
          ),
        ),
      ),
    );
  }
}
