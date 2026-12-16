// lib/data/datasources/remote/profile_remote_datasource.dart
//
// Remote datasource Profil & Keamanan Akun Admin/Super Admin:
// - `GET /api/v1/auth/me`
// - `PATCH /api/v1/auth/me`
// - `POST /api/v1/auth/change-password`

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../app/config/app_config.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/api_client/api_client.dart';
import '../../../core/services/api_client/api_response.dart';
import '../../../domain/entities/profile_entity.dart';
import '../interfaces/profile_datasource.dart';

class ProfileRemoteDataSource implements ProfileDataSource {
  ProfileRemoteDataSource(
    this._apiClient, {
    FlutterSecureStorage? localStorage,
  }) : _localStorage = localStorage ?? const FlutterSecureStorage();

  static const String _notifPrefStorageKey = 'soju_notif_preferences_v1';

  final ApiClient _apiClient;
  final FlutterSecureStorage _localStorage;
  Map<String, bool> _cachedNotifPrefs = <String, bool>{
    'stok_menipis': true,
    'selisih_kas': true,
    'transaksi_harian': true,
  };

  static String _roleLabel(Object? rawRole) {
    return switch (rawRole?.toString().toUpperCase()) {
      'SUPER_ADMIN' => 'Super Admin',
      'ADMIN' => 'Admin',
      _ => 'Admin',
    };
  }

  static String? _resolveAvatarUrl(Object? raw) {
    final String? clean = raw?.toString().trim();
    if (clean == null || clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    final String origin = AppConfig.apiOrigin.trim().replaceAll(RegExp(r'/+$'), '');
    if (origin.isEmpty) return clean;
    return clean.startsWith('/') ? '$origin$clean' : '$origin/$clean';
  }

  Map<String, Object?> _normalizeUserMap(Map<Object?, Object?> data) {
    final String? resolvedAvatar = _resolveAvatarUrl(
      data['fotoProfilUrl'] ?? data['foto_profil_url'] ?? data['foto_profil'],
    );
    return <String, Object?>{
      'id': data['id']?.toString(),
      'nama': data['nama']?.toString() ?? data['name']?.toString(),
      'email': data['email']?.toString(),
      'no_telepon':
          data['noTelepon']?.toString() ?? data['no_telepon']?.toString() ?? '',
      'role': _roleLabel(data['peran'] ?? data['role']),
      if (data['foto_profil_asset'] != null)
        'foto_profil_asset': data['foto_profil_asset'],
      if (resolvedAvatar != null) 'foto_profil': resolvedAvatar,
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
          'noTelepon': draft.phone,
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
    final Map<String, Object?> body;
    if (draft.remove) {
      body = await _send(_apiClient.delete('/api/v1/auth/me/avatar'));
    } else {
      final String? imageData = draft.imageUrl?.trim();
      if (imageData == null || imageData.isEmpty) {
        throw const EnvelopeFailure(message: 'Pilih foto terlebih dahulu.');
      }
      body = await _send(
        _apiClient.post(
          '/api/v1/auth/me/avatar',
          body: <String, Object?>{'gambar': imageData},
        ),
      );
    }
    final Object? data = body['data'];
    if (data is! Map) throw const ParsingFailure();
    return <String, Object?>{
      ...body,
      'data': _normalizeUserMap(data),
    };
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
    try {
      final String? raw = await _localStorage.read(key: _notifPrefStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map) {
          _cachedNotifPrefs = <String, bool>{
            'stok_menipis': decoded['stok_menipis'] != false,
            'selisih_kas': decoded['selisih_kas'] != false,
            'transaksi_harian': decoded['transaksi_harian'] != false,
          };
        }
      }
    } catch (_) {
      // Fallback aman ke cache memori saat platform test tidak punya plugin storage.
    }
    return <String, Object?>{
      'success': true,
      'data': Map<String, Object?>.of(_cachedNotifPrefs),
    };
  }

  @override
  Future<Map<String, Object?>> updateNotificationPreferencesRaw({
    required NotificationPreferencesDraft draft,
  }) async {
    final Map<String, bool> next = <String, bool>{
      'stok_menipis': draft.stockLow,
      'selisih_kas': draft.cashDifference,
      'transaksi_harian': draft.dailyTransaction,
    };
    _cachedNotifPrefs = next;
    try {
      await _localStorage.write(
        key: _notifPrefStorageKey,
        value: jsonEncode(next),
      );
    } catch (_) {
      // Tetap tersimpan di cache sesi saat plugin secure storage tidak aktif di test.
    }
    return <String, Object?>{
      'success': true,
      'data': Map<String, Object?>.of(next),
    };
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
