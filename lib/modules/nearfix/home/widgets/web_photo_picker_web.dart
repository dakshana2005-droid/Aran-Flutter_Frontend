// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

/// Browser implementation for Chrome / Web using HTML file input.
Future<Uint8List?> pickImageFromBrowser() async {
  final completer = Completer<Uint8List?>();
  final uploadInput = html.FileUploadInputElement()
    ..accept = 'image/png,image/jpeg,image/jpg,image/webp'
    ..multiple = false;
  uploadInput.click();

  // Complete with null if the user cancels the browser file dialog.
  html.window.onFocus.first.then((_) {
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });
  });

  uploadInput.onChange.listen((event) {
    final files = uploadInput.files;
    if (files == null || files.isEmpty) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files[0];
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    reader.onLoadEnd.listen((event) {
      final result = reader.result;
      if (!completer.isCompleted) {
        if (result is Uint8List) {
          completer.complete(result);
        } else if (result is ByteBuffer) {
          completer.complete(Uint8List.view(result));
        } else if (result != null) {
          completer.complete(Uint8List.fromList(result as List<int>));
        } else {
          completer.complete(null);
        }
      }
    });
    reader.onError.listen((event) {
      if (!completer.isCompleted) completer.complete(null);
    });
  });

  return completer.future;
}
