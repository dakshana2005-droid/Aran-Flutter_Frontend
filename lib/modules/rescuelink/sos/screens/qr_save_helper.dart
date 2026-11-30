import 'dart:typed_data';

import 'qr_save_helper_stub.dart'
    if (dart.library.js_interop) 'qr_save_helper_web.dart'
    if (dart.library.io) 'qr_save_helper_io.dart';

/// Saves the given QR code [bytes] with [filename] on web or mobile platforms.
/// Returns `true` if save/download was initiated successfully.
Future<bool> saveQrImageFile({
  required Uint8List bytes,
  required String filename,
}) async {
  return platformSaveQrImage(bytes: bytes, filename: filename);
}
