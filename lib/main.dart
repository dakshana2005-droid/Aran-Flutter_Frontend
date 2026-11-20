
import 'package:flutter/material.dart';

// Import RescueLink Home Screen
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RescueLink LK',

      // Hide DEBUG banner
      debugShowCheckedModeBanner: false,

      // Application theme
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF016C7E),
        ),
        scaffoldBackgroundColor: Colors.white,
      ),

      // Launch RescueLink Home Screen
      home: RescueLinkHomeScreen(),
    );
  }
}
