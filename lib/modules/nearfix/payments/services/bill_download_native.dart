import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> downloadBill(String filename, String content) async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}${Platform.pathSeparator}$filename');
  await file.writeAsString(content);
  return file.path;
}
