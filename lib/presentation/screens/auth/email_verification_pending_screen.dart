import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';

/// Layar pasca-daftar 2 langkah sesuai alur konfirmasi email SOJU FnB:
/// 1) Sambutan: "Halo <Nama> / Selamat Datang di SOJU FnB" + tombol Lanjutkan.
/// 2) Konfirmasi: "Cek Email Kamu" + info tautan verifikasi + Lanjutkan & Kirim Ulang.
class EmailVerificationPendingScreen extends StatefulWidget {
  const EmailVerificationPendingScreen({
    super.key,
    required this.name,
    required this.email,
    required this.onContinue,
    this.onResend,
    this.initialStep = EmailVerificationStep.welcome,
  });

  final String name;
  final String email;
  final VoidCallback onContinue;
  final Future<String?> Function(String email)? onResend;
  final EmailVerificationStep initialStep;

  @override
  State<EmailVerificationPendingScreen> createState() =>
      _EmailVerificationPendingScreenState();
}

enum EmailVerificationStep {
  welcome,
  checkEmail,
}

class _EmailVerificationPendingScreenState
    extends State<EmailVerificationPendingScreen> {
  static const Color _primaryBlue = Color(0xFF1565F5);
  static const Color _inkDark = Color(0xFF111827);
  static const Color _inkMuted = Color(0xFF64748B);

  late EmailVerificationStep _step = widget.initialStep;
  bool _resending = false;
  int _cooldownSeconds = 0;
  String? _feedbackMessage;
  bool _isErrorFeedback = false;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  Future<void> _handleResend() async {
    final Future<String?> Function(String email)? resend = widget.onResend;
    if (resend == null || _resending || _cooldownSeconds > 0) {
      return;
    }

    setState(() {
      _resending = true;
      _feedbackMessage = null;
      _isErrorFeedback = false;
    });

    try {
      final String? msg = await resend(widget.email.trim());
      if (!mounted) return;
      setState(() {
        _feedbackMessage = (msg != null && msg.trim().isNotEmpty)
            ? msg.trim()
            : 'Tautan verifikasi baru telah dikirim ke ${widget.email}.';
        _isErrorFeedback = false;
      });
      _startCooldown();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _feedbackMessage = error.toString().replaceFirst('Exception: ', '').trim();
        if (_feedbackMessage!.isEmpty) {
          _feedbackMessage = 'Gagal mengirim ulang email verifikasi. Coba lagi nanti.';
        }
        _isErrorFeedback = true;
      });
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String displayName =
        widget.name.trim().isEmpty ? 'Pelanggan' : widget.name.trim();
    final String displayEmail =
        widget.email.trim().isEmpty ? 'email kamu' : widget.email.trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: _step == EmailVerificationStep.welcome
                  ? _buildWelcomeStep(displayName)
                  : _buildCheckEmailStep(displayEmail),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(String displayName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Spacer(),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 26,
              fontWeight: FontWeight.w400,
              height: 1.35,
              color: _inkDark,
            ),
            children: <InlineSpan>[
              const TextSpan(text: 'Halo '),
              TextSpan(
                text: displayName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 22,
              fontWeight: FontWeight.w400,
              height: 1.35,
              color: _inkDark,
            ),
            children: <InlineSpan>[
              TextSpan(text: 'Selamat Datang di '),
              TextSpan(
                text: 'SOJU FnB',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _primaryBlue,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            key: const Key('email_welcome_continue_button'),
            onPressed: () {
              setState(() => _step = EmailVerificationStep.checkEmail);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Lanjutkan'),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckEmailStep(String displayEmail) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const Spacer(),
        const Text(
          'Cek Email Kamu',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: _inkDark,
          ),
        ),
        const SizedBox(height: 12),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.6,
              color: _inkMuted,
            ),
            children: <InlineSpan>[
              const TextSpan(
                text: 'Kami telah mengirimkan tautan verifikasi ke ',
              ),
              TextSpan(
                text: displayEmail,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _inkDark,
                ),
              ),
              const TextSpan(
                text:
                    '.\nKlik tautan tersebut kapan saja untuk memverifikasi akunmu.',
              ),
            ],
          ),
        ),
        if (_feedbackMessage != null) ...<Widget>[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _isErrorFeedback
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isErrorFeedback
                    ? const Color(0xFFFECACA)
                    : const Color(0xFF86EFAC),
              ),
            ),
            child: Text(
              _feedbackMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13,
                height: 1.45,
                color: _isErrorFeedback
                    ? const Color(0xFFB91C1C)
                    : const Color(0xFF166534),
              ),
            ),
          ),
        ],
        const SizedBox(height: 36),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            key: const Key('email_check_continue_button'),
            onPressed: widget.onContinue,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Lanjutkan'),
          ),
        ),
        if (widget.onResend != null && widget.email.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: OutlinedButton(
              key: const Key('email_check_resend_button'),
              onPressed: (_resending || _cooldownSeconds > 0)
                  ? null
                  : _handleResend,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF334155),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(
                _resending
                    ? 'Mengirim ulang…'
                    : _cooldownSeconds > 0
                        ? 'Kirim ulang email ($_cooldownSeconds dtk)'
                        : 'Kirim ulang email verifikasi',
              ),
            ),
          ),
        ],
        const Spacer(),
      ],
    );
  }
}
