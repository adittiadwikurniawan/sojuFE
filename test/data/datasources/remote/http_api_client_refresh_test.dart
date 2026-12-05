import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:soju_fe/core/services/token_storage/token_storage.dart';
import 'package:soju_fe/data/datasources/remote/http_api_client.dart';

class _RefreshTestTokenStorage implements TokenStorage {
  _RefreshTestTokenStorage({this.token, this.role, this.refreshToken});

  String? token;
  String? role;
  String? refreshToken;
  int clearCalls = 0;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<void> writeRole(String value) async => role = value;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> writeRefreshToken(String value) async => refreshToken = value;

  @override
  Future<void> clear() async {
    clearCalls += 1;
    token = null;
    role = null;
    refreshToken = null;
  }
}

void main() {
  group('HttpApiClient 401 automatic single-flight token refresh', () {
    test('refreshes admin token on 401 and retries original request with new token', () async {
      final _RefreshTestTokenStorage storage = _RefreshTestTokenStorage(
        token: 'expired-admin-token',
        role: 'admin',
        refreshToken: 'admin-refresh-1',
      );

      int protectedCalls = 0;
      int refreshCalls = 0;

      final HttpApiClient client = HttpApiClient(
        baseUrl: 'http://localhost:4000',
        tokenStorage: storage,
        client: MockClient((http.Request req) async {
          if (req.url.path == '/api/v1/auth/refresh') {
            refreshCalls += 1;
            final Map<String, Object?> payload =
                jsonDecode(req.body) as Map<String, Object?>;
            expect(payload['refreshToken'], 'admin-refresh-1');
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'data': <String, Object?>{
                  'token': 'fresh-admin-token',
                  'refreshToken': 'admin-refresh-2',
                },
              }),
              200,
            );
          }

          if (req.url.path == '/api/v1/products') {
            protectedCalls += 1;
            if (req.headers['Authorization'] == 'Bearer expired-admin-token') {
              return http.Response(
                jsonEncode(<String, Object?>{'success': false, 'message': 'Expired'}),
                401,
              );
            }
            expect(req.headers['Authorization'], 'Bearer fresh-admin-token');
            return http.Response(
              jsonEncode(<String, Object?>{'success': true, 'data': <Object?>[]}),
              200,
            );
          }

          return http.Response('Not found', 404);
        }),
      );

      final response = await client.get('/api/v1/products');
      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(protectedCalls, 2);
      expect(storage.token, 'fresh-admin-token');
      expect(storage.refreshToken, 'admin-refresh-2');
    });

    test('deduplicates concurrent 401 requests on customer endpoint via single-flight refresh', () async {
      final _RefreshTestTokenStorage storage = _RefreshTestTokenStorage(
        token: 'expired-cust-token',
        role: 'customer',
        refreshToken: 'cust-refresh-1',
      );

      int refreshCalls = 0;

      final HttpApiClient client = HttpApiClient(
        baseUrl: 'http://localhost:4000',
        tokenStorage: storage,
        client: MockClient((http.Request req) async {
          if (req.url.path == '/api/customer/auth/refresh') {
            refreshCalls += 1;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'data': <String, Object?>{
                  'token': 'fresh-cust-token',
                  'refreshToken': 'cust-refresh-2',
                },
              }),
              200,
            );
          }

          if (req.headers['Authorization'] == 'Bearer expired-cust-token') {
            return http.Response(
              jsonEncode(<String, Object?>{'success': false}),
              401,
            );
          }
          return http.Response(
            jsonEncode(<String, Object?>{'success': true, 'data': <String, Object?>{'ok': true}}),
            200,
          );
        }),
      );

      final results = await Future.wait([
        client.get('/api/customer/profil'),
        client.get('/api/customer/pesanan'),
      ]);

      expect(results[0].statusCode, 200);
      expect(results[1].statusCode, 200);
      expect(refreshCalls, 1);
      expect(storage.token, 'fresh-cust-token');
    });

    test('clears storage and returns 401 when refresh endpoint rejects token', () async {
      final _RefreshTestTokenStorage storage = _RefreshTestTokenStorage(
        token: 'expired-admin-token',
        role: 'admin',
        refreshToken: 'revoked-refresh',
      );

      final HttpApiClient client = HttpApiClient(
        baseUrl: 'http://localhost:4000',
        tokenStorage: storage,
        client: MockClient((http.Request req) async {
          return http.Response(
            jsonEncode(<String, Object?>{'success': false, 'message': 'Unauthorized'}),
            401,
          );
        }),
      );

      final response = await client.get('/api/v1/dashboard/summary');
      expect(response.statusCode, 401);
      expect(storage.clearCalls, 1);
      expect(storage.token, isNull);
      expect(storage.refreshToken, isNull);
    });
  });
}
