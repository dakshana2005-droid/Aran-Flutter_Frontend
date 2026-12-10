import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/shared/widgets/app_button.dart';
import 'package:aran/shared/widgets/loading_indicator.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppButton Widget Tests', () {
    testWidgets('renders button text and triggers onPressed when tapped', (
      tester,
    ) async {
      bool tapped = false;

      await tester.pumpWidget(
        wrapWidget(AppButton(text: 'Sign In', onPressed: () => tapped = true)),
      );

      expect(find.text('Sign In'), findsOneWidget);
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets(
      'displays loading indicator and does not trigger onPressed when isLoading is true',
      (tester) async {
        bool tapped = false;

        await tester.pumpWidget(
          wrapWidget(
            AppButton(
              text: 'Sign In',
              isLoading: true,
              onPressed: () => tapped = true,
            ),
          ),
        );

        expect(find.text('Sign In'), findsNothing);
        expect(find.byType(AppLoadingIndicator), findsOneWidget);

        await tester.tap(find.byType(AppButton));
        await tester.pump();

        expect(tapped, isFalse);
      },
    );

    testWidgets('renders gradient accent button variant', (tester) async {
      await tester.pumpWidget(
        wrapWidget(AppButton.gradient(text: 'Get Started', onPressed: () {})),
      );

      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('renders outline button variant', (tester) async {
      await tester.pumpWidget(
        wrapWidget(AppButton.outline(text: 'Cancel', onPressed: () {})),
      );

      expect(find.text('Cancel'), findsOneWidget);
    });
  });
}
