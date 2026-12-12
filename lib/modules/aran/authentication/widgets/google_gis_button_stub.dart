import 'package:flutter/widgets.dart';

/// Non-web platforms never show the web-only Google button.
Widget renderOfficialGoogleButton(double width) => const SizedBox.shrink();
