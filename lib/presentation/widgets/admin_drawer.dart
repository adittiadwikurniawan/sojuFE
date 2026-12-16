// lib/presentation/widgets/admin_drawer.dart
//
// Drawer navigasi putih bersih gaya iOS (`CupertinoIcons`) untuk Shell Admin & Super Admin (RBAC v3.0):
// - Operasional: Kasir & Tahan Pesanan, Pesanan Pelanggan, Menu & Toko, Pelanggan & Promo, Akun.
// - Khusus Super Admin: Riwayat Aktivitas (Audit), Kelola Pengguna.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';
import '../../domain/entities/auth_session_entity.dart';

/// Item menu pada [AdminDrawer] beserta aturan pembatasan peran (RBAC v3.0).
enum AdminDrawerItem {
  pos(
    label: 'Kasir & Tahan Pesanan',
    subtitle: 'Hold bill WA & transaksi langsung',
    icon: CupertinoIcons.cart_badge_plus,
    superAdminOnly: false,
  ),
  orders(
    label: 'Pesanan Pelanggan',
    subtitle: 'Kelola antrean pesanan masuk',
    icon: CupertinoIcons.doc_text,
    superAdminOnly: false,
  ),
  cms(
    label: 'Kelola Menu & Toko',
    subtitle: 'Info toko, menu, varian & ketersediaan',
    icon: CupertinoIcons.bag,
    superAdminOnly: false,
  ),
  crm(
    label: 'Pelanggan & CRM',
    subtitle: 'Daftar pelanggan aktif & tindak lanjut',
    icon: CupertinoIcons.person_2,
    superAdminOnly: false,
  ),
  profile(
    label: 'Akun & Pengaturan',
    subtitle: 'Profil pengelola, password & bantuan',
    icon: CupertinoIcons.person_circle,
    superAdminOnly: false,
  ),
  audit(
    label: 'Riwayat Aktivitas',
    subtitle: 'Log perubahan & audit keamanan',
    icon: CupertinoIcons.shield_lefthalf_fill,
    superAdminOnly: true,
  ),
  users(
    label: 'Kelola Pengguna',
    subtitle: 'Manajemen akun Admin & Super Admin',
    icon: CupertinoIcons.person_crop_circle_badge_checkmark,
    superAdminOnly: true,
  ),
  promos(
    label: 'Pusat Promo & Voucher',
    subtitle: 'Diskon produk, flash sale & kode voucher',
    icon: CupertinoIcons.tag_fill,
    superAdminOnly: true,
  );

  const AdminDrawerItem({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.superAdminOnly,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool superAdminOnly;

  static List<AdminDrawerItem> visibleFor(UserRole role) {
    if (!role.isAdminPortal) {
      return const <AdminDrawerItem>[];
    }
    return AdminDrawerItem.values
        .where(
          (AdminDrawerItem item) => !item.superAdminOnly || role.isSuperAdmin,
        )
        .toList(growable: false);
  }
}

/// Drawer navigasi pengelola internal (`ADMIN` & `SUPER_ADMIN`) — desain putih bersih ramah usia 20–50+.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({
    super.key,
    required this.role,
    required this.onSelectItem,
    this.userName = 'Pengelola SOJU',
    this.userEmail = 'admin@sojucorp.com',
    this.avatarUrl,
    this.selectedItem,
    this.onLogout,
  });

  final UserRole role;
  final String userName;
  final String userEmail;
  final String? avatarUrl;
  final AdminDrawerItem? selectedItem;
  final ValueChanged<AdminDrawerItem> onSelectItem;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final List<AdminDrawerItem> operationalItems =
        AdminDrawerItem.visibleFor(role)
            .where((AdminDrawerItem item) => !item.superAdminOnly)
            .toList(growable: false);
    final List<AdminDrawerItem> superAdminItems =
        AdminDrawerItem.visibleFor(role)
            .where((AdminDrawerItem item) => item.superAdminOnly)
            .toList(growable: false);

    return Drawer(
      key: const Key('admin_drawer'),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DrawerHeader(
            userName: userName,
            userEmail: userEmail,
            avatarUrl: avatarUrl,
            role: role,
            onProfileTap: () => onSelectItem(AdminDrawerItem.profile),
          ),
          Expanded(
            child: ListView(
              cacheExtent: 800,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              children: <Widget>[
                const _SectionHeading(title: 'MENU OPERASIONAL'),
                const SizedBox(height: 6),
                for (final AdminDrawerItem item in operationalItems)
                  _DrawerTile(
                    key: Key('admin_drawer_${item.name}'),
                    item: item,
                    selected: item == selectedItem,
                    onTap: () => onSelectItem(item),
                  ),
                if (superAdminItems.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 10),
                  const _SectionHeading(title: 'KHUSUS SUPER ADMIN'),
                  const SizedBox(height: 6),
                  for (final AdminDrawerItem item in superAdminItems)
                    _DrawerTile(
                      key: Key('admin_drawer_${item.name}'),
                      item: item,
                      selected: item == selectedItem,
                      onTap: () => onSelectItem(item),
                    ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.desktopcomputer,
                        size: 15,
                        color: Color(0xFF475569),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pusat Promo, Broadcast WA & Ekspor Laporan lengkap tersedia di Web Dashboard.',
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 11.5,
                            height: 1.4,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onLogout != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                child: OutlinedButton.icon(
                  key: const Key('admin_drawer_logout'),
                  onPressed: onLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SojuColors.expense,
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    backgroundColor: const Color(0xFFFEF2F2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.square_arrow_right, size: 19),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.userName,
    required this.userEmail,
    required this.role,
    this.avatarUrl,
    this.onProfileTap,
  });

  final String userName;
  final String userEmail;
  final String? avatarUrl;
  final UserRole role;
  final VoidCallback? onProfileTap;

  String _initials(String raw) {
    final List<String> parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return 'SJ';
    if (parts.length == 1) {
      final String word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.fromLTRB(20, topInset + 20, 20, 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: <Color>[Color(0xFF1E3A8A), Color(0xFF2563EB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: const Color(0xFFDBEAFE),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: (avatarUrl != null && avatarUrl!.trim().isNotEmpty)
                        ? ClipOval(
                            child: Image.network(
                              avatarUrl!.trim(),
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Text(
                                _initials(userName),
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            _initials(userName),
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          userEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                key: const Key('admin_drawer_role_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: role.isSuperAdmin
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: role.isSuperAdmin
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      role.isSuperAdmin
                          ? CupertinoIcons.checkmark_shield_fill
                          : CupertinoIcons.person_badge_plus_fill,
                      size: 13,
                      color: role.isSuperAdmin
                          ? const Color(0xFF92400E)
                          : const Color(0xFF1E3A8A),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      role.label,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: role.isSuperAdmin
                            ? const Color(0xFF92400E)
                            : const Color(0xFF1E3A8A),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                role.isSuperAdmin
                    ? 'Akses Penuh Sistem'
                    : 'Operasional Harian',
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: AppTypography.family,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AdminDrawerItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? const Color(0xFF1E3A8A) : const Color(0xFF1E293B);
    final Color bg = selected ? const Color(0xFFEEF4FF) : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFDBEAFE)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF93C5FD)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Icon(
                    item.icon,
                    size: 19,
                    color: selected
                        ? const Color(0xFF1565F5)
                        : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.label,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 14,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: selected
                      ? const Color(0xFF1565F5)
                      : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
