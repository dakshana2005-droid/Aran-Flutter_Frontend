import 'package:flutter/material.dart';

import 'nearfix_assets.dart';
import 'nearfix_palette.dart';

class NearFixBrand extends StatelessWidget {
  const NearFixBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 34,
          height: 34,
          child: Image.asset(
            NearFixAssets.toolsLogo,
            width: 34,
            height: 34,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.handyman_rounded,
              color: NearFixPalette.vividOrange,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: 8),
        RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'Near',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: NearFixPalette.navy,
                ),
              ),
              TextSpan(
                text: 'Fix',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: NearFixPalette.vividOrange,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
