import 'package:aran/modules/olympus_assistant/nearfix/Screens/chat_screen.dart';
import 'package:aran/modules/olympus_assistant/nearfix/nearfix_assistant_button.dart';
import 'package:aran/modules/rescuelink/assistant/rescuelink_assistant_button.dart';
import 'package:aran/modules/rescuelink/assistant/screens/assistant_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget button) => MaterialApp(
      home: Scaffold(floatingActionButton: button),
    );

void main() {
  _responsiveAndBackTests();
  testWidgets('NearFix assistant button opens the NearFix chatbot',
      (tester) async {
    await tester.pumpWidget(_host(const NearFixAssistantButton()));
    await tester.tap(find.byKey(const Key('nearfix_assistant_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('RescueLink assistant button opens the RescueLink chatbot',
      (tester) async {
    await tester.pumpWidget(_host(const RescueLinkAssistantButton()));
    await tester.tap(find.byKey(const Key('rescuelink_assistant_button')));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantScreen), findsOneWidget);
  });
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void _responsiveAndBackTests() {
  const sizes = {
    'small phone 320x640': Size(320, 640),
    'Pixel 9 412x924': Size(412, 924),
    'desktop 1280x900': Size(1280, 900),
  };

  for (final entry in sizes.entries) {
    testWidgets('NearFix chatbot fits ${entry.key} without overflow', (
      tester,
    ) async {
      _setSize(tester, entry.value);
      await tester.pumpWidget(const MaterialApp(home: ChatScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Never wider than the 430px phone frame.
      expect(
        tester.getSize(find.byType(ChatScreen)).width,
        entry.value.width,
      );
      expect(
        tester.getSize(find.byKey(const Key('nearfix_assistant_back_button'))).width,
        lessThan(60),
      );
    });

    testWidgets('RescueLink chatbot fits ${entry.key} without overflow', (
      tester,
    ) async {
      _setSize(tester, entry.value);
      await tester.pumpWidget(const MaterialApp(home: AssistantScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('NearFix chatbot back button returns to the previous screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: NearFixAssistantButton())),
      ),
    );
    await tester.tap(find.byKey(const Key('nearfix_assistant_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('nearfix_assistant_back_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.byType(NearFixAssistantButton), findsOneWidget);
  });

  testWidgets('RescueLink chatbot has a back arrow that returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: RescueLinkAssistantButton())),
      ),
    );
    await tester.tap(find.byKey(const Key('rescuelink_assistant_button')));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantScreen), findsNothing);
  });
}
