import 'package:flutter/material.dart';

import 'modules/rescuelink/donations/donor_home_screen.dart';
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';

/// Standalone preview entry point for RescueLink LK Donor Home Screen.
///
/// Run this directly during local development using:
/// `flutter run -t lib/rescuelink_preview.dart -d chrome`
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RescueLinkPreviewApp());
}

class RescueLinkPreviewApp extends StatelessWidget {
  const RescueLinkPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RescueLink LK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF016C7E)),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const DonorHomeScreen(),
      routes: {'/rescuelink-home': (context) => RescueLinkHomeScreen()},
    );
  }
}
