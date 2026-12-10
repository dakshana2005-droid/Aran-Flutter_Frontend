import 'package:flutter/material.dart';

import 'screens/assistant_screen.dart';

/// Round launcher button that opens the Olympus RescueLink LK assistant.
///
/// Mirrors the floating button from the standalone RescueLink-Chatbot launcher.
class RescueLinkAssistantButton extends StatelessWidget {
  const RescueLinkAssistantButton({super.key});

  static const Color _teal = Color(0xFF00796B);

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      key: const Key('rescuelink_assistant_button'),
      heroTag: 'rescuelink_assistant_button',
      backgroundColor: _teal,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      tooltip: 'Open RescueLink LK Assistant',
      onPressed: () {
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AssistantScreen()));
      },
      child: Semantics(
        label: 'Open RescueLink LK Assistant',
        child: ClipOval(
          child: Image.asset(
            'assets/rescuelink_assistant_icon.png',
            width: 56.0,
            height: 56.0,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
