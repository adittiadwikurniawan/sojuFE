// test/presentation/screens/customer/customer_catalog_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/common/result.dart';
import 'package:soju_fe/core/errors/app_failure.dart';
import 'package:soju_fe/domain/entities/storefront_entity.dart';
import 'package:soju_fe/domain/repositories/storefront_repository.dart';
import 'package:soju_fe/domain/usecases/storefront_usecases.dart';
import 'package:soju_fe/presentation/providers/storefront/customer_cart_controller.dart';
import 'package:soju_fe/presentation/providers/storefront/customer_catalog_controller.dart';
import 'package:soju_fe/presentation/screens/customer/customer_catalog_screen.dart';

class _FakeStorefrontRepo implements StorefrontRepository {
  Result<List<CatalogProduct>> catalogResult =
      Result<List<CatalogProduct>>.success(<CatalogProduct>[]);
  Result<List<CartItem>> cartResult =
      Result<List<CartItem>>.success(<CartItem>[]);
  Result<int> saveCartResult = Result<int>.success(1);

  @override
  Future<Result<List<CatalogProduct>>> fetchCatalog({String? search}) async =>
      catalogResult;

  @override
  Future<Result<List<CartItem>>> fetchCart() async => cartResult;

  @override
  Future<Result<int>> saveCart(List<CartItem> items) async => saveCartResult;
}

void main() {
  late _FakeStorefrontRepo repository;
  late CustomerCatalogController catalogController;
  late CustomerCartController cartController;

  setUp(() {
    repository = _FakeStorefrontRepo();
    catalogController = CustomerCatalogController(
      getProducts: GetCatalogProducts(repository),
    );
    cartController = CustomerCartController(
      getCart: GetCart(repository),
      saveCart: SaveCart(repository),
    );
  });

  tearDown(() {
    catalogController.dispose();
    cartController.dispose();
  });

  const CatalogProduct sample = CatalogProduct(
    id: 1,
    code: 'MN-001',
    name: 'Soju Sparkling Peach',
    variants: <String>['Dingin'],
    unit: 'Botol',
    price: 45000,
  );

  testWidgets('renders catalog list and opens product detail sheet',
      (WidgetTester tester) async {
    repository.catalogResult =
        Result<List<CatalogProduct>>.success(<CatalogProduct>[sample]);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerCatalogScreen(
          catalogController: catalogController,
          cartController: cartController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Menu SOJU'), findsOneWidget);
    expect(find.text('Soju Sparkling Peach'), findsOneWidget);
    expect(find.text('Rp 45.000'), findsOneWidget);

    // Scroll agar kartu produk selalu terlihat sebelum tap
    await tester.ensureVisible(find.byKey(const Key('customer_product_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customer_product_1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_sheet')), findsOneWidget);
    expect(find.byKey(const Key('product_add_to_cart')), findsOneWidget);

    // Add to cart
    await tester.tap(find.byKey(const Key('product_add_to_cart')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_sheet')), findsNothing);
    expect(find.text('Soju Sparkling Peach ditambahkan ke keranjang.'), findsOneWidget);
    expect(cartController.items.length, 1);
  });

  testWidgets('renders error view with retry button on error',
      (WidgetTester tester) async {
    repository.catalogResult = Result<List<CatalogProduct>>.failure(
      const ServerFailure(message: 'Gagal memuat katalog'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerCatalogScreen(
          catalogController: catalogController,
          cartController: cartController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Menu gagal dimuat'), findsOneWidget);
    expect(find.text('Gagal memuat katalog'), findsOneWidget);
    expect(find.byKey(const Key('customer_catalog_retry')), findsOneWidget);

    // Click retry
    repository.catalogResult =
        Result<List<CatalogProduct>>.success(<CatalogProduct>[sample]);
    await tester.tap(find.byKey(const Key('customer_catalog_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Soju Sparkling Peach'), findsOneWidget);
  });

  testWidgets(
      'displays CMS banner alone without carousel controls when no Flash Sale is active',
      (WidgetTester tester) async {
    final CustomerCatalogController cmsCatalog = CustomerCatalogController(
      getProducts: GetCatalogProducts(repository),
      loadHeroBanner: () async => const StorefrontHeroBanner(
        title: 'Headline CMS SOJU',
        subtitle: 'Frozen Food Pilihan Keluarga',
        description: 'Bahan segar tanpa pengawet siap masak kapan saja.',
        featuredProductIds: <int>[1],
      ),
    );
    addTearDown(cmsCatalog.dispose);

    // Produk dengan promo biasa (PROMO_PUBLIK, bukan FLASH_SALE) tidak memicu slider
    const CatalogProduct regularPromoProduct = CatalogProduct(
      id: 1,
      code: 'MN-001',
      name: 'Dimsum Ayam Udang',
      variants: <String>[],
      unit: 'Pack',
      price: 30000,
      promo: CatalogProductPromo(
        hargaNormal: 30000,
        hargaPromo: 25000,
        diskonNominal: 5000,
        persenDiskon: 17,
        badgeLabel: 'Diskon 17%',
        tipe: 'PROMO_PUBLIK',
        namaPromo: 'Diskon Reguler',
      ),
    );
    repository.catalogResult = Result<List<CatalogProduct>>.success(
      <CatalogProduct>[regularPromoProduct],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerCatalogScreen(
          catalogController: cmsCatalog,
          cartController: cartController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hero_cms_banner_slide')), findsOneWidget);
    expect(find.text('Headline CMS SOJU'), findsOneWidget);
    expect(find.byKey(const Key('hero_banner_carousel')), findsNothing);
    expect(find.byKey(const Key('hero_banner_page_view')), findsNothing);
    expect(find.byKey(const Key('hero_carousel_dots')), findsNothing);
  });

  testWidgets(
      'renders PageView carousel combining CMS slide and active Flash Sale slide with dots',
      (WidgetTester tester) async {
    final CustomerCatalogController cmsCatalog = CustomerCatalogController(
      getProducts: GetCatalogProducts(repository),
      loadHeroBanner: () async => const StorefrontHeroBanner(
        title: 'Headline CMS Tetap Tampil',
        subtitle: 'Dapur SOJU Resmi',
        description: 'Semua hidangan higienis untuk keluarga.',
        featuredProductIds: <int>[1],
      ),
    );
    addTearDown(cmsCatalog.dispose);

    final CatalogProduct flashSaleProduct = CatalogProduct(
      id: 2,
      code: 'MN-002',
      name: 'Gyoza Ayam Spesial',
      variants: const <String>['Original'],
      unit: 'Pack',
      price: 40000,
      promo: CatalogProductPromo(
        hargaNormal: 40000,
        hargaPromo: 28000,
        diskonNominal: 12000,
        persenDiskon: 30,
        badgeLabel: 'Flash Sale -30%',
        tipe: 'FLASH_SALE',
        namaPromo: 'Flash Sale Sore',
        berlakuSampai: DateTime.now().add(const Duration(hours: 2)),
      ),
    );
    repository.catalogResult = Result<List<CatalogProduct>>.success(
      <CatalogProduct>[sample, flashSaleProduct],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerCatalogScreen(
          catalogController: cmsCatalog,
          cartController: cartController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Carousel + PageView + 2 dots tampil, dan Slide 0 tetap menampilkan Banner CMS
    expect(find.byKey(const Key('hero_banner_carousel')), findsOneWidget);
    expect(find.byKey(const Key('hero_banner_page_view')), findsOneWidget);
    expect(find.byKey(const Key('hero_carousel_dots')), findsOneWidget);
    expect(find.byKey(const Key('hero_carousel_dot_0')), findsOneWidget);
    expect(find.byKey(const Key('hero_carousel_dot_1')), findsOneWidget);
    expect(find.byKey(const Key('hero_cms_banner_slide')), findsOneWidget);
    expect(find.text('Headline CMS Tetap Tampil'), findsOneWidget);

    // Pindah ke Slide 1 (Flash Sale) melalui dot indikator
    await tester.tap(find.byKey(const Key('hero_carousel_dot_1')));
    await tester.pumpAndSettle();

    final Finder flashSlide = find.byKey(const Key('hero_flash_sale_slide_2'));
    expect(flashSlide, findsOneWidget);
    expect(
      find.descendant(of: flashSlide, matching: find.text('Flash Sale -30%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: flashSlide, matching: find.text('Rp 28.000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: flashSlide, matching: find.text('Rp 40.000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: flashSlide, matching: find.text('Pesan Sekarang')),
      findsOneWidget,
    );
  });

  testWidgets(
      'combines custom CMS photo banners in PageView carousel and stays overflow-free on tiny viewports',
      (WidgetTester tester) async {
    final CustomerCatalogController photoCatalog = CustomerCatalogController(
      getProducts: GetCatalogProducts(repository),
      loadHeroBanner: () async => const StorefrontHeroBanner(
        title: 'Beranda SOJU',
        subtitle: 'Menu Segar Harian',
        customBanners: <StorefrontBannerPhoto>[
          StorefrontBannerPhoto(
            id: 'promo-ramadan',
            imageUrl: 'https://cdn.example.com/banners/promo.webp',
            title: 'Paket Keluarga Hemat',
            subtitle: 'Gratis ongkir area Malang',
          ),
        ],
      ),
    );
    addTearDown(photoCatalog.dispose);

    repository.catalogResult =
        Result<List<CatalogProduct>>.success(<CatalogProduct>[sample]);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerCatalogScreen(
          catalogController: photoCatalog,
          cartController: cartController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hero_banner_carousel')), findsOneWidget);
    expect(find.byKey(const Key('hero_carousel_dot_0')), findsOneWidget);
    expect(find.byKey(const Key('hero_carousel_dot_1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hero_carousel_dot_1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('hero_photo_banner_slide_promo-ramadan')),
      findsOneWidget,
    );
    expect(find.text('Paket Keluarga Hemat'), findsOneWidget);

    // Uji ketahanan anti-RenderFlex overflow saat ukuran viewport menyusut ekstrem
    await tester.binding.setSurfaceSize(const Size(1, 0.8));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
