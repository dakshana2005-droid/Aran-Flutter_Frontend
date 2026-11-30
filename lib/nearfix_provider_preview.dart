import 'package:flutter/material.dart';
import 'core/storage/local_booking_storage.dart';
import 'modules/nearfix/bookings/repositories/booking_repository.dart';
import 'l10n/nearfix_localizations.dart';
import 'modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'modules/nearfix/home/widgets/nearfix_palette.dart';

/// Standalone preview entry point for NearFix Provider Dashboard.
///
/// Run this directly using:
/// `flutter run -t lib/nearfix_provider_preview.dart`
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalBookingStorage.initialize();
  BookingRepository.startExpiryMonitoring();
  runApp(const NearFixProviderPreviewApp());
}

class NearFixProviderPreviewApp extends StatelessWidget {
  const NearFixProviderPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: NearFixLocaleNotifier.localeNotifier,
      builder: (context, locale, _) {
        return MaterialApp(
          title: 'NearFix Provider Preview',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: NearFixLocalizations.supportedLocales,
          localizationsDelegates: NearFixLocalizations.localizationsDelegates,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: NearFixPalette.offWhite,
            colorScheme: ColorScheme.fromSeed(
              seedColor: NearFixPalette.orange,
              primary: NearFixPalette.orange,
              secondary: NearFixPalette.deepOrange,
              surface: NearFixPalette.white,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: NearFixPalette.offWhite,
              elevation: 0,
              foregroundColor: NearFixPalette.navy,
            ),
          ),
          home: const ProviderDashboardScreen(),
        );
      },
    );
  }
}
