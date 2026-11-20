import 'package:flutter/material.dart';

import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RescueLinkPreviewApp());
}

class RescueLinkPreviewApp extends StatelessWidget {
  const RescueLinkPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK',
      home: RescueLinkHomeScreen(),
    );
  }
}
