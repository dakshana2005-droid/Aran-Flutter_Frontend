import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';

/// Data model representing a service category card in Screen 2 (Choose Service).
class ServiceCategoryItem {
  const ServiceCategoryItem({
    required this.id,
    required this.displayLabel,
    required this.assetPath,
  });

  final String id;
  final String displayLabel;
  final String assetPath;
}

/// NearFix Choose Service (Screen 2):
/// - Off-white canvas with dark navy back arrow
/// - Centred "What service do you need?" headline and subtitle
/// - 3x3 grid of service category cards with cream icon circles
/// - Single card selection with orange border, cream tint, and checkmark badge
/// - Pinned orange-to-gold "Next" button above safe area
class ChooseServiceScreen extends StatefulWidget {
  static const List<ServiceCategoryItem> serviceCategories = [
    // Row 1
    ServiceCategoryItem(
      id: 'Electrical',
      displayLabel: 'Electrical',
      assetPath: 'assets/icons/nearfix/electrical.png',
    ),
    ServiceCategoryItem(
      id: 'Plumbing',
      displayLabel: 'Plumbing',
      assetPath: 'assets/icons/nearfix/plumbing.png',
    ),
    ServiceCategoryItem(
      id: 'Vehicle Service',
      displayLabel: 'Vehicle\nService',
      assetPath: 'assets/icons/nearfix/vehicle_service.png',
    ),
    // Row 2
    ServiceCategoryItem(
      id: 'AC Repair',
      displayLabel: 'AC Repair',
      assetPath: 'assets/icons/nearfix/ac_repair.png',
    ),
    ServiceCategoryItem(
      id: 'Painting',
      displayLabel: 'Painting',
      assetPath: 'assets/icons/nearfix/painting.png',
    ),
    ServiceCategoryItem(
      id: 'Appliance Repair',
      displayLabel: 'Appliance\nRepair',
      assetPath: 'assets/icons/nearfix/appliance_repair.png',
    ),
    // Row 3
    ServiceCategoryItem(
      id: 'Cleaning Service',
      displayLabel: 'Cleaning\nService',
      assetPath: 'assets/icons/nearfix/cleaning_service.png',
    ),
    ServiceCategoryItem(
      id: 'Pest Control',
      displayLabel: 'Pest\nControl',
      assetPath: 'assets/icons/nearfix/pest_control.png',
    ),
    ServiceCategoryItem(
      id: 'Locksmith',
      displayLabel: 'Locksmith',
      assetPath: 'assets/icons/nearfix/locksmith.png',
    ),
  ];

  const ChooseServiceScreen({
    super.key,
    this.initialCategory,
    this.initialLocation,
  });

  final String? initialCategory;
  final String? initialLocation;

  @override
  State<ChooseServiceScreen> createState() => _ChooseServiceScreenState();
}

class _ChooseServiceScreenState extends State<ChooseServiceScreen> {
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    // Default selection is 'Electrical', or the preselected initialCategory
    _selectedCategory =
        widget.initialCategory != null &&
            ChooseServiceScreen.serviceCategories.any(
              (c) =>
                  c.id.toLowerCase() == widget.initialCategory!.toLowerCase(),
            )
        ? ChooseServiceScreen.serviceCategories
              .firstWhere(
                (c) =>
                    c.id.toLowerCase() == widget.initialCategory!.toLowerCase(),
              )
              .id
        : 'Electrical';
  }

  void _onCategorySelected(String id) {
    setState(() {
      _selectedCategory = id;
    });
  }

  void _onNextTapped() {
    context.push(
      '/nearfix/location/set',
      extra: widget.initialLocation == null
          ? _selectedCategory
          : {'category': _selectedCategory, 'location': widget.initialLocation},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFF1F5F9,
      ), // Slate frame for desktop/web preview
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.scaffoldBg,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top Navigation Bar with Navy Back Arrow
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppTheme.darkNavy,
                          size: 24,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: context.customerLabel('Back to Home'),
                      ),
                    ),
                  ),

                  // Header Titles: Centred headline + subtitle
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: const [
                        NearFixCustomerText(
                          'What service do you need?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 8),
                        NearFixCustomerText(
                          'Select a category and tell us the exact problem so we can find the right professionals.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13.5,
                            height: 1.35,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Scrollable 3x3 Grid
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: ChooseServiceScreen.serviceCategories.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.86,
                            ),
                        itemBuilder: (context, index) {
                          final item =
                              ChooseServiceScreen.serviceCategories[index];
                          final isSelected = _selectedCategory == item.id;

                          return _buildCategoryCard(item, isSelected);
                        },
                      ),
                    ),
                  ),

                  // Pinned Bottom "Next" Button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFE5800), Color(0xFFFF9500)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x35FE5800),
                              blurRadius: 14,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _onNextTapped,
                            borderRadius: BorderRadius.circular(28),
                            child: const Center(
                              child: NearFixCustomerText(
                                'Next',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(ServiceCategoryItem item, bool isSelected) {
    return GestureDetector(
      key: ValueKey('category_card_${item.id}'),
      onTap: () => _onCategorySelected(item.id),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryOrange : Colors.transparent,
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0x1CFE5800)
                  : const Color(0x0A0F172A),
              blurRadius: isSelected ? 12 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Centered content: Cream circle + artwork icon + label
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Cream / Peach circular badge behind icon
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? const Color(0xFFFDEEE2)
                            : const Color(0xFFFFF7ED),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Image.asset(
                            item.assetPath,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.build_rounded,
                                size: 20,
                                color: AppTheme.primaryOrange,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Dark navy compact label (max 2 lines)
                    NearFixCustomerText(
                      item.displayLabel,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Top-right checkmark badge for selected state
            if (isSelected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryOrange,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
