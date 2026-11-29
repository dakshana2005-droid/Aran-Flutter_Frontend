import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/shared/widgets/loading_indicator.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppLoadingIndicator Widget Tests', () {
    testWidgets('renders circular progress indicator with message', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AppLoadingIndicator(message: 'Loading details...')),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading details...'), findsOneWidget);
    });

    testWidgets('renders small loading indicator', (tester) async {
      await tester.pumpWidget(wrapWidget(const AppLoadingIndicator.small()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('AppLoadingOverlay shows overlay only when isLoading is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(
          const AppLoadingOverlay(
            isLoading: false,
            child: Text('Main Content'),
          ),
        ),
      );

      expect(find.text('Main Content'), findsOneWidget);
      expect(find.byType(AppLoadingIndicator), findsNothing);

      await tester.pumpWidget(
        wrapWidget(
          const AppLoadingOverlay(
            isLoading: true,
            message: 'Processing...',
            child: Text('Main Content'),
          ),
        ),
      );

      expect(find.text('Main Content'), findsOneWidget);
      expect(find.byType(AppLoadingIndicator), findsOneWidget);
      expect(find.text('Processing...'), findsOneWidget);
    });
  });
}
