// lib/data/datasources/remote/report_export_writer_io.dart
//
// Menulis berkas ekspor Excel (.xlsx) ke direktori sementara perangkat
// Android/iOS/Desktop tanpa dependensi plugin native tambahan.

import 'dart:io';
import 'dart:typed_data';

Future<String> writeExportBytes({
  required String fileName,
  required Uint8List bytes,
}) async {
  final String safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final Directory exportDir = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}soju_exports',
  );
  if (!await exportDir.exists()) {
    await exportDir.create(recursive: true);
  }
  final File file = File(
    '${exportDir.path}${Platform.pathSeparator}$safeName',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
