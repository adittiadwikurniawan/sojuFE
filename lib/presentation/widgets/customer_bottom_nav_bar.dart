// lib/presentation/widgets/customer_bottom_nav_bar.dart
//
// Navbar bawah 3-tab ringkas gaya iOS (`CupertinoIcons`) untuk Shell Pelanggan:
// `Menu | Pesanan | Profil` (Keranjang tampil sebagai FloatingCartBar melayang).

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';

/// Tinggi area navbar Pelanggan tanpa safe area bawah.
const double kCustomerBottomNavBarHeight = 72;

/// Tiga tab utama pada Shell Pelanggan (`Menu | Pesanan | Profil`).
enum CustomerNavTab {
  menu(
    label: 'Menu',
    icon: CupertinoIcons.square_grid_2x2,
    activeIcon: CupertinoIcons.square_grid_2x2_fill,
  ),
  pesanan(
    label: 'Pesanan',
    icon: CupertinoIcons.doc_text,
    activeIcon: CupertinoIcons.doc_text_fill,
  ),
  akun(
    label: 'Profil',
    icon: CupertinoIcons.person,
    activeIcon: CupertinoIcons.person_fill,
  );

  const CustomerNavTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  /// Label navigasi Bahasa Indonesia pada bilah bawah Pelanggan.
  final String label;

  /// Ikon saat tab tidak aktif.
  final IconData icon;

  /// Ikon saat tab aktif.
  final IconData activeIcon;
}

/// Navbar bawah 3-tab modern untuk akun Pelanggan (`CUSTOMER`).
class CustomerBottomNavBar extends StatelessWidget {
  const CustomerBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
    this.cartBadgeCount = 0,
  });

  final CustomerNavTab activeTab;
  final ValueChanged<CustomerNavTab> onTabSelected;

  /// Dipertahankan untuk kompatibilitas parameter pemanggil; badge keranjang
  /// ditampilkan lewat [FloatingCartBar] di atas navbar.
  final int cartBadgeCount;

  static const double _designWidth = 430;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double scale = (width > 480 ? 480 : width) / _designWidth;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SojuColors.surface,
        border: Border(
          top: BorderSide(color: SojuColors.hairline),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x0E000000),
            offset: Offset(0, -2),
            blurRadius: 12,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        maintainBottomViewPadding: true,
        child: SizedBox(
          key: const Key('customer_bottom_nav_content'),
          height: kCustomerBottomNavBarHeight * scale,
          child: Row(
            children: <Widget>[
              for (final CustomerNavTab tab in CustomerNavTab.values)
                Expanded(
                  child: _CustomerBottomNavItem(
                    scale: scale,
                    tab: tab,
                    active: tab == activeTab,
                    onTap: () => onTabSelected(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerBottomNavItem extends StatelessWidget {
  const _CustomerBottomNavItem({
    required this.scale,
    required this.tab,
    required this.active,
    required this.onTap,
  });

  final double scale;
  final CustomerNavTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = active ? SojuColors.brandNavy : SojuColors.navInactive;

    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      child: InkWell(
        key: Key('customer_nav_${tab.name}'),
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            if (active)
              Positioned(
                top: 0,
                child: Container(
                  width: 34 * scale,
                  height: 3 * scale,
                  decoration: BoxDecoration(
                    color: SojuColors.brandNavy,
                    borderRadius: BorderRadius.circular(18 * scale),
                  ),
                ),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  active ? tab.activeIcon : tab.icon,
                  size: 23 * scale,
                  color: color,
                ),
                SizedBox(height: 4 * scale),
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 11.5 * scale,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                    height: 1.1,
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
