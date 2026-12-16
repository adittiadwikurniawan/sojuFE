import 'package:flutter/material.dart';

import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';
import '../models/activity_view_data.dart';

/// Satu baris daftar riwayat catatan kas (Pemasukan / Pengeluaran).
///
/// Dipakai bersama oleh Beranda, Analytics, dan halaman "Lihat Semua" agar
/// tampilan mutasi kas konsisten dan mudah dibaca.
class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.scale,
    required this.data,
    this.onDetail,
    this.showDetailAction = true,
  });

  final double scale;
  final ActivityData data;
  final VoidCallback? onDetail;

  /// Sembunyikan tombol Detail ketika halaman hanya menyediakan mode lihat.
  final bool showDetailAction;

  @override
  Widget build(BuildContext context) {
    final bool isAudit = data.isAudit;
    final bool isExpense = data.isExpense;
    final String lowerBadge = data.badge.toLowerCase();
    final Color accentColor;
    final Color softBgColor;
    final IconData leadingIcon;

    if (isAudit) {
      final bool isDelete = lowerBadge.contains('hapus');
      final bool isUpdate = lowerBadge.contains('ubah') || lowerBadge.contains('edit');
      accentColor = isDelete
          ? const Color(0xFFEF4444)
          : (isUpdate ? const Color(0xFFD97706) : SojuColors.brandNavy);
      softBgColor = isDelete
          ? const Color(0xFFFEF2F2)
          : (isUpdate ? const Color(0xFFFEF3C7) : SojuColors.blueSoft);
      final String modLower = (data.module ?? data.variant).toLowerCase();
      leadingIcon = (modLower.contains('stok') || modLower.contains('produk') || modLower.contains('barang'))
          ? Icons.inventory_2_outlined
          : Icons.history_edu_rounded;
    } else if (isExpense) {
      accentColor = const Color(0xFFEF4444);
      softBgColor = const Color(0xFFFEF2F2);
      leadingIcon = Icons.arrow_upward_rounded;
    } else {
      accentColor = SojuColors.brandEmerald;
      softBgColor = const Color(0xFFECFDF5);
      leadingIcon = Icons.arrow_downward_rounded;
    }

    final String actorText = (data.actorName != null && data.actorName!.trim().isNotEmpty)
        ? (data.actorRole != null && data.actorRole!.trim().isNotEmpty
            ? 'Oleh ${data.actorName!.trim()} (${data.actorRole!.trim()})'
            : 'Oleh ${data.actorName!.trim()}')
        : '';

    final VoidCallback? effectiveTap = onDetail ??
        (showDetailAction
            ? () => showActivityDetailSheet(context, data)
            : null);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16 * scale),
      child: InkWell(
        onTap: effectiveTap,
        borderRadius: BorderRadius.circular(16 * scale),
        child: Container(
          padding: EdgeInsets.all(14 * scale),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16 * scale),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 44 * scale,
                height: 44 * scale,
                decoration: BoxDecoration(
                  color: softBgColor,
                  borderRadius: BorderRadius.circular(12 * scale),
                ),
                alignment: Alignment.center,
                child: Icon(
                  leadingIcon,
                  color: accentColor,
                  size: 21 * scale,
                ),
              ),
              SizedBox(width: 12 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            data.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 13.5 * scale,
                              fontWeight: FontWeight.w700,
                              color: SojuColors.ink,
                            ),
                          ),
                        ),
                        SizedBox(width: 8 * scale),
                        Text(
                          data.pack,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 13 * scale,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 5 * scale),
                    Row(
                      children: <Widget>[
                        _Badge(
                          scale: scale,
                          label: data.badge,
                          color: accentColor,
                          bgColor: softBgColor,
                        ),
                        SizedBox(width: 6 * scale),
                        Expanded(
                          child: Text(
                            data.variant,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11.5 * scale,
                              fontWeight: FontWeight.w500,
                              color: SojuColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (actorText.isNotEmpty) ...<Widget>[
                      SizedBox(height: 4 * scale),
                      Text(
                        actorText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 11 * scale,
                          fontWeight: FontWeight.w600,
                          color: SojuColors.brandNavy,
                        ),
                      ),
                    ],
                    SizedBox(height: 4 * scale),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            data.sku,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11 * scale,
                              fontWeight: FontWeight.w500,
                              color: SojuColors.textMuted,
                            ),
                          ),
                        ),
                        if (showDetailAction) ...<Widget>[
                          SizedBox(width: 8 * scale),
                          _DetailButton(scale: scale, onTap: effectiveTap),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menampilkan lembar detail untuk item transaksi kas maupun log Audit & Stok.
Future<void> showActivityDetailSheet(
  BuildContext context,
  ActivityData data,
) {
  final bool isAudit = data.isAudit;
  final bool isExpense = data.isExpense;
  final Color accentColor = isAudit
      ? SojuColors.brandNavy
      : (isExpense ? const Color(0xFFEF4444) : SojuColors.brandEmerald);
  final Color softBg = isAudit
      ? SojuColors.blueSoft
      : (isExpense ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5));

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAudit ? 'Audit & Stok • ${data.badge}' : data.badge,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    data.pack,
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                data.name,
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: SojuColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                data.variant,
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: SojuColors.inkMuted,
                ),
              ),
              if (data.actorName != null &&
                  data.actorName!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: SojuColors.brandNavy,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        data.actorRole != null && data.actorRole!.isNotEmpty
                            ? 'Diubah oleh: ${data.actorName} (${data.actorRole})'
                            : 'Diubah oleh: ${data.actorName}',
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: SojuColors.brandNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: SojuColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    data.sku,
                    style: const TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12,
                      color: SojuColors.textMuted,
                    ),
                  ),
                ],
              ),
              if (data.description != null &&
                  data.description!.trim().isNotEmpty &&
                  data.description!.trim() != data.name.trim()) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    data.description!.trim(),
                    style: const TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12.5,
                      height: 1.45,
                      color: SojuColors.ink,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: SojuColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.scale,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final double scale;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 7 * scale,
        vertical: 2.5 * scale,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20 * scale),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTypography.family,
          fontSize: 9.5 * scale,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DetailButton extends StatelessWidget {
  const _DetailButton({required this.scale, this.onTap});

  final double scale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 20 * scale,
        padding: EdgeInsets.symmetric(horizontal: 8 * scale),
        decoration: BoxDecoration(
          color: SojuColors.blueSoft,
          borderRadius: BorderRadius.circular(30 * scale),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.receipt_long_rounded,
              size: 10 * scale,
              color: SojuColors.brandNavy,
            ),
            SizedBox(width: 3 * scale),
            Text(
              'Detail',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 10 * scale,
                fontWeight: FontWeight.w700,
                color: SojuColors.brandNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
