// lib/data/datasources/remote/profile_remote_datasource.dart
//
// Remote datasource Profil & Keamanan Akun Admin/Super Admin:
// - `GET /api/v1/auth/me`
// - `PATCH /api/v1/auth/me`
// - `POST /api/v1/auth/change-password`

import '../../../core/errors/app_failure.dart';
import '../../../core/services/api_client/api_client.dart';
import '../../../core/services/api_client/api_response.dart';
import '../../../domain/entities/profile_entity.dart';
import '../interfaces/profile_datasource.dart';

class ProfileRemoteDataSource implements ProfileDataSource {
  ProfileRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  static String _roleLabel(Object? rawRole) {
    return switch (rawRole?.toString().toUpperCase()) {
      'SUPER_ADMIN' => 'Super Admin',
      'ADMIN' => 'Admin',
      _ => 'Admin',
    };
  }

  Map<String, Object?> _normalizeUserMap(Map<Object?, Object?> data) {
    return <String, Object?>{
      'id': data['id']?.toString(),
      'nama': data['nama']?.toString() ?? data['name']?.toString(),
      'email': data['email']?.toString(),
      'no_telepon':
          data['noTelepon']?.toString() ?? data['no_telepon']?.toString() ?? '',
      'role': _roleLabel(data['peran'] ?? data['role']),
      if (data['foto_profil_asset'] != null)
        'foto_profil_asset': data['foto_profil_asset'],
      if (data['fotoProfilUrl'] != null) 'foto_profil': data['fotoProfilUrl'],
    };
  }

  @override
  Future<Map<String, Object?>> fetchProfileRaw() async {
    final Map<String, Object?> body =
        await _send(_apiClient.get('/api/v1/auth/me'));
    final Object? data = body['data'];
    if (data is! Map) throw const ParsingFailure();
    return <String, Object?>{
      ...body,
      'data': _normalizeUserMap(data),
    };
  }

  @override
  Future<Map<String, Object?>> updateProfileRaw({
    required ProfileUpdateDraft draft,
  }) async {
    final Map<String, Object?> body = await _send(
      _apiClient.patch(
        '/api/v1/auth/me',
        body: <String, Object?>{
          'nama': draft.name,
          'email': draft.email,
        },
      ),
    );
    final Object? data = body['data'];
    if (data is! Map) throw const ParsingFailure();
    return <String, Object?>{
      ...body,
      'data': _normalizeUserMap(data),
    };
  }

  @override
  Future<Map<String, Object?>> updatePhotoRaw({
    required ProfilePhotoDraft draft,
  }) async {
    throw const ServerFailure(
      statusCode: 501,
      message: 'Backend belum menyediakan sinkronisasi foto profil.',
    );
  }

  @override
  Future<Map<String, Object?>> changePasswordRaw({
    required ChangePasswordDraft draft,
  }) async {
    final Map<String, Object?> body = await _send(
      _apiClient.post(
        '/api/v1/auth/change-password',
        body: <String, Object?>{
          'passwordLama': draft.currentPassword,
          'passwordBaru': draft.newPassword,
        },
      ),
    );
    return <String, Object?>{
      'success': true,
      'data': <String, Object?>{
        'message':
            body['message']?.toString() ?? 'Password berhasil diperbarui.',
      },
    };
  }

  @override
  Future<Map<String, Object?>> fetchNotificationPreferencesRaw() async {
    throw const ServerFailure(
      statusCode: 501,
      message: 'Backend belum menyediakan preferensi notifikasi tersimpan.',
    );
  }

  @override
  Future<Map<String, Object?>> updateNotificationPreferencesRaw({
    required NotificationPreferencesDraft draft,
  }) async {
    throw const ServerFailure(
      statusCode: 501,
      message: 'Backend belum menyediakan penyimpanan preferensi notifikasi.',
    );
  }

  Future<Map<String, Object?>> _send(Future<ApiResponse> request) async {
    final ApiResponse response;
    try {
      response = await request;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }

    final Object? raw = response.body;
    final Map<String, Object?>? body = raw is Map
        ? <String, Object?>{
            for (final MapEntry<Object?, Object?> e in raw.entries)
              e.key.toString(): e.value,
          }
        : null;

    final Object? message = body?['message'];
    final String? text =
        message is String && message.trim().isNotEmpty ? message.trim() : null;

    if (response.statusCode == 401) {
      throw UnauthorizedFailure(message: text);
    }
    if (!response.isSuccess) {
      throw ServerFailure(statusCode: response.statusCode, message: text);
    }
    if (body == null) {
      throw const ParsingFailure();
    }

    return body;
  }
}
