// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

Future<String> downloadBill(String filename, String content) async {
  final url = html.Url.createObjectUrlFromBlob(
    html.Blob([content], 'text/plain;charset=utf-8'),
  );
  try {
    html.AnchorElement(href: url)
      ..download = filename
      ..click();
    return filename;
  } finally {
    await Future<void>.delayed(Duration.zero);
    html.Url.revokeObjectUrl(url);
  }
}
