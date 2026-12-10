import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

/// Red inline message shown directly **below** a boxed input field.
///
/// Renders nothing when [message] is null, so it can always sit under a field.
class FieldErrorText extends StatelessWidget {
  const FieldErrorText(this.message, {super.key, this.fieldKey});

  /// The error to show. Null or empty shows nothing (an empty string can mark
  /// a box red without repeating the message under it).
  final String? message;

  /// Optional key for tests, e.g. `Key('login_email_error')`.
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final text = message;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.topLeft,
      child: text == null || text.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 6, left: 6, right: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: 15,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      text,
                      key: fieldKey,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
