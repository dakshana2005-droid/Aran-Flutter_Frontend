import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/olympus_assistant/nearfix/services/nearfix_ai_service.dart';
import 'package:aran/modules/rescuelink/assistant/services/rescuelink_ai.dart';

void main() {
  test('NearFix uses the backend Gemini proxy by default', () {
    final service = NearFixAiService.resolveDefault();
    expect(service, isA<HttpNearFixAiService>());
    final url = Uri.parse((service! as HttpNearFixAiService).backendUrl);
    expect(url.scheme, 'https');
    expect(url.path, endsWith('/api/assistant/nearfix/chat'));
  });

  test('RescueLink uses the backend Gemini proxy by default', () {
    final url = Uri.parse(HttpRescueLinkAiService.defaultBackendUrl());
    expect(url.scheme, 'https');
    expect(url.path, endsWith('/api/assistant/rescuelink/classify'));
  });
}
