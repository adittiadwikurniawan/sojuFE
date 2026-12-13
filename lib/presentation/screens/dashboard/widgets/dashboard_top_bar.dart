import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../providers/notifications/notifications_controller.dart';

/// Bar putih di atas layar beranda: tombol profil terpadu (membuka drawer
/// hamburger), medan pencarian, dan tombol notifikasi.
class DashboardTopBar extends StatelessWidget {
  const DashboardTopBar({
    super.key,
    required this.scale,
    required this.topInset,
    required this.searchHint,
    required this.avatarAsset,
    this.userName = 'SOJU',
    this.avatarUrl,
    this.onMenuTap,
    this.onAvatarTap,
    this.onSearchTap,
    this.onNotificationTap,
  });

  final double scale;

  /// Tinggi area status bar; dipakai agar posisi baris konten tetap
  /// mengikuti desain (34px dari tepi atas layar).
  final double topInset;

  final String searchHint;
  final String avatarAsset;
  final String userName;
  final String? avatarUrl;
  final VoidCallback? onMenuTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationTap;

  static const String _legacyPlaceholderAsset =
      'assets/images/avatar_profil.png';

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

  Widget _buildAvatarVisual(double avatarSize) {
    final String? cleanUrl = avatarUrl?.trim();
    if (cleanUrl != null && cleanUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          cleanUrl,
          width: avatarSize,
          height: avatarSize,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitialsCircle(avatarSize),
        ),
      );
    }

    final String cleanAsset = avatarAsset.trim();
    if (cleanAsset.isNotEmpty && cleanAsset != _legacyPlaceholderAsset) {
      return ClipOval(
        child: Image.asset(
          cleanAsset,
          width: avatarSize,
          height: avatarSize,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitialsCircle(avatarSize),
        ),
      );
    }

    return _buildInitialsCircle(avatarSize);
  }

  Widget _buildInitialsCircle(double avatarSize) {
    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: const Color(0xFFDBEAFE),
          width: 2 * scale,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1E3A8A).withOpacity(0.18),
            blurRadius: 8 * scale,
            offset: Offset(0, 2 * scale),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(userName),
        style: TextStyle(
          fontFamily: AppTypography.family,
          fontSize: 17 * scale,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool opensDrawer = onMenuTap != null;
    final VoidCallback? primaryAvatarAction = onMenuTap ?? onAvatarTap;
    final double avatarSize = 50 * scale;

    return Container(
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(30 * scale),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, 1),
            blurRadius: 14,
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        17 * scale,
        math.max(0, 34 * scale - topInset),
        16 * scale,
        29 * scale,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: opensDrawer ? 'Menu Admin & Profil' : 'Menu Profil',
            child: GestureDetector(
              key: const Key('admin_drawer_button'),
              onTap: primaryAvatarAction,
              child: SizedBox(
                key: const Key('dashboard_avatar'),
                width: avatarSize,
                height: avatarSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    _buildAvatarVisual(avatarSize),
                    if (opensDrawer)
                      Positioned(
                        right: -2 * scale,
                        bottom: -2 * scale,
                        child: Container(
                          width: 20 * scale,
                          height: 20 * scale,
                          decoration: BoxDecoration(
                            color: SojuColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.5 * scale,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 4 * scale,
                                offset: Offset(0, 1 * scale),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            CupertinoIcons.line_horizontal_3,
                            size: 11 * scale,
                            color: const Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 15 * scale),
          Expanded(
            child: GestureDetector(
              onTap: onSearchTap,
              child: _SearchField(scale: scale, hint: searchHint),
            ),
          ),
          SizedBox(width: 16 * scale),
          _NotificationButton(scale: scale, onTap: onNotificationTap),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.scale, required this.hint});

  final double scale;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50 * scale,
      decoration: BoxDecoration(
        color: SojuColors.field,
        borderRadius: BorderRadius.circular(30.5 * scale),
      ),
      padding: EdgeInsets.symmetric(horizontal: 15 * scale),
      alignment: Alignment.centerLeft,
      child: Row(
        children: <Widget>[
          Icon(CupertinoIcons.search, size: 20 * scale, color: Colors.black),
          SizedBox(width: 12 * scale),
          Expanded(
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 21 * scale,
                fontWeight: FontWeight.w400,
                color: SojuColors.hint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.scale, this.onTap});

  final double scale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50 * scale,
        height: 50 * scale,
        decoration: const BoxDecoration(
          color: SojuColors.field,
          shape: BoxShape.circle,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Icon(
              CupertinoIcons.bell,
              size: 23 * scale,
              color: Colors.black,
            ),
            ValueListenableBuilder<int>(
              valueListenable: NotificationsController.adminUnreadCount,
              builder: (BuildContext context, int unread, Widget? _) {
                if (unread <= 0) return const SizedBox.shrink();
                return Positioned(
                  top: 11 * scale,
                  right: 13 * scale,
                  child: Container(
                    width: 7 * scale,
                    height: 7 * scale,
                    decoration: const BoxDecoration(
                      color: SojuColors.alert,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
