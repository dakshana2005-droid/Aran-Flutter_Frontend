import 'dart:async';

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
/// startup session restoration, the centralized light theme, and multi-language
/// localizations.
class AranApp extends ConsumerStatefulWidget {
  /// Optional router override (useful for testing and previews).
  final GoRouter? routerConfig;
  final NearFixCustomerLocale? customerLocale;

  /// Whether to run startup session restoration automatically when using the
  /// default [appRouterProvider]. Disabled automatically when [routerConfig]
  /// is overridden in isolated widget tests.
  final bool restoreSessionOnStart;

  const AranApp({
    super.key,
    this.routerConfig,
    this.customerLocale,
    this.restoreSessionOnStart = true,
  });

  @override
  ConsumerState<AranApp> createState() => _AranAppState();
}

class _AranAppState extends ConsumerState<AranApp> {
  bool _restorationTriggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_restorationTriggered &&
        widget.routerConfig == null &&
        widget.restoreSessionOnStart) {
      _restorationTriggered = true;
      // Initialize repository & trigger startup session restoration without
      // blocking initial frame rendering or altering startup UI.
      ref.read(authRepositoryProvider);
      final sessionService = ref.read(authSessionServiceProvider);
      if (sessionService.state.isInitializing) {
        unawaited(sessionService.restoreSession());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRouter = widget.routerConfig ?? ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'ARAN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: effectiveRouter,
      builder: (context, child) => NearFixCustomerLocaleScope(
        locale: widget.customerLocale ?? NearFixCustomerLocale.instance,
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
