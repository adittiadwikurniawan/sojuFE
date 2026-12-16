// lib/data/repositories/dashboard_repository_impl.dart
//
// Implementasi DashboardRepository dengan pemetaan DTO ke entity domain.

import 'dart:math' as math;

import 'package:flutter/material.dart' show DateTimeRange;

import '../../core/common/result.dart';
import '../../core/errors/app_failure.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../presentation/screens/analytics/models/analytics_summary.dart'
    show niceAxisMax;
import '../../presentation/screens/dashboard/models/dashboard_view_data.dart';
import '../../presentation/utils/format.dart';
import '../datasources/interfaces/dashboard_datasource.dart';
import '../models/api_envelope_model.dart';

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String _friendlyModuleLabel(String modul) {
  return switch (modul.toUpperCase()) {
    'PRODUK' => 'Menu & Produk',
    'STOK' || 'STOK_BARANG' => 'Stok Barang',
    'TRANSAKSI' => 'Transaksi Kas',
    'PESANAN' || 'PESANAN_PELANGGAN' => 'Pesanan Pelanggan',
    'PROMO' || 'VOUCHER' || 'ATURAN_HARGA' => 'Promo & Voucher',
    'CMS' || 'CMS_CONTENT' => 'Konten CMS',
    'PENGGUNA' || 'AUTH' => 'Pengguna & Akun',
    'PELANGGAN' || 'CRM' || 'KAMPANYE_CRM' => 'Pelanggan & CRM',
    _ => modul.isEmpty ? 'Sistem' : modul,
  };
}

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._dataSource);

  final DashboardDataSource _dataSource;

  @override
  Future<Result<DashboardSummaryEntity>> fetchDashboardSummary({
    String period = '7d',
  }) async {
    try {
      final Map<String, Object?> summaryRaw =
          await _dataSource.fetchSummary(period: period);
      final ApiEnvelopeModel summaryEnvelope =
          ApiEnvelopeModel.fromRaw(summaryRaw);

      if (!summaryEnvelope.success || summaryEnvelope.data == null) {
        return Result.failure(
          EnvelopeFailure(
            message: summaryEnvelope.message ?? 'Respon summary tidak valid.',
          ),
        );
      }

      final Map<String, Object?> data = summaryEnvelope.data is Map
          ? summaryEnvelope.data as Map<String, Object?>
          : <String, Object?>{};

      final int cashBalance = _asInt(data['saldo_kas']);
      final Object? orderBaru = data['order_baru'];
      final int newOrdersCount =
          orderBaru is Map ? _asInt(orderBaru['total']) : 0;

      RevenueSummary? revenueSummary;
      int todayIncome = 0;
      int todayExpense = 0;
      int periodIncome = 0;
      int periodExpense = 0;
      int totalTransactions = 0;
      final List<DashboardActivityData> cashflowActivities =
          <DashboardActivityData>[];

      try {
        final Map<String, Object?> chartRaw =
            await _dataSource.fetchCashChart(period: period);
        final ApiEnvelopeModel chartEnvelope =
            ApiEnvelopeModel.fromRaw(chartRaw);
        if (chartEnvelope.success && chartEnvelope.data is List) {
          final List<Object?> list = chartEnvelope.data as List<Object?>;
          final List<RevenueDayData> days = <RevenueDayData>[];
          int maxThousands = 0;
          DateTime? firstDate;
          DateTime? lastDate;

          for (int i = 0; i < list.length; i++) {
            final Object? item = list[i];
            if (item is Map) {
              final String tanggal = item['tanggal']?.toString() ?? '';
              final DateTime? parsedDate = DateTime.tryParse(tanggal);
              if (parsedDate != null) {
                firstDate ??= parsedDate;
                lastDate = parsedDate;
              }

              final int income = _asInt(item['pemasukan']);
              final int expense = _asInt(item['pengeluaran']);
              final Object? trxList = item['transaksi'];
              if (trxList is List) {
                totalTransactions += trxList.length;
                for (final Object? rawTx in trxList) {
                  if (rawTx is! Map) continue;
                  final String arah =
                      (rawTx['arah'] ?? '').toString().toUpperCase();
                  final bool isExpense = arah == 'PENGELUARAN';
                  final int nominal = _asInt(rawTx['nominal']);
                  final String jenis =
                      (rawTx['jenis'] ?? 'Transaksi').toString().trim();
                  final String detail =
                      (rawTx['detail'] ?? '').toString().trim();
                  final String displayTitle =
                      detail.isNotEmpty ? detail : jenis;
                  final String dateText = parsedDate != null
                      ? formatDayMonth(parsedDate)
                      : tanggal;
                  cashflowActivities.add(
                    DashboardActivityData(
                      name: displayTitle,
                      variant: jenis,
                      sku: dateText,
                      pack: formatRupiah(
                        isExpense ? -nominal : nominal,
                        withSign: true,
                      ),
                      badge: isExpense ? 'Pengeluaran' : 'Pemasukan',
                      imageAsset: '',
                      description: displayTitle,
                      timestamp: parsedDate,
                    ),
                  );
                }
              }

              periodIncome += income;
              periodExpense += expense;
              if (i == list.length - 1) {
                todayIncome = income;
                todayExpense = expense;
              }

              final int incomeThousands = (income / 1000).ceil();
              final int expenseThousands = (expense / 1000).ceil();
              maxThousands = math.max(
                maxThousands,
                math.max(incomeThousands, expenseThousands),
              );

              final String dayLabel = parsedDate != null
                  ? (list.length <= 4
                      ? weekdayName(parsedDate)
                      : weekdayShort(parsedDate))
                  : (tanggal.length >= 5 ? tanggal.substring(5) : tanggal);

              days.add(
                RevenueDayData(
                  label: dayLabel,
                  thisWeek: incomeThousands,
                  lastWeek: expenseThousands,
                ),
              );
            }
          }

          final String dateLabel = firstDate != null && lastDate != null
              ? formatDateRange(DateTimeRange(start: firstDate, end: lastDate))
              : '7 Hari Terakhir';

          final int headlineTotal =
              periodIncome > 0 ? periodIncome : math.max(0, cashBalance);
          final double netGrowth = periodIncome == 0 && periodExpense == 0
              ? 0
              : periodExpense == 0
                  ? 100
                  : ((periodIncome - periodExpense) / periodExpense) * 100;

          revenueSummary = RevenueSummary(
            title: 'Total Penghasilan',
            dateLabel: dateLabel,
            total: formatRupiah(headlineTotal),
            growth: formatPercentChange(netGrowth),
            axisMax: niceAxisMax(maxThousands),
            days: days,
            lastWeekLegend: 'Pengeluaran',
            thisWeekLegend: 'Pemasukan',
          );
        }
      } catch (_) {
        // Biarkan controller membangun kerangka grafik default Rp 0 / saldo kas.
      }

      final List<DashboardActivityData> auditActivities =
          <DashboardActivityData>[];
      try {
        final List<Map<String, Object?>> rawAudits =
            await _dataSource.fetchRecentActivities(limit: 8);
        for (final Map<String, Object?> entry in rawAudits) {
          final String aksi =
              (entry['aksi'] ?? entry['action'] ?? 'AUDIT')
                  .toString()
                  .trim()
                  .toUpperCase();
          final String modul =
              (entry['tabelTarget'] ?? entry['sheet'] ?? entry['modul'] ?? 'SISTEM')
                  .toString()
                  .trim()
                  .toUpperCase();
          final String labelRecord =
              (entry['labelRecord'] ?? entry['recordLabel'] ?? '')
                  .toString()
                  .trim();
          final String detail = (entry['detail'] ?? '').toString().trim();
          final Object? rawWaktu =
              entry['dibuatPada'] ?? entry['createdAt'] ?? entry['waktu'];
          final DateTime? waktu = rawWaktu != null
              ? DateTime.tryParse(rawWaktu.toString())?.toLocal()
              : null;
          final Object? pengguna = entry['pengguna'] ?? entry['user'];
          final String? actorName = pengguna is Map
              ? pengguna['nama']?.toString().trim()
              : null;
          final String rawRole = pengguna is Map
              ? (pengguna['peran'] ?? '').toString().trim().toUpperCase()
              : '';
          final String? actorRole = rawRole == 'SUPER_ADMIN'
              ? 'Super Admin'
              : (rawRole == 'ADMIN' ? 'Admin' : null);

          final String badge = switch (aksi) {
            'TAMBAH' || 'CREATE' => 'Tambah',
            'UBAH' || 'UPDATE' || 'EDIT' => 'Ubah',
            'HAPUS' || 'DELETE' => 'Hapus',
            _ => 'Audit',
          };
          final String moduleLabel = _friendlyModuleLabel(modul);
          final String title = detail.isNotEmpty
              ? detail
              : (labelRecord.isNotEmpty
                  ? '$badge $moduleLabel • $labelRecord'
                  : '$badge $moduleLabel');
          final String fullDesc = [
            if (labelRecord.isNotEmpty && labelRecord != detail) labelRecord,
            if (detail.isNotEmpty) detail,
          ].join(' — ');
          final String timeLabel = waktu != null
              ? '${waktu.day.toString().padLeft(2, '0')}/${waktu.month.toString().padLeft(2, '0')} ${waktu.hour.toString().padLeft(2, '0')}.${waktu.minute.toString().padLeft(2, '0')} WIB'
              : 'Baru saja';

          auditActivities.add(
            DashboardActivityData(
              name: title,
              variant: 'Audit & Stok • $moduleLabel',
              sku: timeLabel,
              pack: badge,
              badge: badge,
              imageAsset: '',
              isAudit: true,
              actorName: actorName,
              actorRole: actorRole,
              module: modul,
              description: fullDesc.isNotEmpty ? fullDesc : title,
              timestamp: waktu,
            ),
          );
        }
      } catch (_) {
        // Abaikan jika log audit belum tersedia.
      }

      auditActivities.sort((DashboardActivityData a, DashboardActivityData b) {
        final DateTime? ta = a.timestamp;
        final DateTime? tb = b.timestamp;
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return tb.compareTo(ta);
      });

      final List<DashboardActivityData> activities =
          auditActivities.take(6).toList(growable: false);

      return Result.success(
        DashboardSummaryEntity(
          cashBalance: cashBalance,
          newOrdersCount: newOrdersCount,
          todayIncome: todayIncome,
          todayExpense: todayExpense,
          periodIncome: periodIncome,
          periodExpense: periodExpense,
          totalTransactions: totalTransactions,
          revenueSummary: revenueSummary,
          recentActivities: activities,
        ),
      );
    } on AppFailure catch (failure) {
      return Result.failure(failure);
    } catch (_) {
      return Result.failure(const NetworkFailure());
    }
  }
}
