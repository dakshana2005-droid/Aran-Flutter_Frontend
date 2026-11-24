import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';
import '../repositories/provider_repository.dart';

/// Reusable provider avatar component supporting:
/// - Photo portrait from local assets
/// - Clean initials avatar fallback when no photo exists or photo fails to load
/// - Consistent circular crop and NearFix orange ring
class NearFixProviderAvatar extends StatelessWidget {
  const NearFixProviderAvatar({
    super.key,
    required this.providerId,
    required this.providerName,
    this.avatarAsset,
    this.size = 52.0,
    this.borderWidth = 1.8,
    this.borderColor = AppTheme.primaryOrange,
    this.backgroundColor,
  });

  final String providerId;
  final String providerName;
  final String? avatarAsset;
  final double size;
  final double borderWidth;
  final Color borderColor;
  final Color? backgroundColor;

  /// Deterministic palette for clean initials avatars.
  static const List<Color> _palette = [
    Color(0xFF0F172A), // Slate 900
    Color(0xFF1E3A8A), // Blue 900
    Color(0xFF312E81), // Indigo 900
    Color(0xFF134E4A), // Teal 900
    Color(0xFF701A75), // Fuchsia 900
    Color(0xFF7C2D12), // Amber/Rust 900
    Color(0xFF14532D), // Emerald 900
  ];

  /// Extracts 1-2 letter initials from [name].
  static String extractInitials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'P';
    final parts =
        clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) {
      return parts[0].substring(0, math.min(2, parts[0].length)).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  /// Deterministic background color based on [id].
  Color _getBackgroundColor(String id) {
    if (backgroundColor != null) return backgroundColor!;
    final sum = id.codeUnits.fold<int>(0, (prev, elem) => prev + elem);
    return _palette[sum % _palette.length];
  }

  String get _effectiveAsset {
    if (avatarAsset != null && avatarAsset!.trim().isNotEmpty) {
      return avatarAsset!.trim();
    }
    return ProviderRepository.getAvatarAsset(providerId).trim();
  }

  Widget _buildInitials(BuildContext context) {
    final initials = extractInitials(providerName);
    return Container(
      width: size,
      height: size,
      color: _getBackgroundColor(providerId),
      child: Center(
        child: Text(
          initials,
          key: ValueKey('provider_initials_${providerId}_$initials'),
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asset = _effectiveAsset;
    final hasAsset = asset.isNotEmpty;

    return Container(
      key: ValueKey('provider_avatar_$providerId'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: borderWidth,
        ),
      ),
      child: ClipOval(
        child: hasAsset
            ? Image.asset(
                asset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildInitials(context),
              )
            : _buildInitials(context),
      ),
    );
  }
}
