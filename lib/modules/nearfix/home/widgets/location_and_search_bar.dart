import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

/// Location selector chip and search bar matching NearFix target design (Image A):
/// - "Colombo 07, Sri Lanka" with orange pin and dropdown chevron
/// - Rounded white search field with "Search for a service...", search icon left, filter icon right
class LocationAndSearchBar extends StatelessWidget {
  const LocationAndSearchBar({
    super.key,
    this.locationLabel = 'Colombo 07, Sri Lanka',
    this.onLocationTap,
    this.onSearchTap,
    this.onFilterTap,
    this.searchController,
    this.searchFocusNode,
    this.searchQuery = '',
    this.onSearchChanged,
    this.onClearSearch,
  });

  final String locationLabel;
  final VoidCallback? onLocationTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onFilterTap;
  final TextEditingController? searchController;
  final FocusNode? searchFocusNode;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;

  @override
  Widget build(BuildContext context) {
    final isSearchFocused = searchFocusNode?.hasFocus ?? false;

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
              children: [
                Icon(
                  Icons.location_on_rounded,
                  color: AppTheme.primaryOrange,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    key: const ValueKey('home_location_text'),
                    locationLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  key: const ValueKey('home_location_arrow'),
                  Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.darkNavy,
                  size: 22,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Field
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: isSearchFocused
                    ? AppTheme.primaryOrange.withValues(alpha: 0.65)
                    : const Color(0xFFEDF2F7),
                width: isSearchFocused ? 1.4 : 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              key: const ValueKey('home_service_search_field'),
              controller: searchController,
              focusNode: searchFocusNode,
              onChanged: onSearchChanged,
              onTap: onSearchTap,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: context.customerLabel('Search for a service...'),
                hintStyle: const TextStyle(
                  color: AppTheme.lightGrey,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.lightGrey,
                  size: 24,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 42,
                  minHeight: 42,
                ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 42,
                  minHeight: 42,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        key: const ValueKey('home_search_clear_button'),
                        tooltip: context.customerLabel('Clear search'),
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close_rounded),
                        color: AppTheme.darkNavy,
                      )
                    : IconButton(
                        tooltip: context.customerLabel('Filter services'),
                        onPressed: onFilterTap,
                        icon: const Icon(Icons.tune_rounded),
                        color: AppTheme.darkNavy,
                      ),
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
