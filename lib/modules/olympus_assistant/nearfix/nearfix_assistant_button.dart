import 'package:flutter/material.dart';

import 'Screens/chat_screen.dart';

/// Round launcher button that opens the Olympus NearFix customer assistant.
///
/// Mirrors the floating button from the standalone NearFix-Chatbot launcher.
class NearFixAssistantButton extends StatelessWidget {
  const NearFixAssistantButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Open NearFix Assistant',
      button: true,
      child: FloatingActionButton(
        key: const Key('nearfix_assistant_button'),
        heroTag: 'nearfix_assistant_button',
        tooltip: 'Open NearFix Assistant',
        shape: const CircleBorder(),
        backgroundColor: NearFixColors.primaryOrange,
        elevation: 4,
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ChatScreen()));
        },
        child: ClipOval(
          child: SizedBox.expand(
            child: Image.asset(
              'assets/nearfix_assistant_icon.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}
