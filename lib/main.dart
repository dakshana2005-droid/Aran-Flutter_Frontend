import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/local_booking_storage.dart';
import 'modules/nearfix/bookings/repositories/booking_repository.dart';
import 'modules/nearfix/provider_application/provider_application_repository.dart';
import 'l10n/nearfix_localizations.dart';
import 'modules/rescuelink/donations/donor_home_screen.dart';
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const targetApp = String.fromEnvironment('app', defaultValue: 'aran');
  if (targetApp.toLowerCase() == 'rescuelink' ||
      targetApp.toLowerCase() == 'donor') {
    runApp(const MyApp());
  } else {
    await NearFixCustomerLocale.instance.load();
    await LocalBookingStorage.initialize();
    try {
      await ProviderApplicationRepository.instance.load();
    } catch (_) {
      // Account screens remain available if the demo application store cannot load.
    }
    BookingRepository.initializeCustomerWorkflowEvents();
    await BookingRepository.resetWorkflowDemoFixtures();
    BookingRepository.startExpiryMonitoring();
    runApp(const ProviderScope(child: AranApp()));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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

      // Your donor screen opens first.
      home: const DonorHomeScreen(),

      // Develop branch home remains available through this route.
      routes: {'/rescuelink-home': (context) => RescueLinkHomeScreen()},
    );
  }
}

// Existing counter demo retained.
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
