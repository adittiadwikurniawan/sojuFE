// lib/data/datasources/remote/notification_remote_datasource.dart
//
// Datasource notifikasi real-time untuk Admin (`/api/v1/notifications`)
// dan Pelanggan (`/api/customer/notifications`).

import '../../../core/errors/app_failure.dart';
import '../../../core/services/api_client/api_client.dart';
import '../../../core/services/api_client/api_response.dart';

class NotificationRemoteDataSource {
  const NotificationRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  String _basePath({required bool isCustomer}) =>
      isCustomer ? '/api/customer/notifications' : '/api/v1/notifications';

  Future<Map<String, Object?>> fetchNotifications({
    required bool isCustomer,
    int limit = 50,
  }) {
    return _map(
      _apiClient.get(
        _basePath(isCustomer: isCustomer),
        queryParameters: <String, String>{'limit': '$limit'},
      ),
    );
  }

  Future<Map<String, Object?>> markRead({
    required bool isCustomer,
    required int id,
  }) {
    return _map(
      _apiClient.patch(
        '${_basePath(isCustomer: isCustomer)}/$id/read',
        body: const <String, Object?>{},
      ),
    );
  }

  Future<Map<String, Object?>> markAllRead({required bool isCustomer}) {
    return _map(
      _apiClient.patch(
        '${_basePath(isCustomer: isCustomer)}/read-all',
        body: const <String, Object?>{},
      ),
    );
  }

  Future<Map<String, Object?>> _map(Future<ApiResponse> request) async {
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
