import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart' as constants;
import 'modules/rescuelink/donations/donor_home_screen.dart';
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RescueLinkPreviewApp());
}

class RescueLinkPreviewApp extends StatelessWidget {
  const RescueLinkPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK',

      // Preserve Develop branch theme.
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF016C7E)),
        scaffoldBackgroundColor: Colors.white,
      ),

      // Preserve the team's Donor Home default.
      home: const DonorHomeScreen(),

      // Preserve navigation to RescueLink Home.
      routes: {'/rescuelink-home': (context) => const RescueLinkHomeScreen()},

      // Preserve the 393px mobile preview.
      builder: (context, child) {
        if (child == null) {
          return const SizedBox.shrink();
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final screenHeight = constraints.maxHeight;

            if (screenWidth <= 500) {
              return child;
            }

            const previewWidth = 393.0;
            const borderWidth = 1.5;

            final previewHeight = screenHeight < 852.0 ? screenHeight : 852.0;

            final isPadded = screenHeight > previewHeight + 32;

            return ColoredBox(
              color: const Color(0xFF06152B),
              child: Center(
                child: SizedBox(
                  width: previewWidth + (isPadded ? borderWidth * 2 : 0.0),
                  height: previewHeight + (isPadded ? borderWidth * 2 : 0.0),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        isPadded ? 28.0 : 0.0,
                      ),
                      border: isPadded
                          ? Border.all(
                              color: const Color(0xFF1E3A5F),
                              width: borderWidth,
                            )
                          : null,
                      boxShadow: isPadded
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        isPadded ? 26.5 : 0.0,
                      ),
                      child: ColoredBox(
                        color: constants.RescueLinkColors.background,
                        child: MediaQuery(
                          data: MediaQuery.of(
                            context,
                          ).copyWith(size: Size(previewWidth, previewHeight)),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
