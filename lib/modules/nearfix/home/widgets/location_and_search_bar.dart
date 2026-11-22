import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';

/// Location selector chip and search bar matching NearFix target design (Image A):
/// - "Colombo 07, Sri Lanka" with orange pin and dropdown chevron
/// - Rounded white search field with "Search for a service...", search icon left, filter icon right
class LocationAndSearchBar extends StatelessWidget {
  const LocationAndSearchBar({
    super.key,
    this.onLocationTap,
    this.onSearchTap,
    this.onFilterTap,
  });

  final VoidCallback? onLocationTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Location selector row
          GestureDetector(
            onTap: onLocationTap,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.location_on_rounded,
                  color: AppTheme.primaryOrange,
                  size: 20,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Colombo 07, Sri Lanka',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.darkNavy,
                  size: 22,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Field
          GestureDetector(
            onTap: onSearchTap,
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: const Color(0xFFEDF2F7),
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: AppTheme.lightGrey,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Search for a service...',
                      style: TextStyle(
                        color: AppTheme.lightGrey,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: onFilterTap,
                    behavior: HitTestBehavior.opaque,
                    child: const Icon(
                      Icons.tune_rounded,
                      color: AppTheme.darkNavy,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
