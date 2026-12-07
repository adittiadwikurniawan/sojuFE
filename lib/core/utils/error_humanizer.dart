/// Mengubah pesan error teknis (SocketException, HttpException, 5xx) menjadi
/// bahasa Indonesia yang ramah dan mudah dipahami pengguna.
class ErrorHumanizer {
  const ErrorHumanizer._();

  static String humanize(
    Object? error, {
    String fallback =
        'Terjadi kendala saat memproses permintaan. Silakan coba lagi.',
  }) {
    final raw = (error ?? '')
        .toString()
        .replaceFirst(RegExp(r'^Exception:\s*'), '')
        .trim();
    final lower = raw.toLowerCase();

    if (raw.isEmpty) return fallback;

    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('clientexception') ||
        lower.contains('network is unreachable') ||
        lower.contains('timed out')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.';
    }

    if (lower.contains('terlalu banyak') || lower.contains('429')) {
      return raw.contains('HTTP')
          ? 'Terlalu banyak percobaan. Silakan tunggu beberapa menit lalu coba lagi.'
          : raw;
    }

    if (lower.contains('formatexception') ||
        lower.contains('typeerror') ||
        lower.contains('nosuchmethoderror') ||
        lower.contains('internal server error') ||
        lower.contains('prisma') ||
        lower.startsWith('http ')) {
      return fallback;
    }

    return raw;
  }
}

/// Fungsi ringkas untuk memformat pesan error teknis menjadi ramah pengguna.
String humanizeError(
  Object? error, {
  String fallback =
      'Terjadi kendala saat memproses permintaan. Silakan coba lagi.',
}) =>
    ErrorHumanizer.humanize(error, fallback: fallback);
