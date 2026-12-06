// lib/presentation/screens/customer/customer_checkout_screen.dart
//
// Layar checkout pesanan pelanggan SOJU (TASK-025).

import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../domain/entities/auth_session_entity.dart';
import '../../../../domain/entities/storefront_entity.dart';
import '../../../../data/data_providers.dart';
import '../../providers/customer/customer_checkout_controller.dart';
import '../../providers/storefront/customer_cart_controller.dart';
import '../../utils/format.dart';
import 'customer_payment_verification_screen.dart';

class CustomerCheckoutScreen extends StatefulWidget {
  const CustomerCheckoutScreen({
    super.key,
    required this.cartController,
    this.checkoutController,
    this.checkoutControllerFactory,
    this.user,
    this.onBack,
    this.onViewOrders,
    this.onBrowseMenu,
    this.onRequireLogin,
  });

  final CustomerCartController cartController;
  final CustomerCheckoutController? checkoutController;
  final CustomerCheckoutController Function()? checkoutControllerFactory;
  final AuthUser? user;
  final VoidCallback? onBack;
  final VoidCallback? onViewOrders;
  final VoidCallback? onBrowseMenu;
  final VoidCallback? onRequireLogin;

  @override
  State<CustomerCheckoutScreen> createState() => _CustomerCheckoutScreenState();
}

class _CustomerCheckoutScreenState extends State<CustomerCheckoutScreen> {
  CustomerCheckoutController? _internalController;
  late final TextEditingController _addressTextController;
  late final TextEditingController _voucherTextController;

  CustomerCheckoutController get _controller =>
      widget.checkoutController ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.checkoutController == null) {
      _internalController = widget.checkoutControllerFactory?.call() ??
          CustomerCheckoutController(
            checkoutOrder: DataProviders.checkoutCustomerOrder(),
            previewCheckout: DataProviders.previewCustomerCheckout,
          );
    }

    final String initialAddr =
        _controller.deliveryAddress.isNotEmpty
            ? _controller.deliveryAddress
            : (widget.user?.address ?? '');
    _addressTextController = TextEditingController(text: initialAddr);
    _voucherTextController = TextEditingController(text: _controller.voucherCode);
    if (_controller.deliveryAddress.isEmpty && initialAddr.isNotEmpty) {
      _controller.setDeliveryAddress(initialAddr);
    }
    if (widget.cartController.items.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.loadPricingPreview(items: widget.cartController.items);
      });
    }
  }

  @override
  void dispose() {
    _addressTextController.dispose();
    _voucherTextController.dispose();
    _internalController?.dispose();
    super.dispose();
  }

  Future<void> _applyVoucher([String? codeOverride]) async {
    final String code =
        (codeOverride ?? _voucherTextController.text).trim().toUpperCase();
    _voucherTextController.text = code;
    await _controller.applyVoucher(
      code,
      items: widget.cartController.items,
    );
  }

  Future<void> _clearVoucher() async {
    _voucherTextController.clear();
    await _controller.clearVoucher(items: widget.cartController.items);
  }

  Future<void> _handleCheckout() async {
    final bool success = await _controller.submitCheckout(
      cartController: widget.cartController,
      addressOverride: _addressTextController.text,
    );

    if (!success &&
        mounted &&
        _controller.requiresLogin &&
        widget.onRequireLogin != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Sesi Anda berakhir. Silakan masuk kembali untuk melanjutkan checkout.',
            ),
          ),
        );
      widget.onRequireLogin!.call();
      return;
    }

    if (success && mounted) {
      final order = _controller.order;
      if (order != null && order.hasSnapUrl) {
        // Masuk ke layar khusus "Menunggu Verifikasi Pembayaran" dulu —
        // baru tampil "Pembayaran Berhasil!" setelah diverifikasi lewat Midtrans Sandbox Simulator.
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CustomerPaymentVerificationScreen(
              initialOrder: order,
              onViewOrders: () {
                Navigator.of(context).pop();
                widget.onViewOrders?.call();
              },
              onBrowseMenu: () {
                Navigator.of(context).pop();
                widget.onBrowseMenu?.call();
              },
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dibuat!'),
          backgroundColor: SojuColors.brandEmerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
      widget.onViewOrders?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        _controller,
        widget.cartController,
      ]),
      builder: (BuildContext context, _) {
        final CustomerCheckoutController checkout = _controller;
        final CustomerCartController cart = widget.cartController;

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double scale = (width > 480 ? 480 : width) / 430;

            return Scaffold(
              key: const Key('customer_checkout_screen'),
              backgroundColor: SojuColors.homeBackground,
              appBar: AppBar(
                backgroundColor: SojuColors.surface,
                elevation: 0,
                scrolledUnderElevation: 1,
                leading: IconButton(
                  key: const Key('customer_checkout_back'),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: SojuColors.ink,
                  ),
                  onPressed: widget.onBack,
                ),
                title: const Text(
                  'Checkout Pesanan',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SojuColors.ink,
                  ),
                ),
                centerTitle: true,
              ),
              body: SafeArea(
                child: cart.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 72,
                                height: 72,
                                decoration: const BoxDecoration(
                                  color: SojuColors.field,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 34,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Keranjang Kosong',
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SojuColors.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pilih menu favorit Anda terlebih dahulu sebelum melakukan checkout.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 13,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                              if (widget.onBrowseMenu != null) ...<Widget>[
                                const SizedBox(height: 20),
                                FilledButton(
                                  key: const Key('customer_checkout_empty_browse'),
                                  onPressed: widget.onBrowseMenu,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: SojuColors.primary,
                                    foregroundColor: SojuColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text('Lihat Menu'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20 * scale,
                          16 * scale,
                          20 * scale,
                          24 * scale,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            // Banner Galat jika ada
                            if (checkout.errorMessage != null) ...<Widget>[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: SojuColors.expense,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        checkout.errorMessage!,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.family,
                                          fontSize: 12.5,
                                          color: SojuColors.expense,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Bagian 1: Data Penerima & Alamat Pengiriman
                            _buildSectionHeader('Alamat Pengiriman'),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: SojuColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: SojuColors.hairline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  if (widget.user != null) ...<Widget>[
                                    Row(
                                      children: <Widget>[
                                        const Icon(
                                          Icons.person_outline_rounded,
                                          size: 18,
                                          color: SojuColors.inkMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${widget.user!.name} • ${widget.user!.phone ?? '-'}',
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: SojuColors.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(
                                      height: 1,
                                      color: SojuColors.hairline,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  const Text(
                                    'Alamat Lengkap Tujuan:',
                                    style: TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: SojuColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    key: const Key(
                                      'customer_checkout_address_input',
                                    ),
                                    controller: _addressTextController,
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      hintText:
                                          'Masukkan alamat jalan, RT/RW, nomor rumah, patokan...',
                                      hintStyle: const TextStyle(
                                        fontFamily: AppTypography.family,
                                        fontSize: 13,
                                        color: SojuColors.inkMuted,
                                      ),
                                      errorText: checkout.addressError,
                                      filled: true,
                                      fillColor: SojuColors.field,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.all(12),
                                    ),
                                    onChanged: checkout.setDeliveryAddress,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Bagian 2: Ringkasan Menu
                            _buildSectionHeader('Rincian Pesanan'),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: SojuColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: SojuColors.hairline),
                              ),
                              child: Column(
                                children: <Widget>[
                                  ...cart.items.map((CartItem item) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  item.name,
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        AppTypography.family,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: SojuColors.ink,
                                                  ),
                                                ),
                                                if (item.variant.isNotEmpty) ...<Widget>[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Varian: ${item.variant}',
                                                    style: const TextStyle(
                                                      fontFamily:
                                                          AppTypography.family,
                                                      fontSize: 12,
                                                      color:
                                                          SojuColors.primaryDeep,
                                                    ),
                                                  ),
                                                ],
                                                if (item.note.isNotEmpty) ...<Widget>[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Catatan: "${item.note}"',
                                                    style: const TextStyle(
                                                      fontFamily:
                                                          AppTypography.family,
                                                      fontSize: 12,
                                                      fontStyle: FontStyle.italic,
                                                      color: SojuColors.inkMuted,
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${item.quantity} × ${formatRupiah(item.price)}',
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        AppTypography.family,
                                                    fontSize: 12,
                                                    color: SojuColors.inkMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            formatRupiah(item.subtotal),
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: SojuColors.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                  const Divider(
                                    height: 1,
                                    color: SojuColors.hairline,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          'Subtotal (${cart.totalQuantity} item)',
                                          style: const TextStyle(
                                            fontFamily: AppTypography.family,
                                            fontSize: 13,
                                            color: SojuColors.inkMuted,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        formatRupiah(cart.totalPrice),
                                        style: const TextStyle(
                                          fontFamily: AppTypography.family,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: SojuColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Bagian 2.5: Voucher Toko SOJU
                            _buildSectionHeader('Voucher Toko SOJU'),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (BuildContext context) {
                                final CustomerCheckoutPricingPreview? preview =
                                    checkout.pricingPreview;
                                final List<CustomerAvailableVoucher>
                                    availableVouchers =
                                    preview?.availableVouchers ??
                                        const <CustomerAvailableVoucher>[];
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: SojuColors.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border:
                                        Border.all(color: SojuColors.hairline),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: TextField(
                                              key: const Key(
                                                'customer_checkout_voucher_input',
                                              ),
                                              controller:
                                                  _voucherTextController,
                                              textCapitalization:
                                                  TextCapitalization.characters,
                                              decoration: InputDecoration(
                                                hintText:
                                                    'Kode voucher, mis. SOJUHEMAT',
                                                hintStyle: const TextStyle(
                                                  fontFamily:
                                                      AppTypography.family,
                                                  fontSize: 13,
                                                  color: SojuColors.inkMuted,
                                                ),
                                                filled: true,
                                                fillColor: SojuColors.field,
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide.none,
                                                ),
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 11,
                                                ),
                                              ),
                                              onSubmitted: (_) =>
                                                  _applyVoucher(),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          SizedBox(
                                            height: 44,
                                            child: FilledButton(
                                              key: const Key(
                                                'customer_checkout_voucher_apply',
                                              ),
                                              onPressed:
                                                  checkout.isPreviewLoading
                                                      ? null
                                                      : () => _applyVoucher(),
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    SojuColors.brandNavy,
                                                foregroundColor:
                                                    SojuColors.surface,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              child: Text(
                                                checkout.isPreviewLoading
                                                    ? 'Cek...'
                                                    : 'Pakai',
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTypography.family,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (checkout
                                              .voucherCode.isNotEmpty) ...<Widget>[
                                            const SizedBox(width: 6),
                                            IconButton(
                                              key: const Key(
                                                'customer_checkout_voucher_clear',
                                              ),
                                              tooltip: 'Hapus voucher',
                                              onPressed: _clearVoucher,
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                                color: SojuColors.inkMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (preview?.appliedVoucherCode !=
                                          null) ...<Widget>[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFECFDF5),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFA7F3D0),
                                            ),
                                          ),
                                          child: Text(
                                            'Voucher ${preview!.appliedVoucherCode} aktif • Hemat ${formatRupiah(preview.diskonVoucher)}',
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF047857),
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (preview?.voucherRejectionReason !=
                                              null &&
                                          checkout
                                              .voucherCode.isNotEmpty) ...<Widget>[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFFBEB),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFFDE68A),
                                            ),
                                          ),
                                          child: Text(
                                            preview!.voucherRejectionReason!,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (availableVouchers
                                          .isNotEmpty) ...<Widget>[
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Voucher tersedia:',
                                          style: TextStyle(
                                            fontFamily: AppTypography.family,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: SojuColors.inkMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: availableVouchers.map(
                                            (CustomerAvailableVoucher v) {
                                              final bool selected =
                                                  checkout.voucherCode ==
                                                      v.kode;
                                              final String benefit =
                                                  v.tipePotongan == 'PERSEN'
                                                      ? '${v.nilai}%'
                                                      : formatRupiah(v.nilai);
                                              return ActionChip(
                                                label: Text(
                                                  '${v.kode} · $benefit',
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppTypography.family,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: selected
                                                        ? SojuColors.surface
                                                        : SojuColors.brandNavy,
                                                  ),
                                                ),
                                                backgroundColor: selected
                                                    ? SojuColors.brandNavy
                                                    : SojuColors.blueSoft,
                                                side: const BorderSide(
                                                  color: SojuColors
                                                      .freeTableBlueBorder60,
                                                ),
                                                onPressed: () =>
                                                    _applyVoucher(v.kode),
                                              );
                                            },
                                          ).toList(growable: false),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 20),

                            // Bagian 3: Metode Pembayaran Midtrans Snap (Tanpa COD)
                            _buildSectionHeader('Metode Pembayaran'),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: SojuColors.blueSoft,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: SojuColors.freeTableBlueBorder60,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: SojuColors.brandNavy,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.verified_user_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          'Midtrans Snap (QRIS / VA / E-Wallet)',
                                          style: TextStyle(
                                            fontFamily: AppTypography.family,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: SojuColors.brandNavy,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'Setelah klik bayar, Anda akan masuk ke layar Menunggu Verifikasi Pembayaran untuk menyelesaikan via Simulator Midtrans Sandbox hingga terverifikasi Lunas.',
                                          style: TextStyle(
                                            fontFamily: AppTypography.family,
                                            fontSize: 12,
                                            height: 1.35,
                                            color: SojuColors.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Bagian 4: Ringkasan Pembayaran
                            _buildSectionHeader('Ringkasan Pembayaran'),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (BuildContext context) {
                                final CustomerCheckoutPricingPreview? preview =
                                    checkout.pricingPreview;
                                final int subtotalNormal =
                                    preview?.subtotalNormal ?? cart.totalPrice;
                                final int diskonPromo =
                                    preview?.diskonPromo ?? 0;
                                final int diskonVoucher =
                                    preview?.diskonVoucher ?? 0;
                                final int totalDiskon =
                                    preview?.totalDiskon ?? 0;
                                final int totalAkhir =
                                    preview?.totalAkhir ?? cart.totalPrice;
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: SojuColors.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border:
                                        Border.all(color: SojuColors.hairline),
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      _buildPriceRow(
                                        'Subtotal Menu',
                                        formatRupiah(subtotalNormal),
                                      ),
                                      if (diskonPromo > 0) ...<Widget>[
                                        const SizedBox(height: 8),
                                        _buildPriceRow(
                                          'Diskon Promo',
                                          '- ${formatRupiah(diskonPromo)}',
                                          valueColor: SojuColors.success,
                                        ),
                                      ],
                                      if (diskonVoucher > 0) ...<Widget>[
                                        const SizedBox(height: 8),
                                        _buildPriceRow(
                                          'Voucher ${preview?.appliedVoucherCode ?? checkout.voucherCode}',
                                          '- ${formatRupiah(diskonVoucher)}',
                                          valueColor: SojuColors.success,
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      _buildPriceRow(
                                        'Biaya Pengiriman',
                                        'Gratis',
                                        valueColor: SojuColors.success,
                                      ),
                                      const SizedBox(height: 12),
                                      const Divider(
                                        height: 1,
                                        color: SojuColors.hairline,
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: <Widget>[
                                          const Expanded(
                                            child: Text(
                                              'Total Pembayaran',
                                              style: TextStyle(
                                                fontFamily:
                                                    AppTypography.family,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: SojuColors.ink,
                                              ),
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: <Widget>[
                                              if (totalDiskon > 0)
                                                Text(
                                                  formatRupiah(subtotalNormal),
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        AppTypography.family,
                                                    fontSize: 12,
                                                    decoration: TextDecoration
                                                        .lineThrough,
                                                    color: SojuColors.inkMuted,
                                                  ),
                                                ),
                                              Text(
                                                formatRupiah(totalAkhir),
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTypography.family,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w800,
                                                  color: SojuColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 28),

                            // Tombol Submit Checkout
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                key: const Key('customer_checkout_button'),
                                onPressed: checkout.isLoading
                                    ? null
                                    : _handleCheckout,
                                style: FilledButton.styleFrom(
                                  backgroundColor: SojuColors.primary,
                                  foregroundColor: SojuColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: checkout.isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: SojuColors.surface,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          Icon(Icons.lock_outline_rounded,
                                              size: 18),
                                          SizedBox(width: 8),
                                          Text(
                                            'Bayar via Midtrans',
                                            style: TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: AppTypography.family,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: SojuColors.ink,
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    Color valueColor = SojuColors.ink,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 13,
              color: SojuColors.inkMuted,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
