import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'routes/app_router.dart';
import 'theme/app_theme.dart';
import '../l10n/nearfix_localizations.dart';

/// Root application widget for ARAN.
///
/// Integrates Riverpod for state management, GoRouter for declarative routing,
/// the centralized light theme, and multi-language localizations.
class AranApp extends ConsumerWidget {
  /// Optional router override (useful for testing and previews).
  final GoRouter? routerConfig;
  final NearFixCustomerLocale? customerLocale;

  const AranApp({super.key, this.routerConfig, this.customerLocale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveRouter = routerConfig ?? ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'ARAN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: effectiveRouter,
      builder: (context, child) => NearFixCustomerLocaleScope(
        locale: customerLocale ?? NearFixCustomerLocale.instance,
        child: child!,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('si', ''),
        Locale('ta', ''),
      ],
    );
  }
}
