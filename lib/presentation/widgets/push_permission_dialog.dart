// lib/presentation/widgets/push_permission_dialog.dart
//
// Dialog iOS-style ramah pengguna untuk meminta izin notifikasi push lokal
// saat pengguna pertama kali masuk sebagai Pelanggan atau Admin.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/services/notification_service.dart';
import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';

class PushPermissionDialog extends StatelessWidget {
  const PushPermissionDialog({
    super.key,
    required this.isCustomer,
  });

  final bool isCustomer;

  static Future<bool> show(
    BuildContext context, {
    required bool isCustomer,
  }) async {
    final bool? accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PushPermissionDialog(isCustomer: isCustomer),
    );
    if (accepted == true) {
      await NotificationService.instance.initialize();
      await NotificationService.instance.requestPermission();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: SojuColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Icon(
                CupertinoIcons.bell_fill,
                size: 26,
                color: SojuColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Aktifkan Notifikasi SOJU',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: SojuColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isCustomer
                  ? 'Dapatkan info otomatis saat pembayaranmu berhasil, pesanan mulai disiapkan, dan promo spesial SOJU.'
                  : 'Terima peringatan instan setiap ada pesanan pelanggan baru masuk atau pembayaran terkonfirmasi.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13,
                height: 1.5,
                color: SojuColors.inkMuted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SojuColors.inkMuted,
                      side: const BorderSide(color: SojuColors.cardBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Nanti Saja',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: SojuColors.brandNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Aktifkan',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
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
