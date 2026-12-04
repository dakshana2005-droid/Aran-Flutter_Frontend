import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<String> savePdfBytes(Uint8List bytes, String fileName) {
  return _downloadBytesWeb(bytes, fileName, 'application/pdf');
}

Future<String> savePngBytes(Uint8List bytes, String fileName) {
  return _downloadBytesWeb(bytes, fileName, 'image/png');
}

Future<String> _downloadBytesWeb(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  try {
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
  } finally {
    web.URL.revokeObjectURL(url);
  }
  return 'Downloaded $fileName';
}
