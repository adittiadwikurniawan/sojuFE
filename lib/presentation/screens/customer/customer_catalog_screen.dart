// lib/presentation/screens/customer/customer_catalog_screen.dart
//
// Tab 1 Pelanggan (Etalase Menu & Promo Terpadu):
// - Header sapaan + tombol Notifikasi / Masuk (bila tamu)
// - Hero Promo SOJU Biru + Live Countdown otomatis (fallback banner kuliner bersih)
// - Pencarian menu + 3 pil filter nyata (`Semua`, `Sedang Promo`, `Unggulan`)
// - Grid 2 kolom foto utuh, harga coret promo, tombol `+` cepat
// - FloatingCartBar melayang di bawah yang membuka CustomerCartSheet / Checkout

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../../core/utils/error_humanizer.dart';
import '../../../domain/entities/auth_session_entity.dart';
import '../../../domain/entities/storefront_entity.dart';
import '../../providers/storefront/customer_cart_controller.dart';
import '../../providers/storefront/customer_catalog_controller.dart';
import '../../utils/format.dart';
import '../../widgets/feedback/page_error_card.dart';
import 'widgets/customer_cart_sheet.dart';
import 'widgets/floating_cart_bar.dart';
import 'widgets/product_detail_sheet.dart';
import 'widgets/storefront_widgets.dart';

enum _MenuFilter { semua, promo, unggulan }

/// Layar utama Menu & Etalase Pelanggan (`Tab 1`).
class CustomerCatalogScreen extends StatefulWidget {
  const CustomerCatalogScreen({
    super.key = const Key('customer_menu_screen'),
    this.catalogController,
    this.catalogControllerFactory,
    required this.cartController,
    this.user,
    this.onOpenCart,
    this.onCheckout,
    this.onRequireLogin,
    this.onNotificationTap,
  }) : assert(
          catalogController != null || catalogControllerFactory != null,
          'Berikan catalogController atau catalogControllerFactory.',
        );

  final CustomerCatalogController? catalogController;
  final CustomerCatalogController Function()? catalogControllerFactory;
  final CustomerCartController cartController;
  final AuthUser? user;
  final VoidCallback? onOpenCart;
  final VoidCallback? onCheckout;
  final VoidCallback? onRequireLogin;
  final VoidCallback? onNotificationTap;

  @override
  State<CustomerCatalogScreen> createState() => _CustomerCatalogScreenState();
}

class _CustomerCatalogScreenState extends State<CustomerCatalogScreen> {
  late final CustomerCatalogController _catalog;
  late final bool _ownsCatalog;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();
  _MenuFilter _selectedFilter = _MenuFilter.semua;

  @override
  void initState() {
    super.initState();
    _ownsCatalog = widget.catalogController == null;
    _catalog = widget.catalogController ?? widget.catalogControllerFactory!();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _catalog.load();
      if (widget.cartController.status == CartStatus.initial) {
        widget.cartController.load();
      }
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _countdownTimer?.cancel();
    _searchController.dispose();
    if (_ownsCatalog) _catalog.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _catalog.load(search: value);
    });
  }

  List<CatalogProduct> _applyFilter(List<CatalogProduct> all) {
    switch (_selectedFilter) {
      case _MenuFilter.semua:
        return all;
      case _MenuFilter.promo:
        return all.where((CatalogProduct p) => p.hasPromoDiscount).toList();
      case _MenuFilter.unggulan:
        // Prioritaskan produk promo atau teratas bila belum ada penanda khusus
        final List<CatalogProduct> withPhoto = all
            .where((CatalogProduct p) =>
                p.hasPromoDiscount || (p.imageUrl?.isNotEmpty ?? false))
            .toList();
        return withPhoto.isNotEmpty ? withPhoto : all;
    }
  }

  CatalogProduct? _pickHeroPromo(List<CatalogProduct> all) {
    final List<CatalogProduct> promos =
        all.where((CatalogProduct p) => p.hasPromoDiscount).toList();
    if (promos.isEmpty) return null;
    promos.sort((CatalogProduct a, CatalogProduct b) {
      final int aPct = a.promo?.persenDiskon ?? 0;
      final int bPct = b.promo?.persenDiskon ?? 0;
      return bPct.compareTo(aPct);
    });
    return promos.first;
  }

  Future<void> _openDetail(CatalogProduct product) async {
    final ProductSelection? selection =
        await showProductDetailSheet(context, product);
    if (selection == null || !mounted) return;

    final bool ok = await widget.cartController.addProduct(
      product,
      variant: selection.variant,
      quantity: selection.quantity,
      note: selection.note,
    );
    if (!mounted) return;
    _handleCartFeedback(ok, product.name);
  }

  Future<void> _quickAdd(CatalogProduct product) async {
    if (product.hasVariants) {
      await _openDetail(product);
      return;
    }
    final bool ok = await widget.cartController.addProduct(product);
    if (!mounted) return;
    _handleCartFeedback(ok, product.name);
  }

  void _handleCartFeedback(bool ok, String productName) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: SojuColors.brandNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            '$productName ditambahkan ke keranjang.',
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontWeight: FontWeight.w600,
            ),
          ),
          action: SnackBarAction(
            label: 'Keranjang',
            textColor: const Color(0xFF93C5FD),
            onPressed: _openCartOverlay,
          ),
        ),
      );
      return;
    }

    if (widget.cartController.requiresLogin) {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: SojuColors.brandNavy,
          content: const Text(
            'Masuk terlebih dahulu untuk menyimpan pesanan ke keranjang.',
          ),
          action: widget.onRequireLogin == null
              ? null
              : SnackBarAction(
                  label: 'Masuk',
                  textColor: const Color(0xFF93C5FD),
                  onPressed: widget.onRequireLogin!,
                ),
        ),
      );
      widget.onRequireLogin?.call();
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SojuColors.expense,
        content: Text(
          humanizeError(
            widget.cartController.syncError,
            fallback: 'Gagal menambahkan ke keranjang.',
          ),
        ),
      ),
    );
  }

  void _openCartOverlay() {
    if (widget.onCheckout != null) {
      showCustomerCartSheet(
        context,
        cartController: widget.cartController,
        onCheckout: widget.onCheckout!,
        onRequireLogin: widget.onRequireLogin,
      );
      return;
    }
    widget.onOpenCart?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SojuColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildTopHeader(),
            Expanded(
              child: Stack(
                children: <Widget>[
                  ListenableBuilder(
                    listenable: _catalog,
                    builder: (BuildContext context, _) => _buildBody(),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: FloatingCartBar(
                      cartController: widget.cartController,
                      onTap: _openCartOverlay,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    final String firstName =
        (widget.user?.name ?? '').trim().split(RegExp(r'\s+')).first;
    final bool isGuest = widget.user == null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: SojuColors.surface,
        border: Border(bottom: BorderSide(color: SojuColors.hairline)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Icon(
                  CupertinoIcons.bag_fill,
                  size: 18,
                  color: SojuColors.brandNavy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isGuest ? 'Menu SOJU' : 'Halo, $firstName!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      isGuest
                          ? 'Menu SOJU • Frozen Food & Kuliner Harian'
                          : 'Menu SOJU • Mau pesan apa hari ini?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11.5,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onNotificationTap != null)
                IconButton(
                  key: const Key('customer_menu_notifications_btn'),
                  onPressed: widget.onNotificationTap,
                  tooltip: 'Notifikasi',
                  icon: const Icon(
                    CupertinoIcons.bell,
                    size: 21,
                    color: SojuColors.ink,
                  ),
                ),
              if (isGuest && widget.onRequireLogin != null)
                FilledButton(
                  key: const Key('customer_menu_login_btn'),
                  onPressed: widget.onRequireLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: SojuColors.brandNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Masuk',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('customer_catalog_search'),
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari dimsum, gyoza, nugget, atau varian...',
              hintStyle: const TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13.5,
                color: SojuColors.inputHint,
              ),
              prefixIcon: const Icon(
                CupertinoIcons.search,
                size: 18,
                color: SojuColors.inkMuted,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 18,
                        color: SojuColors.inkMuted,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
              filled: true,
              fillColor: SojuColors.canvas,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: SojuColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: SojuColors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: SojuColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_catalog.status) {
      case CatalogStatus.initial:
      case CatalogStatus.loading:
        return const Center(
          child: CircularProgressIndicator(color: SojuColors.primary),
        );
      case CatalogStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PageErrorCard(
                  title: 'Menu gagal dimuat',
                  message: _catalog.errorMessage ??
                      'Periksa koneksi internet lalu coba muat ulang.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('customer_catalog_retry'),
                  onPressed: () => _catalog.load(search: _catalog.search),
                  style: FilledButton.styleFrom(
                    backgroundColor: SojuColors.brandNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.refresh, size: 16),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );
      case CatalogStatus.loaded:
      case CatalogStatus.empty:
        final List<CatalogProduct> all = _catalog.products;
        final List<CatalogProduct> filtered = _applyFilter(all);
        final CatalogProduct? heroPromo = _pickHeroPromo(all);
        final int promoCount =
            all.where((CatalogProduct p) => p.hasPromoDiscount).length;

        return RefreshIndicator(
          color: SojuColors.primary,
          onRefresh: () => _catalog.load(search: _catalog.search),
          child: CustomScrollView(
            key: const Key('customer_catalog_list'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              // 1. Hero Promo Biru SOJU + Live Countdown
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: heroPromo != null
                      ? _HeroPromoCard(
                          product: heroPromo,
                          now: _now,
                          onTap: () => _openDetail(heroPromo),
                        )
                      : _HeroBrandFallbackCard(
                          totalProducts: all.length,
                          onOrderTap: all.isEmpty
                              ? null
                              : () => _openDetail(all.first),
                        ),
                ),
              ),

              // 2. 3 Pil Filter Nyata: Semua | Sedang Promo | Unggulan
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        _FilterChipPill(
                          key: const Key('menu_filter_semua'),
                          label: 'Semua (${all.length})',
                          selected: _selectedFilter == _MenuFilter.semua,
                          icon: CupertinoIcons.square_grid_2x2,
                          onTap: () =>
                              setState(() => _selectedFilter = _MenuFilter.semua),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipPill(
                          key: const Key('menu_filter_promo'),
                          label: promoCount > 0
                              ? 'Sedang Promo ($promoCount)'
                              : 'Sedang Promo',
                          selected: _selectedFilter == _MenuFilter.promo,
                          icon: CupertinoIcons.tag_fill,
                          onTap: () =>
                              setState(() => _selectedFilter = _MenuFilter.promo),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipPill(
                          key: const Key('menu_filter_unggulan'),
                          label: 'Unggulan',
                          selected: _selectedFilter == _MenuFilter.unggulan,
                          icon: CupertinoIcons.star_fill,
                          onTap: () => setState(
                            () => _selectedFilter = _MenuFilter.unggulan,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Grid Produk 2 Kolom atau State Kosong
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              color: SojuColors.field,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.search,
                              size: 26,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedFilter == _MenuFilter.promo
                                ? 'Belum ada menu promo aktif saat ini'
                                : 'Menu tidak ditemukan',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SojuColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Coba kata kunci lain atau pilih filter Semua untuk melihat seluruh menu SOJU.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 12.5,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (BuildContext context, int index) {
                        final CatalogProduct product = filtered[index];
                        return _MenuProductCard(
                          product: product,
                          onTap: () => _openDetail(product),
                          onQuickAdd: () => _quickAdd(product),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          ),
        );
    }
  }
}

class _HeroPromoCard extends StatelessWidget {
  const _HeroPromoCard({
    required this.product,
    required this.now,
    required this.onTap,
  });

  final CatalogProduct product;
  final DateTime now;
  final VoidCallback onTap;

  String? _formatCountdown() {
    final DateTime? end = product.promo?.berlakuSampai;
    if (end == null) return null;
    final Duration diff = end.difference(now);
    if (diff.isNegative) return null;
    final int days = diff.inDays;
    final int hours = diff.inHours % 24;
    final int mins = diff.inMinutes % 60;
    final int secs = diff.inSeconds % 60;
    String pad(int n) => n.toString().padLeft(2, '0');
    if (days > 0) {
      return '${days}h ${pad(hours)}:${pad(mins)}:${pad(secs)}';
    }
    return '${pad(hours)}:${pad(mins)}:${pad(secs)}';
  }

  @override
  Widget build(BuildContext context) {
    final CatalogProductPromo promo = product.promo!;
    final String? countdown = _formatCountdown();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF1E3A8A), Color(0xFF1565F5)],
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x281E3A8A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            promo.badgeLabel,
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (countdown != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  CupertinoIcons.clock_fill,
                                  size: 11,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  countdown,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.family,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Text(
                          formatRupiah(promo.hargaPromo),
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFDE68A),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formatRupiah(promo.hargaNormal),
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 11.5,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Color(0xFFBFDBFE),
                            color: Color(0xFFBFDBFE),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Pesan Sekarang',
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: SojuColors.brandNavy,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.arrow_right,
                            size: 13,
                            color: SojuColors.brandNavy,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              StorefrontProductImage(
                url: product.imageUrl,
                size: 92,
                radius: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBrandFallbackCard extends StatelessWidget {
  const _HeroBrandFallbackCard({
    required this.totalProducts,
    this.onOrderTap,
  });

  final int totalProducts;
  final VoidCallback? onOrderTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF1E3A8A), Color(0xFF1565F5)],
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'SOJU FnB • Siap Saji & Frozen',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Menu Segar Setiap Hari untuk Keluarga',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$totalProducts pilihan menu tersedia. Pesan praktis antar atau ambil di toko.',
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12,
                    color: Color(0xFFDBEAFE),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (onOrderTap != null) ...<Widget>[
            const SizedBox(width: 10),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                CupertinoIcons.sparkles,
                color: Color(0xFFFDE68A),
                size: 24,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    super.key,
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? SojuColors.brandNavy : SojuColors.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? SojuColors.brandNavy : SojuColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : SojuColors.inkMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : SojuColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuProductCard extends StatelessWidget {
  const _MenuProductCard({
    required this.product,
    required this.onTap,
    required this.onQuickAdd,
  });

  final CatalogProduct product;
  final VoidCallback onTap;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final CatalogProductPromo? promo = product.promo;

    return Material(
      color: SojuColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('customer_product_${product.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SojuColors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                flex: 11,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Container(
                      color: const Color(0xFFF1F5F9),
                      child: product.imageUrl != null &&
                              product.imageUrl!.trim().isNotEmpty
                          ? Image.network(
                              product.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(
                                  CupertinoIcons.photo,
                                  size: 32,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                CupertinoIcons.bag_fill,
                                size: 32,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                    ),
                    if (promo != null && product.hasPromoDiscount)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            promo.badgeLabel,
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.ink,
                          height: 1.2,
                        ),
                      ),
                      if (product.hasVariants) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          '${product.variants.length} varian',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 11,
                            color: SojuColors.inkMuted,
                          ),
                        ),
                      ],
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (product.hasPromoDiscount)
                                  Text(
                                    formatRupiah(promo!.hargaNormal),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 10.5,
                                      decoration: TextDecoration.lineThrough,
                                      color: SojuColors.inkMuted,
                                    ),
                                  ),
                                Text(
                                  formatRupiah(product.displayPrice),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.family,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: SojuColors.brandNavy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: SojuColors.brandNavy,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              key: Key('customer_quick_add_${product.id}'),
                              onTap: onQuickAdd,
                              borderRadius: BorderRadius.circular(10),
                              child: const SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(
                                  CupertinoIcons.plus,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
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
  }
}
