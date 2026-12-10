import 'package:flutter/material.dart';

import 'modules/rescuelink/sos/screens/request_help_screen.dart';

void main() {
  runApp(const RequestHelpPreviewApp());
}

class RequestHelpPreviewApp extends StatelessWidget {
  const RequestHelpPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK - Request Help Preview',
      home: RequestHelpScreen(),
    );
  }
}
