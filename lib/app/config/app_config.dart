import 'package:flutter/foundation.dart';

/// Konfigurasi environment aplikasi.
///
/// Base URL API di-inject saat build (lihat `ARCHITECTURE.md` §2.6):
/// ```
/// flutter run --dart-define=API_BASE_URL=https://api.contoh.com/api/v1
/// ```
/// Token TIDAK boleh disimpan di sini maupun di source code.
class AppConfig {
  const AppConfig._();

  static const String _configuredApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Menormalkan `API_BASE_URL` menjadi origin bersih tanpa trailing `/` atau `/api/v1`.
  ///
  /// Mendukung baik bentuk origin (`http://localhost:4000`) maupun bentuk
  /// berakhiran `/api/v1` (`http://localhost:4000/api/v1`).
  static String normalizeApiOrigin(String rawUrl) {
    String normalized = rawUrl.trim();
    if (normalized.isEmpty) {
      return '';
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith('/api/v1')) {
      normalized =
          normalized.substring(0, normalized.length - '/api/v1'.length);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  /// Origin produksi default (proxy Vercel -> Render Backend + Aiven MySQL + R2).
  static const String defaultProductionOrigin =
      'https://1-web-f-kakdea-fn-b.vercel.app';

  /// Origin API tanpa prefix `/api/v1`.
  ///
  /// Prioritas resolusi:
  /// 1. `--dart-define=API_BASE_URL=...` bila diberikan saat run/build.
  /// 2. Build rilis/profile & aplikasi mobile native (Android/iOS): otomatis
  ///    terhubung ke backend produksi (`defaultProductionOrigin`).
  /// 3. Web lokal (`flutter run -d chrome`): turunkan host web + `:4000` agar
  ///    bebas CORS lintas-origin saat debugging lokal.
  /// 4. Desktop debug (macOS/Linux/Windows): `http://localhost:4000`.
  static String get apiOrigin {
    if (_configuredApiBaseUrl.isNotEmpty) {
      return normalizeApiOrigin(_configuredApiBaseUrl);
    }
    if (kReleaseMode ||
        kProfileMode ||
        (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS))) {
      return defaultProductionOrigin;
    }
    if (kIsWeb) {
      // Saat web dibuka dari HP lewat IP LAN, `localhost` akan menunjuk ke HP.
      // Turunkan host dari URL web supaya backend tetap di komputer yang sama.
      final Uri webBase = Uri.base;
      if (webBase.host.isNotEmpty) {
        final String scheme = webBase.scheme == 'https' ? 'https' : 'http';
        return '$scheme://${webBase.host}:4000';
      }
    }
    return 'http://localhost:4000';
  }

  /// Base URL REST API, selalu berakhir dengan prefix `/api/v1`.
  static String get apiBaseUrl {
    final String origin = apiOrigin;
    if (origin.isEmpty) {
      return '';
    }
    return '$origin/api/v1';
  }

  /// Apakah base URL API sudah tersedia.
  static bool get hasApiBaseUrl => apiBaseUrl.isNotEmpty;

  /// Apakah aplikasi berjalan dalam mode rilis namun masih mengarah ke localhost/10.0.2.2.
  static bool get isUsingLocalDefaultInRelease {
    if (!kReleaseMode) return false;
    final String lower = apiOrigin.toLowerCase();
    return lower.contains('localhost') ||
        lower.contains('127.0.0.1') ||
        lower.contains('10.0.2.2');
  }

  /// Apakah origin API menggunakan protokol HTTPS produksi.
  static bool get isHttpsApi => apiOrigin.toLowerCase().startsWith('https://');

  /// OAuth Web Client ID untuk Google Sign-In dan verifikasi backend.
  ///
  /// Isi lewat:
  /// ```
  /// flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=...apps.googleusercontent.com
  /// ```
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  /// OAuth iOS Client ID untuk Google Sign-In di iOS.
  ///
  /// Isi lewat:
  /// ```
  /// flutter run --dart-define=GOOGLE_IOS_CLIENT_ID=...apps.googleusercontent.com
  /// ```
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );
}
