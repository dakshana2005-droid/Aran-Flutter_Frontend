import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/shared/widgets/app_text_field.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16.0), child: child),
      ),
    );
  }

  group('AppTextField Widget Tests', () {
    testWidgets('renders label and hint text', (tester) async {
      await tester.pumpWidget(
        wrapWidget(
          const AppTextField(label: 'Full Name', hintText: 'Enter your name'),
        ),
      );

      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Enter your name'), findsOneWidget);
    });

    testWidgets('toggles password visibility when eye icon is clicked', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'SecretPass123');

      await tester.pumpWidget(
        wrapWidget(AppTextField.password(controller: controller)),
      );

      // Initially obscured
      final editableTextFinder = find.byType(EditableText);
      EditableText editable = tester.widget<EditableText>(editableTextFinder);
      expect(editable.obscureText, isTrue);

      // Tap toggle button
      final toggleButton = find.byType(IconButton);
      expect(toggleButton, findsOneWidget);
      await tester.tap(toggleButton);
      await tester.pump();

      // Now visible
      editable = tester.widget<EditableText>(editableTextFinder);
      expect(editable.obscureText, isFalse);

      // Tap toggle button again
      await tester.tap(toggleButton);
      await tester.pump();

      // Obscured again
      editable = tester.widget<EditableText>(editableTextFinder);
      expect(editable.obscureText, isTrue);
    });

    testWidgets('validates input and displays error message in Form', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        wrapWidget(
          Form(
            key: formKey,
            child: AppTextField(
              label: 'Email',
              validator: (v) =>
                  v == null || v.isEmpty ? 'Required field' : null,
            ),
          ),
        ),
      );

      expect(find.text('Required field'), findsNothing);

      // Trigger validation
      formKey.currentState!.validate();
      await tester.pump();

      expect(find.text('Required field'), findsOneWidget);
    });

    testWidgets('renders phone factory with prefix', (tester) async {
      await tester.pumpWidget(wrapWidget(AppTextField.phone()));

      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('+94 '), findsOneWidget);
    });
  });
}
