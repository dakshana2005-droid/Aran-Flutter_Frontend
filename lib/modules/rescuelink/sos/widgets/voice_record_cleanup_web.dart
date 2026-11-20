
import 'dart:js_interop';

@JS('URL.revokeObjectURL')
external void revokeAudioUrl(JSString url);

Future<void> deleteSavedAudio(String path) async {
  if (path.startsWith('blob:')) {
    revokeAudioUrl(path.toJS);
  }
}
