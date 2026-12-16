import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../providers/notifications/notifications_controller.dart';

/// Bilah atas layar Chatbot Soju (frame `546:3687`, node `546:3691`).
///
/// Tombol kiri berfungsi sebagai navigasi kembali: dari tampilan chat kembali
/// ke daftar riwayat, dan dari daftar riwayat kembali ke layar sebelumnya
/// (Beranda) atau rute cadangan yang diberikan pemanggil.
///
/// Untuk `SUPER_ADMIN`, tombol Reindex basis pengetahuan AI ditampilkan di sisi
/// kanan berdampingan dengan tombol notifikasi.
class ChatbotTopBar extends StatelessWidget {
  const ChatbotTopBar({
    super.key,
    required this.scale,
    required this.topInset,
    this.onBack,
    this.onNotificationTap,
    this.showReindexButton = false,
    this.isReindexing = false,
    this.onReindexTap,
    this.onKnowledgeTap,
  });

  final double scale;

  /// Tinggi area status bar agar posisi konten mengikuti desain.
  final double topInset;

  final VoidCallback? onBack;
  final VoidCallback? onNotificationTap;

  /// Hanya `true` untuk pengguna `SUPER_ADMIN`.
  final bool showReindexButton;
  final bool isReindexing;
  final VoidCallback? onReindexTap;
  final VoidCallback? onKnowledgeTap;

  @override
  Widget build(BuildContext context) {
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
        14 * scale,
        topInset + 14 * scale,
        14 * scale,
        16 * scale,
      ),
      child: SizedBox(
        height: 46 * scale,
        child: Row(
          children: <Widget>[
            _CircleButton(
              scale: scale,
              icon: CupertinoIcons.back,
              label: 'Kembali',
              onTap: onBack,
            ),
            SizedBox(width: 10 * scale),
            Expanded(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 32 * scale,
                    height: 32 * scale,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SojuColors.cardBorder,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/soju_logo.png',
                        width: 32 * scale,
                        height: 32 * scale,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  SizedBox(width: 8 * scale),
                  Flexible(
                    child: Text(
                      'SOJU AI',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 16.5 * scale,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.brandNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8 * scale),
            if (showReindexButton && onKnowledgeTap != null) ...<Widget>[
              _CircleButton(
                key: const Key('ai_knowledge_button'),
                scale: scale,
                icon: CupertinoIcons.book,
                label: 'Pengetahuan & Persona AI',
                onTap: onKnowledgeTap,
              ),
              SizedBox(width: 6 * scale),
            ],
            if (showReindexButton) ...<Widget>[
              _ReindexButton(
                key: const Key('ai_reindex_button'),
                scale: scale,
                isReindexing: isReindexing,
                onTap: isReindexing ? null : onReindexTap,
              ),
              SizedBox(width: 6 * scale),
            ],
            ValueListenableBuilder<int>(
              valueListenable: NotificationsController.adminUnreadCount,
              builder: (BuildContext context, int unread, Widget? _) {
                return _CircleButton(
                  scale: scale,
                  icon: CupertinoIcons.bell,
                  label: 'Notifikasi',
                  showDot: unread > 0,
                  onTap: onNotificationTap,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReindexButton extends StatelessWidget {
  const _ReindexButton({
    super.key,
    required this.scale,
    required this.isReindexing,
    this.onTap,
  });

  final double scale;
  final bool isReindexing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Reindex Basis Pengetahuan AI',
      child: Semantics(
        button: true,
        label: 'Reindex Basis Pengetahuan AI',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40 * scale,
            height: 40 * scale,
            decoration: const BoxDecoration(
              color: SojuColors.infoSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: isReindexing
                ? SizedBox(
                    width: 18 * scale,
                    height: 18 * scale,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(SojuColors.primary),
                    ),
                  )
                : Icon(
                    CupertinoIcons.arrow_2_circlepath,
                    size: 20 * scale,
                    color: SojuColors.badgeBlue,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    super.key,
    required this.scale,
    required this.icon,
    required this.label,
    this.showDot = false,
    this.onTap,
  });

  final double scale;
  final IconData icon;
  final String label;
  final bool showDot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40 * scale,
          height: 40 * scale,
          decoration: const BoxDecoration(
            color: SojuColors.surfaceMuted,
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Icon(icon, size: 20 * scale, color: Colors.black),
              if (showDot)
                Positioned(
                  top: 9 * scale,
                  right: 10 * scale,
                  child: Container(
                    width: 6 * scale,
                    height: 6 * scale,
                    decoration: const BoxDecoration(
                      color: SojuColors.alert,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
