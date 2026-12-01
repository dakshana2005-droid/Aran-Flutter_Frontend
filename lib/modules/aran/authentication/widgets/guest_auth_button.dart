import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';

/// Full-width secondary action button allowing unauthenticated users to
/// browse publicly available disaster information and emergency assistance
/// in Guest Mode without creating a fake account or bypassing auth safeguards.
class GuestAuthButton extends StatelessWidget {
  final VoidCallback onTap;

  const GuestAuthButton({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 50.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColors.border,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08173B60),
            blurRadius: 8.0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('login_continue_as_guest_button'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 20.0,
                  color: AppColors.actionBlue,
                ),
                SizedBox(width: 8.0),
                Flexible(
                  child: Text(
                    'Continue as Guest',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.darkNavy,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
