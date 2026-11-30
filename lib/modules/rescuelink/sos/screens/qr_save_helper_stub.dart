import 'dart:typed_data';

Future<bool> platformSaveQrImage({
  required Uint8List bytes,
  required String filename,
}) async {
  throw UnsupportedError('Saving files is not supported on this platform.');
}
