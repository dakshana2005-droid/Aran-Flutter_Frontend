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
  final cancelSubscription = uploadInput.on['cancel'].listen((_) {
    if (!completer.isCompleted) completer.complete(null);
  });
  final changeSubscription = uploadInput.onChange.listen((event) {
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

  try {
    uploadInput.click();
    return await completer.future;
  } finally {
    await changeSubscription.cancel();
    await cancelSubscription.cancel();
  }
}
