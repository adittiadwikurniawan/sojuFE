import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/domain/entities/storefront_entity.dart';

void main() {
  group('CatalogProduct promo badge & grosir hint', () {
    test('Grosir promo exposes badge & hint without fake qty-1 discount', () {
      const CatalogProduct product = CatalogProduct(
        id: 10,
        code: 'PRD-10',
        name: 'Dimsum Ayam 10 pcs',
        variants: <String>[],
        unit: 'pack',
        price: 25000,
        promo: CatalogProductPromo(
          hargaNormal: 25000,
          hargaPromo: 25000,
          diskonNominal: 0,
          persenDiskon: 0,
          badgeLabel: 'Grosir min. 5',
          tipe: 'GROSIR',
          namaPromo: 'Paket Reseller',
          grosirHint: 'Min. 5 pack hemat Rp 2.000/pack',
        ),
      );

      expect(product.hasPromoBadge, isTrue);
      expect(product.hasGrosirHint, isTrue);
      expect(product.hasPromoDiscount, isFalse);
      expect(product.displayPrice, 25000);
    });

    test('Direct promo exposes both badge and discount price', () {
      const CatalogProduct product = CatalogProduct(
        id: 11,
        code: 'PRD-11',
        name: 'Sosis Keju Lumer',
        variants: <String>[],
        unit: 'pcs',
        price: 15000,
        promo: CatalogProductPromo(
          hargaNormal: 15000,
          hargaPromo: 12000,
          diskonNominal: 3000,
          persenDiskon: 20,
          badgeLabel: 'Hemat 20%',
          tipe: 'PROMO_PUBLIK',
          namaPromo: 'Promo Harian',
        ),
      );

      expect(product.hasPromoBadge, isTrue);
      expect(product.hasPromoDiscount, isTrue);
      expect(product.hasGrosirHint, isFalse);
      expect(product.displayPrice, 12000);
    });
  });
}
