import 'package:flutter/material.dart';

import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';
import '../screens/profile/models/profile_view_data.dart';

/// Kartu menu Profil / Menu Akun dari Figma `622:1156` varian `Menu=Terbuka`.
///
/// Kartu menampilkan identitas akun aktif, aksi "Lihat Profil" dengan chevron
/// menuju detail profil, dan aksi Keluar. Baris "Tambah Akun" dan "Kelola Akun"
/// dari desain tidak dirender karena endpoint pengelolaan akun belum tersedia.
class ProfileMenuCard extends StatelessWidget {
  const ProfileMenuCard({
    super.key,
    required this.data,
    required this.onLogout,
    this.onViewProfile,
    this.scale = 1,
  });

  final ProfileViewData data;
  final VoidCallback onLogout;
  final VoidCallback? onViewProfile;

  /// Skala dari lebar desain 284 px.
  final double scale;

  String _initialsOf(String raw) {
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
    final double s = scale;

    return Material(
      color: SojuColors.surface,
      elevation: 10,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(22 * s),
      child: Container(
        key: const Key('profile_menu_card'),
        width: 284 * s,
        padding: EdgeInsets.all(20 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22 * s),
          border: Border.all(color: SojuColors.profileCardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 36 * s,
                  height: 36 * s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFF1E3A8A), Color(0xFF2563EB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: const Color(0xFFDBEAFE),
                      width: 1.5 * s,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initialsOf(data.name),
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12.5 * s,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(width: 12 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        data.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 16 * s,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(height: 3 * s),
                      Text(
                        data.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 11.5 * s,
                          height: 1.2,
                          fontWeight: FontWeight.w400,
                          color: SojuColors.analyticsMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8 * s),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.6 * s,
                    vertical: 4.3 * s,
                  ),
                  decoration: BoxDecoration(
                    color: SojuColors.profileRoleBadge,
                    borderRadius: BorderRadius.circular(25.8 * s),
                  ),
                  child: Text(
                    data.role,
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 10.5 * s,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16 * s),
            Container(height: 1, color: SojuColors.profileDivider),
            SizedBox(height: 8 * s),
            if (onViewProfile != null)
              _ViewProfileRow(scale: s, onTap: onViewProfile!),
            _LogoutRow(scale: s, onTap: onLogout),
          ],
        ),
      ),
    );
  }
}

class _ViewProfileRow extends StatelessWidget {
  const _ViewProfileRow({required this.scale, required this.onTap});

  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('profile_view_profile'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12 * scale),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4 * scale,
          vertical: 8 * scale,
        ),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 35 * scale,
              height: 35 * scale,
              child: Icon(
                Icons.person_outline_rounded,
                size: 24 * scale,
                color: Colors.black,
              ),
            ),
            SizedBox(width: 15 * scale),
            Expanded(
              child: Text(
                'Lihat Profil',
                style: TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 16 * scale,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 24 * scale,
              color: SojuColors.analyticsMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoutRow extends StatelessWidget {
  const _LogoutRow({required this.scale, required this.onTap});

  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('profile_logout'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12 * scale),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4 * scale,
          vertical: 8 * scale,
        ),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 35 * scale,
              height: 35 * scale,
              child: Icon(
                Icons.logout_rounded,
                size: 24 * scale,
                color: SojuColors.expense,
              ),
            ),
            SizedBox(width: 15 * scale),
            Text(
              'Keluar',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 16 * scale,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
