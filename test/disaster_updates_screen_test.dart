import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/l10n/rescuelink_localizations.dart';
import 'package:aran/modules/rescuelink/disaster_info/repositories/disaster_information_api_repository.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';

/// Fake repository: each call pops the next scripted result.
class _FakeDisasterRepo implements DisasterInformationApiRepository {
  _FakeDisasterRepo(this.results);

  final List<Object> results;
  int calls = 0;

  @override
  Future<List<Map<String, dynamic>>> list({
    String? category,
    dynamic cancelToken,
  }) async {
    final next = results[calls < results.length ? calls : results.length - 1];
    calls++;
    if (next is Exception) throw next;
    return next as List<Map<String, dynamic>>;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _record = <String, dynamic>{
  'titleEnglish': 'Flood warning',
  'titleTamil': 'வெள்ள எச்சரிக்கை',
  'titleSinhala': 'ගංවතුර අනතුරු ඇඟවීම',
  'contentEnglish': 'Move to higher ground.',
  'contentTamil': 'உயரமான இடத்துக்குச் செல்லுங்கள்.',
  'contentSinhala': 'උස් ස්ථානයකට යන්න.',
  'category': 'Flood',
  'sourceAttribution': 'DMC',
  'publishedAt': '2026-12-01T08:00:00Z',
};

Future<_FakeDisasterRepo> _pump(
  WidgetTester tester,
  List<Object> results, {
  String language = 'English',
}) async {
  RescueProfileRepository.instance.setLanguage(language);
  final repo = _FakeDisasterRepo(results);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        disasterInformationApiRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: DisasterUpdatesScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueProfileRepository.instance.reset();
  });

  testWidgets('empty list shows localized message in Tamil', (tester) async {
    await _pump(tester, [<Map<String, dynamic>>[]], language: 'Tamil');
    final ta = RescueLinkLocalizations.fromLanguage('Tamil');
    expect(find.text(ta.noDisasterInfo), findsOneWidget);
    expect(
      find.text(
        'No verified published disaster information is currently available.',
      ),
      findsNothing,
    );
  });

  testWidgets('load error shows localized box and Retry reloads', (
    tester,
  ) async {
    final repo = await _pump(tester, [
      Exception('offline'),
      [_record],
    ], language: 'Sinhala');
    final si = RescueLinkLocalizations.fromLanguage('Sinhala');
    expect(find.text(si.disasterInfoUnavailableTitle), findsOneWidget);
    expect(find.text(si.disasterInfoLoadError), findsOneWidget);

    await tester.tap(find.byKey(const Key('disaster_updates_retry')));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('ගංවතුර අනතුරු ඇඟවීම'), findsOneWidget);
    expect(find.text(si.disasterSource('DMC')), findsOneWidget);
  });

  testWidgets('header refresh button reloads the list', (tester) async {
    final repo = await _pump(tester, [
      <Map<String, dynamic>>[],
      [_record],
    ]);
    expect(find.text('Flood warning'), findsNothing);

    await tester.tap(find.byKey(const Key('disaster_updates_refresh')));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('Flood warning'), findsOneWidget);
    expect(find.text('Source: DMC'), findsOneWidget);
    expect(find.textContaining('Published: '), findsOneWidget);
  });

  testWidgets('pull-to-refresh reloads the list', (tester) async {
    final repo = await _pump(tester, [
      <Map<String, dynamic>>[],
      [_record],
    ]);
    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('Flood warning'), findsOneWidget);
  });

  testWidgets('contact cards show hotline notes in the chosen language', (
    tester,
  ) async {
    await _pump(tester, [<Map<String, dynamic>>[]]);
    expect(
      find.text('24/7 National Disaster Emergency Hotline'),
      findsOneWidget,
    );

    RescueProfileRepository.instance.setLanguage('Tamil');
    await tester.pumpAndSettle();
    final ta = RescueLinkLocalizations.fromLanguage('Tamil');
    expect(find.text(ta.disasterContactNote('1.', 'x')), findsOneWidget);
  });

  testWidgets('no overflow on a small 320px phone in Tamil', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, [
      [_record],
    ], language: 'Tamil');
    expect(tester.takeException(), isNull);
  });
}
