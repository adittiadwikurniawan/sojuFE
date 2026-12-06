// lib/presentation/screens/customer/customer_payment_verification_screen.dart
//
// Layar khusus "Menunggu Verifikasi Pembayaran" -> "Pembayaran Berhasil"
// setelah terverifikasi nyata dari Midtrans Sandbox Simulator / Status API.

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/result.dart';
import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../../data/data_providers.dart';
import '../../../domain/entities/customer_order_entity.dart';
import '../../utils/external_launcher.dart';
import '../../utils/format.dart';

typedef CustomerPaymentSyncCallback = Future<CustomerOrder?> Function(
  int orderId, {
  bool silent,
});

class CustomerPaymentVerificationScreen extends StatefulWidget {
  const CustomerPaymentVerificationScreen({
    super.key,
    required this.initialOrder,
    this.syncPayment,
    this.onViewOrders,
    this.onBrowseMenu,
    this.enableAutoPoll = true,
  });

  final CustomerOrder initialOrder;
  final CustomerPaymentSyncCallback? syncPayment;
  final VoidCallback? onViewOrders;
  final VoidCallback? onBrowseMenu;
  final bool enableAutoPoll;

  @override
  State<CustomerPaymentVerificationScreen> createState() =>
      _CustomerPaymentVerificationScreenState();
}

class _CustomerPaymentVerificationScreenState
    extends State<CustomerPaymentVerificationScreen>
    with WidgetsBindingObserver {
  static const String _kSimulatorUrl = 'https://simulator.sandbox.midtrans.com/';

  late CustomerOrder _order;
  Timer? _pollTimer;
  Timer? _countdownTimer;
  bool _checking = false;
  bool _pollInFlight = false;
  String? _statusMessage;
  DateTime _now = DateTime.now();

  bool get _isPaid => _order.isPaid;

  bool get _isExpiredOrFailed =>
      _order.paymentStatus == CustomerPaymentStatus.expired ||
      _order.paymentStatus == CustomerPaymentStatus.failed ||
      _order.status == CustomerOrderStatus.dibatalkan;

  bool get _isPending => !_isPaid && !_isExpiredOrFailed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _order = widget.initialOrder;
    _startTimersIfNeeded();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _startTimersIfNeeded() {
    if (!_isPending) {
      _pollTimer?.cancel();
      _countdownTimer?.cancel();
      return;
    }

    if (widget.enableAutoPoll && _order.paymentExpiredAt != null) {
      _countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _now = DateTime.now());
      });
    }

    final bool canAutoPoll = widget.enableAutoPoll &&
        (widget.syncPayment != null || DataProviders.hasApiClient);
    if (!canAutoPoll || _pollTimer != null) return;

    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted || !_isPending || _pollInFlight) return;
      _pollInFlight = true;
      try {
        await _verifyPayment(silent: true);
      } finally {
        _pollInFlight = false;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && _isPending) {
      _verifyPayment(silent: true);
    }
  }

  Future<void> _verifyPayment({bool silent = false}) async {
    if (!mounted) return;
    if (!silent) {
      setState(() => _checking = true);
    }

    try {
      CustomerOrder? updated;
      if (widget.syncPayment != null) {
        updated = await widget.syncPayment!(_order.id, silent: silent);
      } else if (DataProviders.hasApiClient) {
        final Result<CustomerOrder> result =
            await DataProviders.syncCustomerOrderPayment()(_order.id);
        if (result.isSuccess) {
          updated = result.valueOrNull;
        }
      }

      if (!mounted) return;
      if (updated != null) {
        setState(() {
          _order = updated!;
          if (_order.isPaid) {
            _statusMessage =
                'Pembayaran berhasil terverifikasi Lunas via Midtrans!';
          } else if (_isExpiredOrFailed) {
            _statusMessage =
                'Pembayaran kedaluwarsa atau dibatalkan oleh Midtrans.';
          } else if (!silent) {
            _statusMessage =
                'Belum terverifikasi Lunas. Pastikan Anda sudah menyelesaikan pembayaran di Midtrans Sandbox Simulator.';
          }
        });
        if (!_isPending) {
          _pollTimer?.cancel();
          _countdownTimer?.cancel();
        }
      } else if (!silent) {
        setState(() {
          _statusMessage =
              'Menunggu verifikasi dari Midtrans Sandbox Simulator. Coba lagi setelah klik Bayar di Simulator.';
        });
      }
    } catch (_) {
      if (!mounted || silent) return;
      setState(() {
        _statusMessage =
            'Gagal menghubungi server untuk cek verifikasi. Silakan coba lagi.';
      });
    } finally {
      if (mounted && !silent) {
        setState(() => _checking = false);
      }
    }
  }

  String _formatCountdown(DateTime? expiry) {
    if (expiry == null) return '';
    final Duration diff = expiry.difference(_now);
    if (diff.isNegative) return '00:00';
    final int mins = diff.inMinutes;
    final int secs = diff.inSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _copyOrderCode() async {
    final String ref = _order.midtransOrderId ?? _order.code;
    await Clipboard.setData(ClipboardData(text: ref));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Kode pesanan $ref berhasil disalin.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('customer_payment_verification_screen'),
      backgroundColor: SojuColors.homeBackground,
      appBar: AppBar(
        backgroundColor: SojuColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        leading: IconButton(
          key: const Key('payment_verification_back'),
          icon: const Icon(
            CupertinoIcons.back,
            size: 20,
            color: SojuColors.ink,
          ),
          onPressed: () {
            if (widget.onViewOrders != null) {
              widget.onViewOrders!.call();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(
          _isPaid
              ? 'Pembayaran Berhasil'
              : _isExpiredOrFailed
                  ? 'Status Pembayaran'
                  : 'Verifikasi Pembayaran',
          style: const TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: SojuColors.ink,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: _isPaid
              ? _buildSuccessState(context)
              : _isExpiredOrFailed
                  ? _buildFailedState(context)
                  : _buildWaitingState(context),
        ),
      ),
    );
  }

  Widget _buildWaitingState(BuildContext context) {
    final String orderRef = _order.midtransOrderId ?? _order.code;
    final String countdown = _formatCountdown(_order.paymentExpiredAt);
    final bool isSandbox =
        (_order.snapRedirectUrl ?? '').isEmpty ||
        (_order.snapRedirectUrl ?? '').contains('sandbox');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SojuColors.freeTableBlueBorder60),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Menunggu Verifikasi Pembayaran',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Selesaikan Pembayaran Anda',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: SojuColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Layar ini akan menunggu hingga pembayaran Anda terverifikasi oleh Midtrans (lewat Simulator Sandbox), lalu otomatis berubah menjadi Pembayaran Berhasil.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 13,
              height: 1.45,
              color: SojuColors.inkMuted,
            ),
          ),
          const SizedBox(height: 18),

          // Total & ID Pesanan
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SojuColors.hairline),
            ),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Flexible(
                      child: Text(
                        'Total Tagihan',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SojuColors.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        formatRupiah(_order.total),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: SojuColors.brandNavy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: SojuColors.hairline),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'ID Pesanan Midtrans',
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            orderRef,
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: SojuColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (countdown.isNotEmpty) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          countdown,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    OutlinedButton(
                      onPressed: _copyOrderCode,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        side: const BorderSide(color: SojuColors.hairline),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Salin',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.brandNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Langkah 1: Buka Pembayaran Midtrans
          _buildStepCard(
            number: '1',
            badgeColor: SojuColors.brandNavy,
            title: 'Pilih Metode di Midtrans',
            description:
                'Buka halaman Midtrans lalu pilih Virtual Account (BCA/BNI/BRI/Mandiri) atau QRIS untuk mendapatkan nomor bayar.',
            action: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                key: const Key('payment_open_midtrans'),
                onPressed: () =>
                    launchMidtransSnapUrl(context, _order.snapRedirectUrl),
                style: FilledButton.styleFrom(
                  backgroundColor: SojuColors.brandNavy,
                  foregroundColor: SojuColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(CupertinoIcons.creditcard, size: 17),
                label: const Text(
                  'Buka Pembayaran Midtrans',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),

          if (isSandbox) ...<Widget>[
            const SizedBox(height: 12),
            // Langkah 2: Simulator Midtrans Sandbox
            _buildStepCard(
              number: '2',
              badgeColor: const Color(0xFF1565F5),
              title: 'Bayar lewat Midtrans Sandbox Simulator',
              description:
                  'Buka Simulator Sandbox, pilih bank VA / QRIS yang sama, tempel nomor dari langkah 1, lalu klik Inquire → Pay.',
              action: SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  key: const Key('payment_open_simulator'),
                  onPressed: () =>
                      launchMidtransSnapUrl(context, _kSimulatorUrl),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SojuColors.brandNavy,
                    backgroundColor: const Color(0xFFEEF4FF),
                    side: const BorderSide(color: Color(0xFF1565F5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.arrow_up_right_square, size: 16),
                  label: const Text(
                    'Buka Simulator Midtrans Sandbox',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Langkah 3: Verifikasi Otomatis / Manual
          _buildStepCard(
            number: isSandbox ? '3' : '2',
            badgeColor: const Color(0xFF059669),
            title: 'Verifikasi Otomatis Tiap 3 Detik',
            description: _statusMessage ??
                'Kembali ke aplikasi setelah bayar di Simulator. Halaman ini otomatis mendeteksi status Lunas dari Midtrans.',
            action: SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                key: const Key('payment_check_status'),
                onPressed: _checking ? null : () => _verifyPayment(silent: false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF047857),
                  side: const BorderSide(color: Color(0xFF059669)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _checking
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF047857),
                        ),
                      )
                    : const Icon(CupertinoIcons.refresh, size: 16),
                label: Text(
                  _checking
                      ? 'Memeriksa ke Midtrans...'
                      : 'Saya Sudah Bayar • Cek Verifikasi',
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              if (widget.onViewOrders != null) {
                widget.onViewOrders!.call();
              } else {
                Navigator.of(context).maybePop();
              }
            },
            child: const Text(
              'Lihat Riwayat Pesanan',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: SojuColors.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState(BuildContext context) {
    final String methodLabel =
        (_order.paymentMethod ?? 'Midtrans').toUpperCase();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.check_mark_circled_solid,
                color: Color(0xFF059669),
                size: 40,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'TERVERIFIKASI MIDTRANS · SOJU FnB',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: Color(0xFF059669),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pembayaran Berhasil!',
            key: Key('payment_success_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: SojuColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pembayaran Anda telah terverifikasi. Pesanan sedang ${_order.status.label.toLowerCase()} dapur SOJU FnB.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 13.5,
              height: 1.45,
              color: SojuColors.inkMuted,
            ),
          ),
          const SizedBox(height: 20),

          // Struk Digital SOJU FnB
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FFFB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'STRUK DIGITAL SOJU FnB',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF065F46),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _order.code,
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF047857),
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFA7F3D0)),
                const SizedBox(height: 10),
                _receiptRow('Status Pembayaran', 'LUNAS ($methodLabel)', bold: true),
                const SizedBox(height: 6),
                _receiptRow('Penerima', _order.recipientName),
                if (_order.items.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFA7F3D0)),
                  const SizedBox(height: 10),
                  for (final CustomerOrderItem item in _order.items) ...<Widget>[
                    _receiptRow(
                      '${item.productName}${item.hasVariant ? ' (${item.variant})' : ''} × ${item.quantity}',
                      formatRupiah(item.subtotal),
                    ),
                    const SizedBox(height: 5),
                  ],
                ],
                const SizedBox(height: 6),
                const Divider(height: 1, color: Color(0xFFA7F3D0)),
                const SizedBox(height: 10),
                _receiptRow('Ongkos Kirim', 'Gratis (Rp 0)'),
                const SizedBox(height: 6),
                _receiptRow(
                  'Total Dibayar',
                  formatRupiah(_order.total),
                  bold: true,
                  large: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: FilledButton(
              key: const Key('payment_success_view_orders'),
              onPressed: () {
                if (widget.onViewOrders != null) {
                  widget.onViewOrders!.call();
                } else {
                  Navigator.of(context).maybePop(true);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: SojuColors.brandNavy,
                foregroundColor: SojuColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Lihat Pesanan Saya',
                style: TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (widget.onBrowseMenu != null) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                key: const Key('payment_success_browse_menu'),
                onPressed: widget.onBrowseMenu,
                style: OutlinedButton.styleFrom(
                  foregroundColor: SojuColors.brandNavy,
                  side: const BorderSide(color: SojuColors.hairline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Pesan Menu Lagi',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFailedState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.xmark_circle_fill,
                color: Color(0xFFDC2626),
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Pembayaran Kedaluwarsa / Dibatalkan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: SojuColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pesanan ${_order.code} tidak lagi menunggu pembayaran. Silakan buat pesanan baru dari menu.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 13.5,
              color: SojuColors.inkMuted,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: () {
                if (widget.onBrowseMenu != null) {
                  widget.onBrowseMenu!.call();
                } else if (widget.onViewOrders != null) {
                  widget.onViewOrders!.call();
                } else {
                  Navigator.of(context).maybePop();
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: SojuColors.brandNavy,
                foregroundColor: SojuColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Kembali ke Menu'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required String number,
    required Color badgeColor,
    required String title,
    required String description,
    required Widget action,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SojuColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: SojuColors.surface,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 12.5,
                        height: 1.4,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          action,
        ],
      ),
    );
  }

  Widget _receiptRow(
    String label,
    String value, {
    bool bold = false,
    bool large = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: large ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: const Color(0xFF064E3B),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: large ? 15 : 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: const Color(0xFF065F46),
          ),
        ),
      ],
    );
  }
}
