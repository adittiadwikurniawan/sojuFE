// lib/data/datasources/remote/help_remote_datasource.dart
//
// Pusat Bantuan diambil dari public CMS (`pusat_bantuan`) backend.

import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/api_client/api_client.dart';
import '../../../core/services/api_client/api_response.dart';
import '../interfaces/help_datasource.dart';

class HelpRemoteDataSource implements HelpDataSource {
  const HelpRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Map<String, Object?>> fetchTopicsRaw() async {
    final Map<String, Object?> cms = await _fetchHelpContent();
    final Object? rawTopics = cms['topics'];
    if (rawTopics is! List) {
      throw const ParsingFailure(
        message: 'Konten Pusat Bantuan belum memiliki daftar topik yang valid.',
      );
    }
    final List<Map<String, Object?>> topics = <Map<String, Object?>>[];
    for (final Object? rawTopic in rawTopics) {
      if (rawTopic is! Map) continue;
      final Map<String, Object?> topic = _asMap(rawTopic);
      final Object? articles = topic['articles'];
      topics.add(<String, Object?>{
        ...topic,
        'jumlah_artikel': articles is List ? articles.length : 0,
      });
    }
    return <String, Object?>{
      'success': true,
      'data': <String, Object?>{'topics': topics},
    };
  }

  @override
  Future<Map<String, Object?>> fetchArticleRaw(String id) async {
    final Map<String, Object?> cms = await _fetchHelpContent();
    final Object? rawTopics = cms['topics'];
    if (rawTopics is List) {
      for (final Object? rawTopic in rawTopics) {
        if (rawTopic is! Map) continue;
        final Map<String, Object?> topic = _asMap(rawTopic);
        final Object? rawArticles = topic['articles'];
        if (rawArticles is! List) continue;
        for (final Object? rawArticle in rawArticles) {
          if (rawArticle is! Map) continue;
          final Map<String, Object?> article = _asMap(rawArticle);
          if (article['id']?.toString() != id) continue;
          return <String, Object?>{
            'success': true,
            'data': <String, Object?>{
              ...article,
              'topik_id': topic['id']?.toString() ?? '',
            },
          };
        }
      }
    }
    return <String, Object?>{
      'success': false,
      'message': 'Artikel bantuan tidak ditemukan.',
    };
  }

  Future<Map<String, Object?>> _fetchHelpContent() async {
    final Map<String, Object?> response = await _send(
      _apiClient.get(
        '/api/public/cms/content/pusat_bantuan',
        authenticated: false,
      ),
    );
    final Object? rawData = response['data'];
    if (rawData is! Map) throw const ParsingFailure();
    final Map<String, Object?> record = _asMap(rawData);
    final Object? rawContent = record['konten'];
    if (rawContent is Map) return _asMap(rawContent);
    if (rawContent is String) {
      final Object? decoded;
      try {
        decoded = jsonDecode(rawContent);
      } on FormatException {
        throw const ParsingFailure(
          message: 'Format konten Pusat Bantuan dari server tidak valid.',
        );
      }
      if (decoded is Map) return _asMap(decoded);
    }
    throw const ParsingFailure(
      message: 'Konten Pusat Bantuan dari server kosong atau tidak valid.',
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
    final Map<String, Object?>? body = raw is Map ? _asMap(raw) : null;
    final Object? rawMessage = body?['message'];
    final String? message = rawMessage is String && rawMessage.trim().isNotEmpty
        ? rawMessage.trim()
        : null;
    if (response.statusCode == 401) {
      throw UnauthorizedFailure(message: message);
    }
    if (!response.isSuccess) {
      throw ServerFailure(statusCode: response.statusCode, message: message);
    }
    if (body == null) throw const ParsingFailure();
    return body;
  }

  static Map<String, Object?> _asMap(Map raw) => <String, Object?>{
        for (final MapEntry<Object?, Object?> entry in raw.entries)
          entry.key.toString(): entry.value,
      };
}
