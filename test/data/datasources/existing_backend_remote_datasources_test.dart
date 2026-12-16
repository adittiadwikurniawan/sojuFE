import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/errors/app_failure.dart';
import 'package:soju_fe/core/services/api_client/api_client.dart';
import 'package:soju_fe/core/services/api_client/api_response.dart';
import 'package:soju_fe/data/datasources/remote/help_remote_datasource.dart';
import 'package:soju_fe/data/datasources/remote/profile_remote_datasource.dart';
import 'package:soju_fe/domain/entities/profile_entity.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, ApiResponse> responses = <String, ApiResponse>{};
  final List<String> methods = <String>[];
  final List<String> paths = <String>[];
  final List<Object?> bodies = <Object?>[];
  final List<bool> authFlags = <bool>[];

  ApiResponse _record(String method, String path, Object? body, bool auth) {
    methods.add(method);
    paths.add(path);
    bodies.add(body);
    authFlags.add(auth);
    return responses['$method $path'] ??
        const ApiResponse(statusCode: 500, body: <String, Object?>{});
  }

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async =>
      _record('GET', path, null, authenticated);

  @override
  Future<ApiResponse> post(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async =>
      _record('POST', path, body, authenticated);

  @override
  Future<ApiResponse> patch(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async =>
      _record('PATCH', path, body, authenticated);

  @override
  Future<ApiResponse> put(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async =>
      _record('PUT', path, body, authenticated);

  @override
  Future<ApiResponse> delete(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async =>
      _record('DELETE', path, body, authenticated);
}

void main() {
  group('Existing backend profile contract', () {
    late _FakeApiClient client;
    late ProfileRemoteDataSource source;

    setUp(() {
      client = _FakeApiClient();
      source = ProfileRemoteDataSource(client);
    });

    test('reads profile fields returned by GET /auth/me without sample data',
        () async {
      client.responses['GET /api/v1/auth/me'] = const ApiResponse(
        statusCode: 200,
        body: <String, Object?>{
          'success': true,
          'data': <String, Object?>{
            'id': 12,
            'nama': 'Admin Satu',
            'email': 'admin@example.test',
            'peran': 'ADMIN',
          },
        },
      );

      final Map<String, Object?> result = await source.fetchProfileRaw();
      final Map<String, Object?> data = result['data']! as Map<String, Object?>;
      expect(client.paths.single, '/api/v1/auth/me');
      expect(data['id'], '12');
      expect(data['nama'], 'Admin Satu');
      expect(data['email'], 'admin@example.test');
      expect(data['role'], 'Admin');
      expect(data['no_telepon'], '');
      expect(data.containsKey('foto_profil_asset'), isFalse);
    });

    test('updates only the fields supported by PATCH /auth/me', () async {
      client.responses['PATCH /api/v1/auth/me'] = const ApiResponse(
        statusCode: 200,
        body: <String, Object?>{
          'success': true,
          'data': <String, Object?>{
            'id': 12,
            'nama': 'Admin Baru',
            'email': 'admin@example.test',
            'peran': 'ADMIN',
          },
        },
      );

      await source.updateProfileRaw(
        draft: const ProfileUpdateDraft(
          name: 'Admin Baru',
          email: 'admin@example.test',
          phone: '08123456789',
        ),
      );

      expect(client.paths.single, '/api/v1/auth/me');
      expect(client.methods.single, 'PATCH');
      expect(client.bodies.single, <String, Object?>{
        'nama': 'Admin Baru',
        'email': 'admin@example.test',
        'noTelepon': '08123456789',
      });
    });

    test('calls /api/v1/auth/me/avatar for upload and delete', () async {
      client.responses['POST /api/v1/auth/me/avatar'] = ApiResponse(
        statusCode: 200,
        body: <String, Object?>{
          'success': true,
          'data': <String, Object?>{
            'id': 1,
            'nama': 'Admin',
            'email': 'admin@example.test',
            'peran': 'SUPER_ADMIN',
            'fotoProfilUrl': 'https://cdn.example.test/avatar.png',
          },
        },
      );
      client.responses['DELETE /api/v1/auth/me/avatar'] = ApiResponse(
        statusCode: 200,
        body: <String, Object?>{
          'success': true,
          'data': <String, Object?>{
            'id': 1,
            'nama': 'Admin',
            'email': 'admin@example.test',
            'peran': 'SUPER_ADMIN',
            'fotoProfilUrl': null,
          },
        },
      );

      final Map<String, Object?> uploaded = await source.updatePhotoRaw(
        draft: const ProfilePhotoDraft(
          imageUrl: 'data:image/png;base64,AAAA',
        ),
      );
      expect(client.paths.first, '/api/v1/auth/me/avatar');
      expect(client.methods.first, 'POST');
      expect((uploaded['data'] as Map)['foto_profil'],
          'https://cdn.example.test/avatar.png');

      await source.updatePhotoRaw(draft: const ProfilePhotoDraft(remove: true));
      expect(client.paths.last, '/api/v1/auth/me/avatar');
      expect(client.methods.last, 'DELETE');

      final Map<String, Object?> prefs =
          await source.fetchNotificationPreferencesRaw();
      expect(prefs['success'], isTrue);
      expect(prefs['data'], isA<Map<Object?, Object?>>());
    });
  });

  test('HelpRemoteDataSource reads the existing public CMS endpoint', () async {
    final _FakeApiClient client = _FakeApiClient();
    client.responses['GET /api/public/cms/content/pusat_bantuan'] = ApiResponse(
      statusCode: 200,
      body: <String, Object?>{
        'success': true,
        'data': <String, Object?>{
          'key': 'pusat_bantuan',
          'konten': jsonEncode(<String, Object?>{
            'topics': <Object?>[
              <String, Object?>{
                'id': 'akun',
                'judul': 'Akun',
                'deskripsi': 'Panduan akun.',
                'unggulan': true,
                'articles': <Object?>[
                  <String, Object?>{
                    'id': 'ubah-profil',
                    'judul': 'Ubah profil',
                    'paragraf': <String>['Simpan nama dan email.'],
                  },
                ],
              },
            ],
          }),
        },
      },
    );
    final HelpRemoteDataSource source = HelpRemoteDataSource(client);

    final Map<String, Object?> topics = await source.fetchTopicsRaw();
    final Map<String, Object?> data = topics['data']! as Map<String, Object?>;
    final List<Object?> list = data['topics']! as List<Object?>;
    expect(client.paths.single, '/api/public/cms/content/pusat_bantuan');
    expect(client.authFlags.single, isFalse);
    expect((list.single as Map)['jumlah_artikel'], 1);

    final Map<String, Object?> article =
        await source.fetchArticleRaw('ubah-profil');
    expect((article['data']! as Map)['topik_id'], 'akun');
  });
}
