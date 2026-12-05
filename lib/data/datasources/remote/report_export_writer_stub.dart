// lib/data/datasources/remote/report_export_writer_stub.dart
//
// Fallback penulis berkas ekspor untuk target non-IO (Web).

import 'dart:typed_data';

Future<String> writeExportBytes({
  required String fileName,
  required Uint8List bytes,
}) async {
  return fileName;
}
