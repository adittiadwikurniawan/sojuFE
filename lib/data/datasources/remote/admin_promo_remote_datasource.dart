// lib/data/datasources/remote/admin_promo_remote_datasource.dart
//
// Datasource Pusat Promo & Voucher Admin (`/api/v1/promos/*`, khusus SUPER_ADMIN untuk tulis).

import 'package:flutter/foundation.dart';

import '../../../core/services/api_client/api_client.dart';
import '../../../core/services/api_client/api_response.dart';

@immutable
class AdminPromoRule {
  const AdminPromoRule({
    required this.id,
    required this.nama,
    required this.tipe,
    required this.tipePotongan,
    required this.nilai,
    required this.minQty,
    required this.aktif,
    this.produkId,
    this.produkNama,
    this.bolehDigabung = false,
    this.berlakuMulai,
    this.berlakuSampai,
  });

  final int id;
  final String nama;
  final String tipe; // PROMO_PUBLIK | FLASH_SALE | GROSIR
  final String tipePotongan; // PERSEN | NOMINAL
  final double nilai;
  final int minQty;
  final bool aktif;
  final int? produkId;
  final String? produkNama;
  final bool bolehDigabung;
  final DateTime? berlakuMulai;
  final DateTime? berlakuSampai;

  static AdminPromoRule fromJson(Map<Object?, Object?> m) {
    final Object? produkObj = m['produk'];
    final String? pName = produkObj is Map ? produkObj['namaBarang']?.toString() : null;
    return AdminPromoRule(
      id: int.tryParse('${m['id'] ?? 0}') ?? 0,
      nama: m['nama']?.toString() ?? '',
      tipe: (m['tipe']?.toString() ?? 'PROMO_PUBLIK').toUpperCase(),
      tipePotongan: (m['tipePotongan']?.toString() ?? 'PERSEN').toUpperCase(),
      nilai: double.tryParse('${m['nilai'] ?? 0}') ?? 0,
      minQty: int.tryParse('${m['minQty'] ?? 1}') ?? 1,
      aktif: m['aktif'] != false,
      produkId: m['produkId'] != null ? int.tryParse('${m['produkId']}') : null,
      produkNama: pName,
      bolehDigabung: m['bolehDigabung'] == true,
      berlakuMulai: m['berlakuMulai'] != null
          ? DateTime.tryParse(m['berlakuMulai'].toString())?.toLocal()
          : null,
      berlakuSampai: m['berlakuSampai'] != null
          ? DateTime.tryParse(m['berlakuSampai'].toString())?.toLocal()
          : null,
    );
  }
}

@immutable
class AdminPromoProductOption {
  const AdminPromoProductOption({
    required this.id,
    required this.namaBarang,
    required this.hargaDefault,
  });

  final int id;
  final String namaBarang;
  final int hargaDefault;
}

@immutable
class AdminVoucherItem {
  const AdminVoucherItem({
    required this.id,
    required this.kode,
    required this.nama,
    required this.tipePotongan,
    required this.nilai,
    required this.minBelanja,
    required this.aktif,
    this.maksPotongan,
    this.kuotaTotal,
    this.kuotaTerpakai = 0,
    this.berlakuSampai,
  });

  final int id;
  final String kode;
  final String nama;
  final String tipePotongan; // PERSEN | NOMINAL
  final double nilai;
  final double minBelanja;
  final double? maksPotongan;
  final int? kuotaTotal;
  final int kuotaTerpakai;
  final bool aktif;
  final DateTime? berlakuSampai;

  static AdminVoucherItem fromJson(Map<Object?, Object?> m) {
    return AdminVoucherItem(
      id: int.tryParse('${m['id'] ?? 0}') ?? 0,
      kode: m['kode']?.toString() ?? '',
      nama: m['nama']?.toString() ?? '',
      tipePotongan: (m['tipePotongan']?.toString() ?? 'NOMINAL').toUpperCase(),
      nilai: double.tryParse('${m['nilai'] ?? 0}') ?? 0,
      minBelanja: double.tryParse('${m['minBelanja'] ?? 0}') ?? 0,
      maksPotongan: m['maksPotongan'] != null
          ? double.tryParse('${m['maksPotongan']}')
          : null,
      kuotaTotal: m['kuotaTotal'] != null
          ? int.tryParse('${m['kuotaTotal']}')
          : null,
      kuotaTerpakai: int.tryParse('${m['kuotaTerpakai'] ?? 0}') ?? 0,
      aktif: m['aktif'] != false,
      berlakuSampai: m['berlakuSampai'] != null
          ? DateTime.tryParse(m['berlakuSampai'].toString())
          : null,
    );
  }
}

class AdminPromoBundle {
  const AdminPromoBundle({
    required this.rules,
    required this.vouchers,
  });

  final List<AdminPromoRule> rules;
  final List<AdminVoucherItem> vouchers;
}

class AdminPromoRemoteDataSource {
  AdminPromoRemoteDataSource(this._apiClient);

  final ApiClient? _apiClient;

  static final List<AdminPromoRule> _mockRules = <AdminPromoRule>[
    AdminPromoRule(
      id: 1,
      nama: 'Diskon Frozen Akhir Pekan',
      tipe: 'PROMO_PUBLIK',
      tipePotongan: 'PERSEN',
      nilai: 10,
      minQty: 1,
      aktif: true,
      berlakuMulai: DateTime.now().subtract(const Duration(days: 1)),
      berlakuSampai: DateTime.now().add(const Duration(days: 14)),
    ),
    AdminPromoRule(
      id: 2,
      nama: 'Flash Sale Sosis Solo',
      tipe: 'FLASH_SALE',
      tipePotongan: 'NOMINAL',
      nilai: 3000,
      minQty: 1,
      aktif: true,
      berlakuMulai: DateTime.now().subtract(const Duration(hours: 1)),
      berlakuSampai: DateTime.now().add(const Duration(hours: 6)),
    ),
  ];

  static final List<AdminVoucherItem> _mockVouchers = <AdminVoucherItem>[
    AdminVoucherItem(
      id: 1,
      kode: 'HEMATSOJU',
      nama: 'Voucher Belanja Hemat Rp 5.000',
      tipePotongan: 'NOMINAL',
      nilai: 5000,
      minBelanja: 50000,
      kuotaTotal: 100,
      kuotaTerpakai: 4,
      aktif: true,
      berlakuSampai: DateTime.now().add(const Duration(days: 30)),
    ),
  ];

  static int _mockNextRuleId = 3;
  static int _mockNextVoucherId = 2;

  String _extractError(ApiResponse res, String fallback) {
    final Object? b = res.body;
    if (b is Map && b['message'] is String && (b['message'] as String).trim().isNotEmpty) {
      return (b['message'] as String).trim();
    }
    return '$fallback (${res.statusCode})';
  }

  Future<AdminPromoBundle> fetchAll() async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      return AdminPromoBundle(
        rules: List<AdminPromoRule>.of(_mockRules),
        vouchers: List<AdminVoucherItem>.of(_mockVouchers),
      );
    }
    final ApiResponse res = await client.get('/api/v1/promos');
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map || body['data'] is! Map) {
      throw Exception(_extractError(res, 'Gagal memuat data promo'));
    }
    final Map<Object?, Object?> data = body['data'] as Map<Object?, Object?>;
    final List<AdminPromoRule> rules = (data['rules'] is List
            ? data['rules'] as List<Object?>
            : const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map(AdminPromoRule.fromJson)
        .toList(growable: false);
    final List<AdminVoucherItem> vouchers = (data['vouchers'] is List
            ? data['vouchers'] as List<Object?>
            : const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map(AdminVoucherItem.fromJson)
        .toList(growable: false);
    return AdminPromoBundle(rules: rules, vouchers: vouchers);
  }

  Future<List<AdminPromoProductOption>> fetchActiveProducts() async {
    final ApiClient? client = _apiClient;
    if (client == null) return const <AdminPromoProductOption>[];
    final ApiResponse res = await client.get(
      '/api/v1/products',
      queryParameters: const <String, String>{'aktif': 'true'},
    );
    final Object? body = res.body;
    if (!res.isSuccess || body is! Map || body['data'] is! List) {
      return const <AdminPromoProductOption>[];
    }
    return (body['data'] as List<Object?>)
        .whereType<Map<Object?, Object?>>()
        .where((Map<Object?, Object?> m) => m['aktif'] != false)
        .map((Map<Object?, Object?> m) {
          return AdminPromoProductOption(
            id: int.tryParse('${m['id'] ?? 0}') ?? 0,
            namaBarang: m['namaBarang']?.toString() ?? 'Menu SOJU',
            hargaDefault: num.tryParse('${m['hargaDefault'] ?? 0}')?.round() ?? 0,
          );
        })
        .where((AdminPromoProductOption p) => p.id > 0)
        .toList(growable: false);
  }

  Future<void> saveRule({
    int? existingId,
    required String nama,
    required String tipe,
    required String tipePotongan,
    required double nilai,
    int minQty = 1,
    int? produkId,
    bool bolehDigabung = false,
    bool aktif = true,
    int durationDays = 14,
  }) async {
    final ApiClient? client = _apiClient;
    final DateTime nowUtc = DateTime.now().toUtc();
    final DateTime endUtc = nowUtc.add(Duration(days: durationDays));
    if (client == null) {
      final AdminPromoRule item = AdminPromoRule(
        id: existingId ?? _mockNextRuleId++,
        nama: nama,
        tipe: tipe,
        tipePotongan: tipePotongan,
        nilai: nilai,
        minQty: minQty,
        aktif: aktif,
        produkId: produkId,
        bolehDigabung: bolehDigabung,
        berlakuMulai: nowUtc.toLocal(),
        berlakuSampai: endUtc.toLocal(),
      );
      if (existingId != null) {
        final int idx = _mockRules.indexWhere((AdminPromoRule r) => r.id == existingId);
        if (idx >= 0) _mockRules[idx] = item;
      } else {
        _mockRules.insert(0, item);
      }
      return;
    }

    final Map<String, Object?> payload = <String, Object?>{
      'nama': nama,
      'tipe': tipe,
      'tipePotongan': tipePotongan,
      'nilai': nilai,
      'minQty': minQty,
      'produkId': produkId,
      'bolehDigabung': bolehDigabung,
      'aktif': aktif,
      'berlakuMulai': nowUtc.toIso8601String(),
      'berlakuSampai': endUtc.toIso8601String(),
    };
    final ApiResponse res = existingId == null
        ? await client.post('/api/v1/promos/rules', body: payload)
        : await client.put('/api/v1/promos/rules/$existingId', body: payload);
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal menyimpan aturan promo'));
    }
  }

  Future<void> toggleRule(AdminPromoRule rule, bool aktif) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      final int idx = _mockRules.indexWhere((AdminPromoRule r) => r.id == rule.id);
      if (idx >= 0) {
        _mockRules[idx] = AdminPromoRule(
          id: rule.id,
          nama: rule.nama,
          tipe: rule.tipe,
          tipePotongan: rule.tipePotongan,
          nilai: rule.nilai,
          minQty: rule.minQty,
          aktif: aktif,
          produkNama: rule.produkNama,
          berlakuMulai: rule.berlakuMulai,
          berlakuSampai: rule.berlakuSampai,
        );
      }
      return;
    }
    final ApiResponse res = await client.put(
      '/api/v1/promos/rules/${rule.id}',
      body: <String, Object?>{'aktif': aktif},
    );
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal mengubah status promo'));
    }
  }

  Future<void> deleteRule(int id) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      _mockRules.removeWhere((AdminPromoRule r) => r.id == id);
      return;
    }
    final ApiResponse res = await client.delete('/api/v1/promos/rules/$id');
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal menghapus promo'));
    }
  }

  Future<void> saveVoucher({
    int? existingId,
    required String kode,
    required String nama,
    required String tipePotongan,
    required double nilai,
    double minBelanja = 0,
    double? maksPotongan,
    int? kuotaTotal,
    bool bolehDigabung = true,
    bool aktif = true,
    int durationDays = 30,
  }) async {
    final ApiClient? client = _apiClient;
    final DateTime nowUtc = DateTime.now().toUtc();
    final DateTime endUtc = nowUtc.add(Duration(days: durationDays));
    final String normalizedCode = kode.trim().toUpperCase().replaceAll(' ', '');
    if (client == null) {
      final AdminVoucherItem item = AdminVoucherItem(
        id: existingId ?? _mockNextVoucherId++,
        kode: normalizedCode,
        nama: nama,
        tipePotongan: tipePotongan,
        nilai: nilai,
        minBelanja: minBelanja,
        maksPotongan:
            tipePotongan == 'PERSEN' && maksPotongan != null && maksPotongan > 0
                ? maksPotongan
                : null,
        kuotaTotal: kuotaTotal,
        aktif: aktif,
        berlakuSampai: endUtc.toLocal(),
      );
      if (existingId != null) {
        final int idx = _mockVouchers.indexWhere((AdminVoucherItem v) => v.id == existingId);
        if (idx >= 0) _mockVouchers[idx] = item;
      } else {
        _mockVouchers.insert(0, item);
      }
      return;
    }

    final Map<String, Object?> payload = <String, Object?>{
      'kode': normalizedCode,
      'nama': nama,
      'tipePotongan': tipePotongan,
      'nilai': nilai,
      'minBelanja': minBelanja,
      if (tipePotongan == 'PERSEN' && maksPotongan != null && maksPotongan > 0)
        'maksPotongan': maksPotongan,
      if (kuotaTotal != null && kuotaTotal > 0) 'kuotaTotal': kuotaTotal,
      'bolehDigabung': bolehDigabung,
      'aktif': aktif,
      'berlakuMulai': nowUtc.toIso8601String(),
      'berlakuSampai': endUtc.toIso8601String(),
    };
    final ApiResponse res = existingId == null
        ? await client.post('/api/v1/promos/vouchers', body: payload)
        : await client.put('/api/v1/promos/vouchers/$existingId', body: payload);
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal menyimpan voucher'));
    }
  }

  Future<void> toggleVoucher(AdminVoucherItem voucher, bool aktif) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      final int idx =
          _mockVouchers.indexWhere((AdminVoucherItem v) => v.id == voucher.id);
      if (idx >= 0) {
        _mockVouchers[idx] = AdminVoucherItem(
          id: voucher.id,
          kode: voucher.kode,
          nama: voucher.nama,
          tipePotongan: voucher.tipePotongan,
          nilai: voucher.nilai,
          minBelanja: voucher.minBelanja,
          maksPotongan: voucher.maksPotongan,
          kuotaTotal: voucher.kuotaTotal,
          kuotaTerpakai: voucher.kuotaTerpakai,
          aktif: aktif,
          berlakuSampai: voucher.berlakuSampai,
        );
      }
      return;
    }
    final ApiResponse res = await client.put(
      '/api/v1/promos/vouchers/${voucher.id}',
      body: <String, Object?>{'aktif': aktif},
    );
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal mengubah status voucher'));
    }
  }

  Future<void> deleteVoucher(int id) async {
    final ApiClient? client = _apiClient;
    if (client == null) {
      _mockVouchers.removeWhere((AdminVoucherItem v) => v.id == id);
      return;
    }
    final ApiResponse res = await client.delete('/api/v1/promos/vouchers/$id');
    if (!res.isSuccess) {
      throw Exception(_extractError(res, 'Gagal menghapus voucher'));
    }
  }
}
