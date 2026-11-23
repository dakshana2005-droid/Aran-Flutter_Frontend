
import 'package:flutter/material.dart';

// ===========================================
// RESCUELINK LK - REQUEST CONFIRMATION SHEET
// ===========================================

// PROJECT COLORS
class RescueConfirmationColors {
  static const navy = Color(0xFF071B4D);
  static const teal = Color(0xFF009F9F);
  static const darkTeal = Color(0xFF007D83);
  static const mint = Color(0xFFD2F1E9);
  static const white = Colors.white;
}

// ===========================================
// SHOW BOTTOM SHEET
// ===========================================

Future<void> showRescueConfirmationSheet(
  BuildContext context,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    showDragHandle: false,
    builder: (sheetContext) {
      return const _RescueConfirmationSheet();
    },
  );
}

// ===========================================
// CONFIRMATION UI
// ===========================================

class _RescueConfirmationSheet extends StatelessWidget {
  const _RescueConfirmationSheet();

  static const navy = RescueConfirmationColors.navy;
  static const teal = RescueConfirmationColors.teal;
  static const darkTeal =
      RescueConfirmationColors.darkTeal;

  // ===========================================
  // GREEN TICK WITH CIRCULAR RINGS
  // ===========================================

  Widget _successAnimationDesign() {
    return SizedBox(
      width: 166,
      height: 166,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // OUTER RING
          Container(
            width: 158,
            height: 158,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFE3F7F2),
                width: 2,
              ),
            ),
          ),

          // SECOND RING
          Container(
            width: 143,
            height: 143,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFC7EEE5),
                width: 2,
              ),
            ),
          ),

          // THIRD RING
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF9EDFD2),
                width: 2,
              ),
            ),
          ),

          // INNER CHECK CIRCLE
          Container(
            width: 115,
            height: 115,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: teal,
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: teal.withValues(alpha: 0.12),
                  blurRadius: 17,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 68,
              color: darkTeal,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // STATUS MESSAGE
  // ===========================================

  Widget _statusMessage() {
    return const Column(
      children: [
        Text(
          'Your request details are ready.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            height: 1.4,
            color: navy,
            fontWeight: FontWeight.w500,
          ),
        ),

        SizedBox(height: 9),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF9A6400),
              size: 17,
            ),

            SizedBox(width: 6),

            Flexible(
              child: Text(
                'Not sent — awaiting server connection.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF805400),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ===========================================
  // OK BUTTON
  // ===========================================

  Widget _okButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF007D83),
              Color(0xFF00A9A4),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () {
              // Close popup and keep the form intact.
              Navigator.of(context).pop();
            },
            child: const Center(
              child: Text(
                'OK',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================
  // COMPLETE BOTTOM SHEET DESIGN
  // ===========================================

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 480,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  24, 12, 24, 25,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // DRAG INDICATOR
                    Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6DDE1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // THANK YOU TITLE
                    const Text(
                      'Thank you',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: navy,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // CIRCULAR GREEN TICK
                    _successAnimationDesign(),

                    const SizedBox(height: 24),

                    // REQUEST MESSAGE
                    _statusMessage(),

                    const SizedBox(height: 26),

                    // OK BUTTON
                    _okButton(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
