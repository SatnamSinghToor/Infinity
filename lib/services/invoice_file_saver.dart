import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> saveAndShareInvoice(
  Uint8List bytes,
  String fileName,
  String subject,
) {
  return Share.shareXFiles([
    XFile.fromData(bytes, name: fileName, mimeType: 'application/pdf'),
  ], subject: subject);
}
