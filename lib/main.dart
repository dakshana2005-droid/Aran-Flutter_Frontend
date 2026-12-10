import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/local_booking_storage.dart';
import 'modules/nearfix/bookings/repositories/booking_repository.dart';
import 'modules/nearfix/provider_application/provider_application_repository.dart';
import 'l10n/nearfix_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NearFixCustomerLocale.instance.load();
  await LocalBookingStorage.initialize();
  try {
    await ProviderApplicationRepository.instance.load();
  } catch (_) {
    // Account screens remain available if the local application cache cannot load.
  }
  BookingRepository.initializeCustomerWorkflowEvents();
  // Demo fixtures are loaded only when NEARFIX_DEMO_MODE=true is passed explicitly.
  if (BookingRepository.isDemoMode) {
    await BookingRepository.resetWorkflowDemoFixtures();
  }
  BookingRepository.startExpiryMonitoring();
  runApp(const ProviderScope(child: AranApp()));
}
