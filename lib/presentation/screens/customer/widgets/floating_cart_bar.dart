// lib/presentation/screens/customer/widgets/floating_cart_bar.dart
//
// Bilah keranjang melayang modern (gaya Kopag/GoFood) di atas Bottom Nav
// Pelanggan saat keranjang memiliki minimal 1 item.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../providers/storefront/customer_cart_controller.dart';
import '../../../utils/format.dart';

class FloatingCartBar extends StatelessWidget {
  const FloatingCartBar({
    super.key = const Key('floating_cart_bar'),
    required this.cartController,
    required this.onTap,
  });

  final CustomerCartController cartController;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cartController,
      builder: (BuildContext context, _) {
        final int qty = cartController.totalQuantity;
        if (qty <= 0) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Material(
            color: SojuColors.brandNavy,
            borderRadius: BorderRadius.circular(18),
            elevation: 6,
            shadowColor: const Color(0x381E3A8A),
            child: InkWell(
              key: const Key('floating_cart_bar_button'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            CupertinoIcons.bag_fill,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$qty item',
                            key: const Key('customer_cart_badge'),
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'Total Keranjang',
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFFBFDBFE),
                            ),
                          ),
                          Text(
                            formatRupiah(cartController.totalPrice),
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Lihat Keranjang',
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
