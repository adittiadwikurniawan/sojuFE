// lib/data/datasources/remote/report_export_service.dart
//
// Layanan unduh spreadsheet Excel (.xlsx) dari Backend REST:
// - `GET /api/v1/reports/export/transactions?tanggal_mulai=...&tanggal_selesai=...`
// - `GET /api/v1/reports/export/free-table/:id`

import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/errors/app_failure.dart';
import '../../../core/services/token_storage/token_storage.dart';
import '../../../presentation/screens/analytics/models/analytics_export_request.dart';
import 'report_export_writer_stub.dart'
    if (dart.library.io) 'report_export_writer_io.dart' as writer;

typedef ExportFileWriter = Future<String> Function({
  required String fileName,
  required Uint8List bytes,
});

/// Mengunduh berkas `.xlsx` laporan transaksi SOJU dengan Bearer token aktif.
class ReportExportService {
  ReportExportService({
    required String apiOrigin,
    required TokenStorage tokenStorage,
    http.Client? client,
    ExportFileWriter? fileWriter,
    Duration timeout = const Duration(seconds: 45),
  })  : _origin = _normalizeOrigin(apiOrigin),
        _tokenStorage = tokenStorage,
        _client = client ?? http.Client(),
        _fileWriter = fileWriter ?? writer.writeExportBytes,
        _timeout = timeout;

  final String _origin;
  final TokenStorage _tokenStorage;
  final http.Client _client;
  final ExportFileWriter _fileWriter;
  final Duration _timeout;

  static String _normalizeOrigin(String raw) {
    final String trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.endsWith('/api/v1')) {
      return trimmed.substring(0, trimmed.length - '/api/v1'.length);
    }
    return trimmed;
  }

  static String _isoDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  /// Menyusun URI `GET /api/v1/reports/export/transactions` untuk rentang [request].
  Uri buildTransactionsExportUri(AnalyticsExportRequest request) {
    return Uri.parse('$_origin/api/v1/reports/export/transactions').replace(
      queryParameters: <String, String>{
        'tanggal_mulai': _isoDate(request.range.start),
        'tanggal_selesai': _isoDate(request.range.end),
      },
    );
  }

  /// Mengunduh spreadsheet transaksi dan menyimpannya ke perangkat.
  /// Mengembalikan lokasi/nama berkas hasil simpan.
  Future<String> exportTransactionsExcel(AnalyticsExportRequest request) async {
    final String? token = await _tokenStorage.read();
    if (token == null || token.trim().isEmpty) {
      throw const UnauthorizedFailure(
        message: 'Sesi Anda berakhir. Silakan masuk kembali untuk ekspor Excel.',
      );
    }

    final Uri uri = buildTransactionsExportUri(request);
    final http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: <String, String>{
          'Authorization': 'Bearer ${token.trim()}',
          'Accept':
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        },
      ).timeout(_timeout);
    } on TimeoutException {
      throw const NetworkFailure(
        message: 'Unduhan Excel terlalu lama. Periksa koneksi Anda.',
      );
    } on http.ClientException {
      throw const NetworkFailure();
    }

    if (response.statusCode == 401) {
      throw const UnauthorizedFailure(
        message: 'Sesi Anda berakhir. Silakan masuk kembali untuk ekspor Excel.',
      );
    }
    if (response.statusCode == 403) {
      throw const ServerFailure(
        statusCode: 403,
        message: 'Anda tidak memiliki izin untuk mengunduh laporan ini.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ServerFailure(
        statusCode: response.statusCode,
        message: 'Server gagal menyiapkan berkas Excel (${response.statusCode}).',
      );
    }

    final Uint8List bytes = response.bodyBytes;
    if (bytes.isEmpty) {
      throw const ParsingFailure(
        message: 'Berkas Excel dari server kosong.',
      );
    }

    return _fileWriter(
      fileName: request.fileName,
      bytes: bytes,
    );
  }
}
