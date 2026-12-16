// lib/domain/entities/storefront_entity.dart
//
// Entity etalase Pelanggan (TASK-024): produk katalog publik dan item
// keranjang yang disinkronkan ke `/api/customer/keranjang`.

/// Batas jumlah per item sesuai validasi backend (1..99).
const int kCartMinQuantity = 1;
const int kCartMaxQuantity = 99;

/// Batas panjang catatan per item sesuai backend.
const int kCartNoteMaxLength = 255;

/// Satu slide foto banner promosi kustom dari CMS (`hero_banners`).
class StorefrontBannerPhoto {
  const StorefrontBannerPhoto({
    required this.id,
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.ctaLabel,
  });

  final String id;
  final String imageUrl;
  final String? title;
  final String? subtitle;
  final String? ctaLabel;
}

/// Informasi konten Hero Banner CMS (`headline_beranda`, `produk_unggulan`, `hero_banners`).
class StorefrontHeroBanner {
  const StorefrontHeroBanner({
    required this.title,
    this.subtitle,
    this.description,
    this.featuredProductIds = const <int>[],
    this.customBanners = const <StorefrontBannerPhoto>[],
  });

  final String title;
  final String? subtitle;
  final String? description;
  final List<int> featuredProductIds;
  final List<StorefrontBannerPhoto> customBanners;
}

/// Informasi badge promo & harga coret aman dari `/api/public/products`.
class CatalogProductPromo {
  const CatalogProductPromo({
    required this.hargaNormal,
    required this.hargaPromo,
    required this.diskonNominal,
    required this.persenDiskon,
    required this.badgeLabel,
    required this.tipe,
    required this.namaPromo,
    this.grosirHint,
    this.berlakuSampai,
  });

  final int hargaNormal;
  final int hargaPromo;
  final int diskonNominal;
  final int persenDiskon;
  final String badgeLabel;
  final String tipe;
  final String namaPromo;
  final String? grosirHint;
  final DateTime? berlakuSampai;
}

/// Voucher aktif yang dapat dipilih pelanggan pada halaman checkout.
class CustomerAvailableVoucher {
  const CustomerAvailableVoucher({
    required this.kode,
    required this.nama,
    required this.tipePotongan,
    required this.nilai,
    required this.minBelanja,
    required this.memenuhiMinBelanja,
    this.maksPotongan,
  });

  final String kode;
  final String nama;
  final String tipePotongan;
  final int nilai;
  final int minBelanja;
  final bool memenuhiMinBelanja;
  final int? maksPotongan;
}

/// Ringkasan simulasi harga checkout dari `POST /api/customer/checkout/preview`.
class CustomerCheckoutPricingPreview {
  const CustomerCheckoutPricingPreview({
    required this.subtotalNormal,
    required this.ongkir,
    required this.diskonPromo,
    required this.diskonVoucher,
    required this.totalDiskon,
    required this.totalAkhir,
    this.appliedRuleNames = const <String>[],
    this.appliedVoucherCode,
    this.appliedVoucherName,
    this.voucherRejectionReason,
    this.availableVouchers = const <CustomerAvailableVoucher>[],
  });

  final int subtotalNormal;
  final int ongkir;
  final int diskonPromo;
  final int diskonVoucher;
  final int totalDiskon;
  final int totalAkhir;
  final List<String> appliedRuleNames;
  final String? appliedVoucherCode;
  final String? appliedVoucherName;
  final String? voucherRejectionReason;
  final List<CustomerAvailableVoucher> availableVouchers;
}

/// Produk aktif pada katalog publik.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.code,
    required this.name,
    required this.variants,
    required this.unit,
    required this.price,
    this.imageUrl,
    this.description,
    this.promo,
  });

  final int id;
  final String code;
  final String name;

  /// Daftar varian (hasil pemisahan koma); kosong bila tanpa varian.
  final List<String> variants;
  final String unit;

  /// Harga default dalam rupiah penuh.
  final int price;

  /// URL gambar terselesaikan (S3 `gambarUrl` atau fallback BLOB).
  final String? imageUrl;
  final String? description;

  /// Informasi promo publik & harga coret (opsional).
  final CatalogProductPromo? promo;

  bool get hasVariants => variants.isNotEmpty;
  bool get hasPromoDiscount => promo != null && promo!.diskonNominal > 0;
  bool get hasPromoBadge =>
      promo != null && promo!.badgeLabel.trim().isNotEmpty;
  bool get hasGrosirHint =>
      promo != null && (promo!.grosirHint?.trim().isNotEmpty ?? false);
  int get displayPrice => hasPromoDiscount ? promo!.hargaPromo : price;
}

/// Satu baris item keranjang.
class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.quantity,
    this.variant = '',
    this.note = '',
    this.price = 0,
    this.unit = '',
    this.imageUrl,
  });

  final int productId;
  final String name;
  final String variant;
  final int quantity;
  final String note;
  final int price;
  final String unit;
  final String? imageUrl;

  int get subtotal => price * quantity;

  /// Item dianggap sama bila produk dan varian sama (case-insensitive).
  bool sameLine(int otherProductId, String otherVariant) =>
      productId == otherProductId &&
      variant.trim().toLowerCase() == otherVariant.trim().toLowerCase();

  CartItem copyWith({int? quantity, String? note}) {
    return CartItem(
      productId: productId,
      name: name,
      variant: variant,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
      price: price,
      unit: unit,
      imageUrl: imageUrl,
    );
  }
}

/// Ringkasan total keranjang.
extension CartTotals on List<CartItem> {
  int get totalQuantity => fold(0, (int sum, CartItem i) => sum + i.quantity);

  int get totalPrice => fold(0, (int sum, CartItem i) => sum + i.subtotal);
}
