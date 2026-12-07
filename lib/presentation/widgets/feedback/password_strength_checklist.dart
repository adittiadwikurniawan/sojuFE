import 'package:flutter/cupertino.dart';

/// Evaluasi kriteria keamanan kata sandi (min 8 karakter, huruf besar, angka, simbol).
class PasswordStrengthResult {
  const PasswordStrengthResult({
    required this.minLength,
    required this.hasUpper,
    required this.hasNumber,
    required this.hasSymbol,
  });

  final bool minLength;
  final bool hasUpper;
  final bool hasNumber;
  final bool hasSymbol;

  bool get isValid => minLength && hasUpper && hasNumber && hasSymbol;

  static PasswordStrengthResult evaluate(String password) {
    return PasswordStrengthResult(
      minLength: password.length >= 8,
      hasUpper: RegExp(r'[A-Z]').hasMatch(password),
      hasNumber: RegExp(r'\d').hasMatch(password),
      hasSymbol: RegExp(r'[^A-Za-z0-9]').hasMatch(password),
    );
  }
}

class PasswordStrengthChecklist extends StatelessWidget {
  const PasswordStrengthChecklist({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final res = PasswordStrengthResult.evaluate(password);
    final items = <(bool, String)>[
      (res.minLength, 'Minimal 8 karakter'),
      (res.hasUpper, 'Minimal 1 huruf besar (A-Z)'),
      (res.hasNumber, 'Minimal 1 angka (0-9)'),
      (res.hasSymbol, 'Minimal 1 simbol (!@#\$%^&*)'),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Syarat keamanan kata sandi:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        item.$1
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.circle,
                        size: 14,
                        color: item.$1
                            ? const Color(0xFF059669)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: item.$1
                                ? const Color(0xFF065F46)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
