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
