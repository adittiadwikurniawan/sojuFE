// lib/presentation/screens/customer/widgets/customer_cart_sheet.dart
//
// Bottom sheet keranjang cepat Pelanggan: stepper jumlah, hapus item,
// subtotal real-time, dan tombol langsung menuju Checkout.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../core/utils/error_humanizer.dart';
import '../../../../domain/entities/storefront_entity.dart';
import '../../../providers/storefront/customer_cart_controller.dart';
import '../../../utils/format.dart';
import '../../../widgets/feedback/form_error_card.dart';
import 'storefront_widgets.dart';

Future<void> showCustomerCartSheet(
  BuildContext context, {
  required CustomerCartController cartController,
  required VoidCallback onCheckout,
  VoidCallback? onRequireLogin,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      return CustomerCartSheet(
        cartController: cartController,
        onCheckout: () {
          Navigator.of(sheetContext).pop();
          onCheckout();
        },
        onRequireLogin: onRequireLogin == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onRequireLogin();
              },
      );
    },
  );
}

class CustomerCartSheet extends StatelessWidget {
  const CustomerCartSheet({
    super.key = const Key('customer_cart_sheet'),
    required this.cartController,
    required this.onCheckout,
    this.onRequireLogin,
  });

  final CustomerCartController cartController;
  final VoidCallback onCheckout;
  final VoidCallback? onRequireLogin;

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: const BoxDecoration(
          color: SojuColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: ListenableBuilder(
            listenable: cartController,
            builder: (BuildContext context, _) {
              final List<CartItem> items = cartController.items;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 10),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          CupertinoIcons.bag_fill,
                          size: 20,
                          color: SojuColors.brandNavy,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Keranjang Kamu (${cartController.totalQuantity})',
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: SojuColors.ink,
                            ),
                          ),
                        ),
                        if (items.isNotEmpty)
                          TextButton(
                            onPressed: cartController.isSyncing
                                ? null
                                : () => cartController.clearCart(),
                            child: const Text(
                              'Kosongkan',
                              style: TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: SojuColors.expense,
                              ),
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
                  ),
                  const Divider(height: 1, color: SojuColors.hairline),
                  if (cartController.syncError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: FormErrorCard(
                        title: 'Keranjang belum tersinkron',
                        message: humanizeError(cartController.syncError),
                        onDismiss: cartController.clearSyncError,
                      ),
                    ),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 36,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              color: SojuColors.canvas,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.bag,
                              size: 28,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Keranjang masih kosong',
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SojuColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pilih menu favorit SOJU untuk mulai memesan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 12.5,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...<Widget>[
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final CartItem item = items[index];
                          return _CartSheetRow(
                            item: item,
                            busy: cartController.isSyncing,
                            onDecrement: () async {
                              final bool ok = await cartController
                                  .updateQuantity(index, item.quantity - 1);
                              if (!ok &&
                                  cartController.requiresLogin &&
                                  onRequireLogin != null) {
                                onRequireLogin!();
                              }
                            },
                            onIncrement: () async {
                              final bool ok = await cartController
                                  .updateQuantity(index, item.quantity + 1);
                              if (!ok &&
                                  cartController.requiresLogin &&
                                  onRequireLogin != null) {
                                onRequireLogin!();
                              }
                            },
                            onRemove: () => cartController.removeAt(index),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      decoration: const BoxDecoration(
                        color: SojuColors.surface,
                        border: Border(
                          top: BorderSide(color: SojuColors.hairline),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              const Text(
                                'Estimasi Subtotal',
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                              Text(
                                formatRupiah(cartController.totalPrice),
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: SojuColors.brandNavy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              key: const Key('cart_sheet_checkout_button'),
                              onPressed:
                                  cartController.isSyncing ? null : onCheckout,
                              style: FilledButton.styleFrom(
                                backgroundColor: SojuColors.brandNavy,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                CupertinoIcons.arrow_right_circle_fill,
                                size: 18,
                              ),
                              label: const Text(
                                'Lanjut ke Checkout',
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CartSheetRow extends StatelessWidget {
  const _CartSheetRow({
    required this.item,
    required this.busy,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartItem item;
  final bool busy;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SojuColors.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SojuColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StorefrontProductImage(
            url: item.imageUrl,
            size: 56,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.ink,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: busy ? null : onRemove,
                      child: const Icon(
                        CupertinoIcons.trash,
                        size: 16,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                if (item.variant.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Varian: ${item.variant}',
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11.5,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ),
                if (item.note.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Catatan: ${item.note}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      formatRupiah(item.subtotal),
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.brandNavy,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: SojuColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SojuColors.cardBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          InkWell(
                            onTap: busy ? null : onDecrement,
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                CupertinoIcons.minus,
                                size: 14,
                                color: SojuColors.ink,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: SojuColors.ink,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: busy ? null : onIncrement,
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                CupertinoIcons.plus,
                                size: 14,
                                color: SojuColors.brandNavy,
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
          ),
        ],
      ),
    );
  }
}
