import 'dart:typed_data';
import 'web_photo_picker_stub.dart'
    if (dart.library.html) 'web_photo_picker_web.dart';

/// Cross-platform photo picker service for NearFix.
///
/// On Chrome / Web, utilizes the browser HTML file upload input to select
/// single image files without requiring external plugins.
/// On platforms without native HTML support, delegates to the platform stub.
class WebPhotoPicker {
  static Future<Uint8List?> pickImage() => pickImageFromBrowser();
}
