import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/l10n/rescuelink_localizations.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/safety_guide_screen.dart';
import 'package:aran/modules/rescuelink/disaster_info/services/rescue_tts_service.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';

Future<void> _openFirstInstruction(WidgetTester tester, String language) async {
  RescueProfileRepository.instance.setLanguage(language);
  await tester.pumpWidget(const MaterialApp(home: SafetyGuideScreen()));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueProfileRepository.instance.reset();
    RescueTtsService.stopOverride = () async {};
  });

  tearDown(() {
    RescueTtsService.languageAvailabilityOverride = null;
    RescueTtsService.speakOverride = null;
    RescueTtsService.stopOverride = null;
  });

  testWidgets('unavailable voice shows the message inside the sheet', (
    tester,
  ) async {
    RescueTtsService.languageAvailabilityOverride = (_) => false;
    await _openFirstInstruction(tester, 'Tamil');

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pumpAndSettle();

    final ta = RescueLinkLocalizations.fromLanguage('Tamil');
    final message = find.byKey(const Key('safety_voice_unavailable'));
    expect(message, findsOneWidget);
    expect(find.text(ta.voiceUnavailableMessage), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    // The message is part of the sheet, so it is hit-testable (not hidden).
    expect(message.hitTestable(), findsOneWidget);
  });

  testWidgets('available voice shows no message', (tester) async {
    RescueTtsService.languageAvailabilityOverride = (_) => true;
    RescueTtsService.speakOverride = ({
      required String text,
      required String langCode,
    }) async => true;
    await _openFirstInstruction(tester, 'English');

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('safety_voice_unavailable')), findsNothing);

    // Close the sheet before teardown, as a user would.
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  });
}
