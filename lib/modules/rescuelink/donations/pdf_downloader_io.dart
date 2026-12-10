import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> savePdfBytes(Uint8List bytes, String fileName) =>
    _saveFileIo(bytes, fileName);

Future<String> savePngBytes(Uint8List bytes, String fileName) =>
    _saveFileIo(bytes, fileName);

Future<String> _saveFileIo(Uint8List bytes, String fileName) async {
  Directory dir;
  try {
    dir = await getApplicationDocumentsDirectory();
  } catch (_) {
    dir = await getTemporaryDirectory();
  }
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
