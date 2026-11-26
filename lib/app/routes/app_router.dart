import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../modules/aran/authentication/screens/login_screen.dart';
import '../../modules/aran/onboarding/screens/welcome_screen.dart';

/// Central route paths for the application.
class AppRoutes {
  AppRoutes._();

  static const String welcome = '/';
  static const String login = '/login';
  static const String phoneLogin = '/phone-login';
  static const String register = '/register';
  static const String createAccount = '/create-account';
  static const String forgotPassword = '/forgot-password';
}

/// Riverpod provider delivering the application's GoRouter configuration.
final appRouterProvider = Provider<GoRouter>((ref) {
  return createRouter();
});

/// Creates a GoRouter instance for ARAN.
GoRouter createRouter({String initialLocation = AppRoutes.welcome}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.phoneLogin,
        name: 'phone-login',
        builder: (context, state) => const PendingScreen(
          title: 'Phone OTP Login',
          message: 'Phone OTP authentication is pending backend integration.',
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const PendingScreen(
          title: 'Create Account',
          message: 'The Create Account screen is pending implementation.',
        ),
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        name: 'create-account',
        redirect: (context, state) => AppRoutes.register,
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => const PendingScreen(
          title: 'Forgot Password',
          message: 'Password recovery flow is pending backend integration.',
        ),
      ),
    ],
  );
}

/// Fallback screen displaying a clear message for screens pending implementation.
class PendingScreen extends StatelessWidget {
  final String title;
  final String message;

  const PendingScreen({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.welcome);
            }
          },
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.construction_rounded,
                  size: 56,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
