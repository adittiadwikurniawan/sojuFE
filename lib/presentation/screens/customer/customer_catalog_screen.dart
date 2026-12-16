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
import 'package:flutter/rendering.dart';

import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../../core/utils/error_humanizer.dart';
import '../../../domain/entities/auth_session_entity.dart';
import '../../../domain/entities/storefront_entity.dart';
import '../../providers/notifications/notifications_controller.dart';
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
  static const int _pageSize = 12;

  DateTime _now = DateTime.now();
  _MenuFilter _selectedFilter = _MenuFilter.semua;
  String _selectedCategory = 'Semua';
  int _visibleLimit = _pageSize;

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
    setState(() => _visibleLimit = _pageSize);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _catalog.load(search: value);
    });
  }

  static String _inferMenuCategory(CatalogProduct product) {
    final String lower = product.name.toLowerCase();
    if (lower.contains('dimsum')) return 'Dimsum';
    if (lower.contains('sosis')) return 'Sosis';
    if (lower.contains('bakso')) return 'Bakso';
    if (lower.contains('siomay')) return 'Siomay';
    if (lower.contains('nugget')) return 'Nugget';
    if (lower.contains('gyoza')) return 'Gyoza';
    return 'Lainnya';
  }

  List<String> _extractCategories(List<CatalogProduct> all) {
    final Set<String> found = <String>{};
    for (final CatalogProduct p in all) {
      found.add(_inferMenuCategory(p));
    }
    if (found.length <= 1) return const <String>[];
    final List<String> ordered = found.toList()
      ..sort((String a, String b) {
        if (a == 'Lainnya') return 1;
        if (b == 'Lainnya') return -1;
        return a.compareTo(b);
      });
    return <String>['Semua', ...ordered];
  }

  List<CatalogProduct> _applyFilter(List<CatalogProduct> all) {
    List<CatalogProduct> base;
    switch (_selectedFilter) {
      case _MenuFilter.semua:
        base = all;
      case _MenuFilter.promo:
        base = all
            .where((CatalogProduct p) => p.hasPromoDiscount || p.hasPromoBadge)
            .toList();
      case _MenuFilter.unggulan:
        final List<int> featuredIds =
            _catalog.heroBanner?.featuredProductIds ?? const <int>[];
        if (featuredIds.isNotEmpty) {
          final Set<int> idSet = featuredIds.toSet();
          base = all.where((CatalogProduct p) => idSet.contains(p.id)).toList();
        } else {
          // Pisahkan dari tab Promo: ambil maksimal 4 menu pilihan teratas bila
          // CMS produk_unggulan belum diatur.
          base = all.take(4).toList();
        }
    }
    if (_selectedCategory != 'Semua') {
      base = base
          .where((CatalogProduct p) => _inferMenuCategory(p) == _selectedCategory)
          .toList();
    }
    return base;
  }

  /// Mengembalikan daftar produk dengan promo `FLASH_SALE` yang masih aktif
  /// (belum melewati `berlakuSampai`), diurutkan dari diskon terbesar.
  List<CatalogProduct> _pickActiveFlashSales(
    List<CatalogProduct> all,
    DateTime now,
  ) {
    final List<CatalogProduct> flashSales = all.where((CatalogProduct p) {
      final CatalogProductPromo? promo = p.promo;
      if (promo == null || promo.diskonNominal <= 0) return false;
      if (promo.tipe.toUpperCase() != 'FLASH_SALE') return false;
      final DateTime? end = promo.berlakuSampai;
      if (end != null && !end.isAfter(now)) return false;
      return true;
    }).toList();
    flashSales.sort((CatalogProduct a, CatalogProduct b) {
      final int pct =
          (b.promo?.persenDiskon ?? 0).compareTo(a.promo?.persenDiskon ?? 0);
      if (pct != 0) return pct;
      return (b.promo?.diskonNominal ?? 0)
          .compareTo(a.promo?.diskonNominal ?? 0);
    });
    return flashSales.take(5).toList(growable: false);
  }

  /// Memilih produk unggulan untuk Slide Banner CMS (berdasarkan `produk_unggulan`
  /// CMS bila ada, atau fallback produk berfoto/pertama di katalog).
  CatalogProduct? _pickFeaturedProduct(
    List<CatalogProduct> all,
    StorefrontHeroBanner? heroBanner,
  ) {
    if (all.isEmpty) return null;
    final List<int> preferredIds =
        heroBanner?.featuredProductIds ?? const <int>[];
    for (final int id in preferredIds) {
      for (final CatalogProduct p in all) {
        if (p.id == id) return p;
      }
    }
    for (final CatalogProduct p in all) {
      if (p.imageUrl != null && p.imageUrl!.trim().isNotEmpty) return p;
    }
    return all.first;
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
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // Guard anti-RenderFlex overflow saat viewport menyusut ekstrem
            // (mis. Chrome DevTools resize / split-screen sangat kecil).
            if (constraints.maxHeight < 140 || constraints.maxWidth < 140) {
              return const SizedBox.shrink();
            }
            return Column(
              children: <Widget>[
                _buildTopHeader(),
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      ListenableBuilder(
                        listenable: Listenable.merge(<Listenable>[
                          _catalog,
                          widget.cartController,
                        ]),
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
            );
          },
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
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Image.asset(
                    'assets/images/soju_logo.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      CupertinoIcons.bag_fill,
                      size: 18,
                      color: SojuColors.brandNavy,
                    ),
                  ),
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
                ValueListenableBuilder<int>(
                  valueListenable: NotificationsController.customerUnreadCount,
                  builder: (BuildContext context, int unread, Widget? _) {
                    return IconButton(
                      key: const Key('customer_menu_notifications_btn'),
                      onPressed: widget.onNotificationTap,
                      tooltip: 'Notifikasi',
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          const Icon(
                            CupertinoIcons.bell,
                            size: 21,
                            color: SojuColors.ink,
                          ),
                          if (unread > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: SojuColors.alert,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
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
          child: SingleChildScrollView(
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
        final List<CatalogProduct> activeFlashSales =
            _pickActiveFlashSales(all, _now);
        final CatalogProduct? featuredProduct =
            _pickFeaturedProduct(all, _catalog.heroBanner);
        final int promoCount = all
            .where((CatalogProduct p) => p.hasPromoDiscount || p.hasPromoBadge)
            .length;
        final List<String> categories = _extractCategories(all);
        if (_selectedCategory != 'Semua' &&
            !categories.contains(_selectedCategory)) {
          _selectedCategory = 'Semua';
        }
        final int shownCount = filtered.length > _visibleLimit
            ? _visibleLimit
            : filtered.length;
        final bool hasMoreMenus = filtered.length > shownCount;

        return RefreshIndicator(
          color: SojuColors.primary,
          onRefresh: () => _catalog.load(search: _catalog.search),
          child: CustomScrollView(
            key: const Key('customer_catalog_list'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              // 1. Hero Banner Dinamis: Banner CMS saja (bila tanpa Flash Sale)
              //    atau Carousel gabungan Slide CMS + Slide Flash Sale aktif
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: _HeroBannerCarousel(
                    heroBanner: _catalog.heroBanner,
                    featuredProduct: featuredProduct,
                    totalProducts: all.length,
                    flashSaleProducts: activeFlashSales,
                    now: _now,
                    onSelectProduct: _openDetail,
                  ),
                ),
              ),

              // 2. Baris Kategori Ikon Horizontal ala Referensi UI: Semua | Promo | Unggulan
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _CategoryIconTile(
                          key: const Key('menu_filter_semua'),
                          label: 'Semua (${all.length})',
                          selected: _selectedFilter == _MenuFilter.semua,
                          icon: CupertinoIcons.square_grid_2x2_fill,
                          accentColor: SojuColors.primary,
                          onTap: () => setState(() {
                            _selectedFilter = _MenuFilter.semua;
                            _visibleLimit = _pageSize;
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CategoryIconTile(
                          key: const Key('menu_filter_promo'),
                          label: promoCount > 0
                              ? 'Promo ($promoCount)'
                              : 'Sedang Promo',
                          selected: _selectedFilter == _MenuFilter.promo,
                          icon: CupertinoIcons.flame_fill,
                          accentColor: const Color(0xFFDC2626),
                          badgeCount: promoCount,
                          onTap: () => setState(() {
                            _selectedFilter = _MenuFilter.promo;
                            _visibleLimit = _pageSize;
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CategoryIconTile(
                          key: const Key('menu_filter_unggulan'),
                          label: 'Unggulan',
                          selected: _selectedFilter == _MenuFilter.unggulan,
                          icon: CupertinoIcons.star_fill,
                          accentColor: const Color(0xFF0F766E),
                          onTap: () => setState(() {
                            _selectedFilter = _MenuFilter.unggulan;
                            _visibleLimit = _pageSize;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2b. Chip Kategori Menu (memudahkan navigasi saat menu banyak / 100+ item)
              if (categories.length > 2)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (BuildContext context, int i) {
                        final String cat = categories[i];
                        final bool active = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 12,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w600,
                              color:
                                  active ? Colors.white : SojuColors.brandNavy,
                            ),
                          ),
                          selected: active,
                          selectedColor: SojuColors.brandNavy,
                          backgroundColor: SojuColors.surface,
                          side: BorderSide(
                            color: active
                                ? SojuColors.brandNavy
                                : SojuColors.cardBorder,
                          ),
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() {
                            _selectedCategory = cat;
                            _visibleLimit = _pageSize;
                          }),
                        );
                      },
                    ),
                  ),
                ),

              // 3. Header Section Menu Pilihan SOJU
              if (filtered.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _selectedFilter == _MenuFilter.promo
                                ? 'Menu Sedang Promo'
                                : _selectedFilter == _MenuFilter.unggulan
                                    ? 'Menu Unggulan SOJU'
                                    : 'Menu Pilihan SOJU',
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: SojuColors.brandNavy,
                            ),
                          ),
                        ),
                        if (_selectedFilter != _MenuFilter.semua ||
                            _selectedCategory != 'Semua')
                          GestureDetector(
                            onTap: () => setState(() {
                              _selectedFilter = _MenuFilter.semua;
                              _selectedCategory = 'Semua';
                              _visibleLimit = _pageSize;
                            }),
                            child: const Text(
                              'Lihat Semua',
                              style: TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: SojuColors.primary,
                              ),
                            ),
                          ),
                      ],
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
              else ...<Widget>[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    hasMoreMenus
                        ? 16
                        : (widget.cartController.isEmpty ? 104 : 172),
                  ),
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
                      childCount: shownCount,
                    ),
                  ),
                ),
                if (hasMoreMenus)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        widget.cartController.isEmpty ? 104 : 172,
                      ),
                      child: OutlinedButton(
                        key: const Key('catalog_load_more_btn'),
                        onPressed: () =>
                            setState(() => _visibleLimit += _pageSize),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SojuColors.brandNavy,
                          side: const BorderSide(color: SojuColors.brandNavy),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Muat Lebih Banyak (${filtered.length - shownCount} menu lagi)',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
    }
  }
}

/// Carousel Hero Banner:
/// - Jika tidak ada Flash Sale aktif → menampilkan Slide CMS saja secara normal (tanpa PageView/dots).
/// - Jika ada Flash Sale aktif → menampilkan PageView gabungan Slide CMS + Slide Flash Sale aktif,
///   auto-slide 5 detik (pause otomatis saat user drag), swipe gesture, dan indikator dots.
class _HeroBannerCarousel extends StatefulWidget {
  const _HeroBannerCarousel({
    required this.heroBanner,
    required this.featuredProduct,
    required this.totalProducts,
    required this.flashSaleProducts,
    required this.now,
    required this.onSelectProduct,
  });

  final StorefrontHeroBanner? heroBanner;
  final CatalogProduct? featuredProduct;
  final int totalProducts;
  final List<CatalogProduct> flashSaleProducts;
  final DateTime now;
  final ValueChanged<CatalogProduct> onSelectProduct;

  @override
  State<_HeroBannerCarousel> createState() => _HeroBannerCarouselState();
}

class _HeroBannerCarouselState extends State<_HeroBannerCarousel> {
  static const Duration _autoSlideInterval = Duration(seconds: 5);

  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  bool _isUserDragging = false;

  List<StorefrontBannerPhoto> get _photoBanners =>
      widget.heroBanner?.customBanners ?? const <StorefrontBannerPhoto>[];

  int get _slideCount =>
      1 + _photoBanners.length + widget.flashSaleProducts.length;
  bool get _hasCarousel => _slideCount > 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _syncAutoSlideTimer();
  }

  @override
  void didUpdateWidget(covariant _HeroBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentPage >= _slideCount) {
      _currentPage = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
    final int oldPhotoCount =
        oldWidget.heroBanner?.customBanners.length ?? 0;
    if (oldWidget.flashSaleProducts.length != widget.flashSaleProducts.length ||
        oldPhotoCount != _photoBanners.length) {
      _syncAutoSlideTimer();
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _syncAutoSlideTimer() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = null;
    if (!_hasCarousel || _isUserDragging) return;
    _autoSlideTimer = Timer.periodic(_autoSlideInterval, (_) {
      if (!mounted || _isUserDragging || !_hasCarousel) return;
      if (!_pageController.hasClients) return;
      final int next = (_currentPage + 1) % _slideCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _onDragStarted() {
    if (_isUserDragging) return;
    _isUserDragging = true;
    _autoSlideTimer?.cancel();
    _autoSlideTimer = null;
  }

  void _onDragEnded() {
    if (!_isUserDragging) return;
    _isUserDragging = false;
    _syncAutoSlideTimer();
  }

  void _jumpToDot(int index) {
    if (!_pageController.hasClients) return;
    _autoSlideTimer?.cancel();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    _syncAutoSlideTimer();
  }

  Widget _buildSlide(int index) {
    if (index == 0) {
      return _HeroCmsBannerCard(
        heroBanner: widget.heroBanner,
        featuredProduct: widget.featuredProduct,
        totalProducts: widget.totalProducts,
        onSelectProduct: widget.featuredProduct == null
            ? null
            : () => widget.onSelectProduct(widget.featuredProduct!),
      );
    }
    final int photoIndex = index - 1;
    if (photoIndex < _photoBanners.length) {
      return _HeroPhotoBannerCard(banner: _photoBanners[photoIndex]);
    }
    final CatalogProduct flashProduct =
        widget.flashSaleProducts[photoIndex - _photoBanners.length];
    return _HeroFlashSaleCard(
      product: flashProduct,
      now: widget.now,
      onTap: () => widget.onSelectProduct(flashProduct),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tanpa Flash Sale aktif → tampilkan Banner CMS saja secara normal tanpa dots/slider
    if (!_hasCarousel) {
      return _buildSlide(0);
    }

    final int safeIndex = _currentPage >= _slideCount ? 0 : _currentPage;
    final bool isCmsSlide = safeIndex == 0;

    return SizedBox(
      key: const Key('hero_banner_carousel'),
      height: 218,
      child: Stack(
        children: <Widget>[
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              if (notification is ScrollStartNotification &&
                  notification.dragDetails != null) {
                _onDragStarted();
              } else if (notification is UserScrollNotification) {
                if (notification.direction == ScrollDirection.idle) {
                  _onDragEnded();
                } else {
                  _onDragStarted();
                }
              } else if (notification is ScrollEndNotification) {
                _onDragEnded();
              }
              return false;
            },
            child: PageView.builder(
              key: const Key('hero_banner_page_view'),
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              itemCount: _slideCount,
              onPageChanged: (int index) {
                if (!mounted) return;
                setState(() => _currentPage = index);
              },
              itemBuilder: (BuildContext context, int index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: _buildSlide(index),
                );
              },
            ),
          ),
          // Dots indikator berada di bagian bawah-tengah DI DALAM banner
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isCmsSlide
                      ? const Color(0xFFE0E7FF).withOpacity(0.92)
                      : Colors.black.withOpacity(0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  key: const Key('hero_carousel_dots'),
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(_slideCount, (int index) {
                    final bool active = index == safeIndex;
                    return GestureDetector(
                      key: Key('hero_carousel_dot_$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _jumpToDot(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3.5,
                          vertical: 3,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          width: active ? 20 : 6.5,
                          height: 6.5,
                          decoration: BoxDecoration(
                            color: active
                                ? (isCmsSlide
                                    ? SojuColors.primary
                                    : Colors.white)
                                : (isCmsSlide
                                    ? const Color(0xFF93A8F8)
                                    : Colors.white.withOpacity(0.45)),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide foto banner promosi kustom yang diunggah admin lewat CMS (Cloudflare R2 proxy).
class _HeroPhotoBannerCard extends StatelessWidget {
  const _HeroPhotoBannerCard({required this.banner});

  final StorefrontBannerPhoto banner;

  @override
  Widget build(BuildContext context) {
    final bool hasCaption =
        (banner.title?.isNotEmpty ?? false) ||
        (banner.subtitle?.isNotEmpty ?? false);

    return Container(
      key: Key('hero_photo_banner_slide_${banner.id}'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: SojuColors.brandNavy,
        border: Border.all(color: const Color(0xFFE2E7FF)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x2000236F),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.network(
            banner.imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFF00236F), Color(0xFF1565F5)],
                ),
              ),
              child: const Center(
                child: Icon(
                  CupertinoIcons.photo,
                  color: Colors.white54,
                  size: 36,
                ),
              ),
            ),
          ),
          if (hasCaption)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    const Color(0xFF001645).withOpacity(0.86),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (banner.title?.isNotEmpty ?? false)
                      Text(
                        banner.title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                    if (banner.subtitle?.isNotEmpty ?? false) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        banner.subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 11.5,
                          color: Color(0xFFDBEAFE),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Slide Flash Sale aktif (gradient Biru Royal SOJU + badge diskon + timer + harga coret + CTA).
class _HeroFlashSaleCard extends StatelessWidget {
  const _HeroFlashSaleCard({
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
      key: Key('hero_flash_sale_slide_${product.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xFF00236F),
                Color(0xFF1346B8),
                Color(0xFF1565F5),
              ],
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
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
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                CupertinoIcons.flame_fill,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                promo.badgeLabel.isNotEmpty
                                    ? promo.badgeLabel
                                    : 'Flash Sale',
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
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
                                  color: Color(0xFF82F5C1),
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
                    const SizedBox(height: 5),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          formatRupiah(promo.hargaPromo),
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF82F5C1),
                          ),
                        ),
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
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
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
                size: 86,
                radius: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slide Banner CMS (headline, subjudul, deskripsi, dan gambar produk unggulan dari CMS).
class _HeroCmsBannerCard extends StatelessWidget {
  const _HeroCmsBannerCard({
    required this.heroBanner,
    required this.featuredProduct,
    required this.totalProducts,
    this.onSelectProduct,
  });

  final StorefrontHeroBanner? heroBanner;
  final CatalogProduct? featuredProduct;
  final int totalProducts;
  final VoidCallback? onSelectProduct;

  @override
  Widget build(BuildContext context) {
    final String headline = heroBanner?.title ??
        'Sajian Lezat & Frozen Food Higienis dari Dapur SOJU';
    final String subtitle = heroBanner?.subtitle?.trim().isNotEmpty == true
        ? heroBanner!.subtitle!
        : 'SOJU FnB • Siap Saji & Frozen';
    final String description = heroBanner?.description?.trim().isNotEmpty == true
        ? heroBanner!.description!
        : '$totalProducts pilihan menu tersedia. Pesan praktis antar atau ambil di toko.';

    return Material(
      key: const Key('hero_cms_banner_slide'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelectProduct,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: SojuColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E7FF)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x1400236F),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAEDFF),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            CupertinoIcons.sparkles,
                            size: 11,
                            color: SojuColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: SojuColors.brandNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.brandNavy,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11.5,
                        color: SojuColors.inkMuted,
                        height: 1.3,
                      ),
                    ),
                    if (featuredProduct != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Unggulan: ${featuredProduct!.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: SojuColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            CupertinoIcons.arrow_right,
                            size: 11,
                            color: SojuColors.primary,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (featuredProduct != null)
                StorefrontProductImage(
                  url: featuredProduct!.imageUrl,
                  size: 78,
                  radius: 14,
                )
              else
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAEDFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    color: SojuColors.primary,
                    size: 24,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryIconTile extends StatelessWidget {
  const _CategoryIconTile({
    super.key,
    required this.label,
    required this.selected,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? accentColor : SojuColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? accentColor : SojuColors.cardBorder,
                  ),
                  boxShadow: selected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: accentColor.withOpacity(0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : accentColor,
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? SojuColors.brandNavy : SojuColors.inkMuted,
            ),
          ),
        ],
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
                    if (promo != null && product.hasPromoBadge)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: promo.tipe.toUpperCase() == 'GROSIR'
                                ? SojuColors.brandNavy
                                : const Color(0xFFDC2626),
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
                      if (product.hasGrosirHint) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          promo!.grosirHint!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: SojuColors.amberInk,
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
