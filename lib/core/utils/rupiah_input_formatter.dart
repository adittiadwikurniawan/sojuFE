import 'package:flutter/services.dart';

/// Formatter input angka Rupiah dengan pemisah ribuan titik otomatis
/// (mis. `20000` → `20.000`, `1500000` → `1.500.000`) dan batas maksimal aman.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter({this.maxValue = defaultMaxValue});

  static const int defaultMaxValue = 999999999;

  final int maxValue;

  /// Memformat string digit mentah menjadi format ribuan Indonesia (`20.000`).
  static String formatDigits(String raw, {int? maxValue}) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return '';
    }
    String normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (maxValue != null) {
      final int? parsed = int.tryParse(normalized);
      if (parsed == null || parsed > maxValue) {
        normalized = maxValue.toString();
      }
    }
    return normalized.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  /// Mengambil nilai integer bersih dari teks terformat (`20.000` → `20000`).
  static int parseDigits(String formatted) {
    final String clean = formatted.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(clean) ?? 0;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String formatted = formatDigits(newValue.text, maxValue: maxValue);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
