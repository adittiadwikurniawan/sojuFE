import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:soju_fe/core/errors/app_failure.dart';
import 'package:soju_fe/core/services/token_storage/token_storage.dart';
import 'package:soju_fe/data/datasources/remote/report_export_service.dart';
import 'package:soju_fe/presentation/screens/analytics/models/analytics_export_request.dart';
import 'package:soju_fe/presentation/screens/analytics/models/analytics_summary.dart';
import 'package:soju_fe/presentation/screens/analytics/models/analytics_transaction.dart';

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage({this.token});

  String? token;
  String? role;
  String? refreshToken;

  @override
  Future<void> clear() async {
    token = null;
    role = null;
    refreshToken = null;
  }

  @override
  Future<String?> read() async => token;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> writeRole(String value) async => role = value;

  @override
  Future<void> writeRefreshToken(String value) async => refreshToken = value;
}

void main() {
  final AnalyticsExportRequest sampleRequest = AnalyticsExportRequest(
    range: DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 5),
    ),
    transactions: const <AnalyticsTransaction>[],
    summary: const AnalyticsSummary(
      income: 250000,
      expense: 50000,
      transactionCount: 2,
    ),
  );

  group('ReportExportService', () {
    test('mengirim Bearer token & rentang tanggal lalu menulis bytes .xlsx', () async {
      Uri? capturedUri;
      String? capturedAuth;
      String? savedName;
      Uint8List? savedBytes;

      final MockClient mockClient = MockClient((http.Request req) async {
        capturedUri = req.url;
        capturedAuth = req.headers['Authorization'];
        return http.Response.bytes(
          <int>[0x50, 0x4B, 0x03, 0x04],
          200,
          headers: <String, String>{
            'content-type':
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          },
        );
      });

      final ReportExportService service = ReportExportService(
        apiOrigin: 'https://api.soju.my.id/api/v1/',
        tokenStorage: _MemoryTokenStorage(token: 'token-admin-123'),
        client: mockClient,
        fileWriter: ({required String fileName, required Uint8List bytes}) async {
          savedName = fileName;
          savedBytes = bytes;
          return '/tmp/$fileName';
        },
      );

      final String path = await service.exportTransactionsExcel(sampleRequest);

      expect(
        capturedUri.toString(),
        'https://api.soju.my.id/api/v1/reports/export/transactions'
        '?tanggal_mulai=2026-12-01&tanggal_selesai=2026-12-05',
      );
      expect(capturedAuth, 'Bearer token-admin-123');
      expect(savedName, 'analitik-2026-12-01_2026-12-05.xlsx');
      expect(savedBytes, <int>[0x50, 0x4B, 0x03, 0x04]);
      expect(path, '/tmp/analitik-2026-12-01_2026-12-05.xlsx');
    });

    test('melempar UnauthorizedFailure jika token kosong atau server 401', () async {
      final ReportExportService noTokenService = ReportExportService(
        apiOrigin: 'https://api.soju.my.id',
        tokenStorage: _MemoryTokenStorage(),
      );

      await expectLater(
        () => noTokenService.exportTransactionsExcel(sampleRequest),
        throwsA(isA<UnauthorizedFailure>()),
      );

      final ReportExportService expiredService = ReportExportService(
        apiOrigin: 'https://api.soju.my.id',
        tokenStorage: _MemoryTokenStorage(token: 'expired-token'),
        client: MockClient((_) async => http.Response('Unauthorized', 401)),
      );

      await expectLater(
        () => expiredService.exportTransactionsExcel(sampleRequest),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });
}
