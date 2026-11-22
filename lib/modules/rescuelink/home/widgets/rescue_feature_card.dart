import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

class RescueFeatureCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  const RescueFeatureCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: AppColors.navy.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.lightAqua.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.turquoise, size: 29),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                        height: 1.2,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      description,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.35,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 2),

              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: AppColors.turquoise,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
