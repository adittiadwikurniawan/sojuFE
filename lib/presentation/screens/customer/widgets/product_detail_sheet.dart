// lib/presentation/screens/customer/widgets/product_detail_sheet.dart
//
// Bottom sheet detail produk bergaya Kopag/iOS: foto utuh, harga coret promo,
// pil pilihan varian, stepper jumlah, catatan pesanan, dan FieldErrorCard kustom.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../domain/entities/storefront_entity.dart';
import '../../../utils/format.dart';
import '../../../widgets/feedback/field_error_card.dart';
import 'storefront_widgets.dart';

/// Hasil pilihan pengguna dari [ProductDetailSheet].
class ProductSelection {
  const ProductSelection({
    required this.variant,
    required this.quantity,
    required this.note,
  });

  final String variant;
  final int quantity;
  final String note;
}

/// Membuka bottom sheet detail produk dan mengembalikan [ProductSelection] bila
/// pengguna menekan tombol "Tambah ke Keranjang".
Future<ProductSelection?> showProductDetailSheet(
  BuildContext context,
  CatalogProduct product,
) {
  return showModalBottomSheet<ProductSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => ProductDetailSheet(product: product),
  );
}

class ProductDetailSheet extends StatefulWidget {
  const ProductDetailSheet({super.key, required this.product});

  final CatalogProduct product;

  @override
  State<ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<ProductDetailSheet> {
  late String _variant;
  int _quantity = kCartMinQuantity;
  String? _variantError;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _variant = widget.product.variants.length == 1
        ? widget.product.variants.first
        : '';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.product.hasVariants && _variant.trim().isEmpty) {
      setState(() => _variantError = 'Pilih varian terlebih dahulu.');
      return;
    }
    Navigator.of(context).pop(
      ProductSelection(
        variant: _variant,
        quantity: _quantity,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CatalogProduct product = widget.product;
    final CatalogProductPromo? promo = product.promo;
    final int unitPrice = product.displayPrice;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      key: const Key('product_detail_sheet'),
      decoration: const BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SojuColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                StorefrontProductImage(
                  url: product.imageUrl,
                  size: 84,
                  radius: 16,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (promo != null && product.hasPromoBadge) ...<Widget>[
                        Builder(
                          builder: (BuildContext context) {
                            final bool isGrosir =
                                promo.tipe.toUpperCase() == 'GROSIR';
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isGrosir
                                    ? SojuColors.amberSoft
                                    : const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isGrosir
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFFECACA),
                                ),
                              ),
                              child: Text(
                                promo.badgeLabel,
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: isGrosir
                                      ? SojuColors.amberInk
                                      : const Color(0xFFDC2626),
                                ),
                              ),
                            );
                          },
                        ),
                        if (product.hasGrosirHint) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            promo.grosirHint!,
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: SojuColors.amberInk,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                      ],
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: SojuColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            product.unit.isNotEmpty
                                ? '${formatRupiah(unitPrice)} / ${product.unit}'
                                : formatRupiah(unitPrice),
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: SojuColors.brandNavy,
                            ),
                          ),
                          if (product.hasPromoDiscount)
                            Text(
                              formatRupiah(promo!.hargaNormal),
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 12.5,
                                decoration: TextDecoration.lineThrough,
                                color: SojuColors.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 22,
                    color: SojuColors.inkMuted,
                  ),
                ),
              ],
            ),
            if (product.description != null &&
                product.description!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                product.description!,
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13,
                  height: 1.45,
                  color: SojuColors.inkMuted,
                ),
              ),
            ],
            if (product.hasVariants) ...<Widget>[
              const SizedBox(height: 16),
              const Text(
                'Pilih Varian',
                style: TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: SojuColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: product.variants.map((String v) {
                  final bool selected = v == _variant;
                  return GestureDetector(
                    key: Key('product_variant_$v'),
                    onTap: () => setState(() {
                      _variant = v;
                      _variantError = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? SojuColors.brandNavy
                            : SojuColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? SojuColors.brandNavy
                              : SojuColors.cardBorder,
                        ),
                      ),
                      child: Text(
                        v,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : SojuColors.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
              if (_variantError != null)
                FieldErrorCard(
                  key: const Key('product_variant_error'),
                  message: _variantError,
                ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Catatan (Opsional)',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: SojuColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('product_note_field'),
              controller: _noteController,
              maxLength: kCartNoteMaxLength,
              decoration: InputDecoration(
                hintText: 'Contoh: saus pedas dipisah, tanpa sambal...',
                hintStyle: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13,
                  color: SojuColors.inputHint,
                ),
                filled: true,
                fillColor: SojuColors.canvas,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SojuColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SojuColors.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: SojuColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Container(
                  decoration: BoxDecoration(
                    color: SojuColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SojuColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        key: const Key('product_qty_minus'),
                        onPressed: _quantity > kCartMinQuantity
                            ? () => setState(() => _quantity -= 1)
                            : null,
                        icon: const Icon(CupertinoIcons.minus, size: 17),
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: SojuColors.ink,
                        ),
                      ),
                      IconButton(
                        key: const Key('product_quantity_increment'),
                        onPressed: _quantity < kCartMaxQuantity
                            ? () => setState(() => _quantity += 1)
                            : null,
                        icon: const Icon(
                          CupertinoIcons.plus,
                          size: 17,
                          color: SojuColors.brandNavy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: FilledButton(
                      key: const Key('product_add_to_cart'),
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.brandNavy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Tambah • ${formatRupiah(unitPrice * _quantity)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
