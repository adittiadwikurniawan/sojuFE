// lib/domain/entities/admin_crm_entity.dart
//
// Entity domain Pelanggan & Kampanye CRM (`SUPER_ADMIN`).

import 'package:flutter/foundation.dart';

/// Ringkasan statistik pelanggan (`/api/v1/customers/summary`).
@immutable
class AdminCustomerSummary {
  const AdminCustomerSummary({
    this.total = 0,
    this.active = 0,
    this.inactive = 0,
    this.promoOptIn = 0,
    this.setia = 0,
    this.rutin = 0,
    this.lamaTidakOrder = 0,
    this.komplainTerbuka = 0,
  });

  final int total;
  final int active;
  final int inactive;
  final int promoOptIn;
  final int setia;
  final int rutin;
  final int lamaTidakOrder;
  final int komplainTerbuka;
}

/// Data satu akun pelanggan beserta profil 360° (`/api/v1/customers`).
@immutable
class AdminCustomerItem {
  const AdminCustomerItem({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.isActive = true,
    this.promoOptIn = false,
    this.orderCount = 0,
    this.totalBelanja = 0,
    this.rataRataOrder = 0,
    this.levelMember = 'Bronze',
    this.poinEstimasi = 0,
    this.segmen = 'PROSPEK',
    this.segmenLabel = 'Belum Pernah Order',
    this.menuFavorit = const <String>[],
    this.tags = const <String>[],
    this.catatanCrm = '',
    this.openComplaintsCount = 0,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final bool isActive;
  final bool promoOptIn;
  final int orderCount;
  final int totalBelanja;
  final int rataRataOrder;
  final String levelMember;
  final int poinEstimasi;
  final String segmen;
  final String segmenLabel;
  final List<String> menuFavorit;
  final List<String> tags;
  final String catatanCrm;
  final int openComplaintsCount;

  AdminCustomerItem copyWith({
    String? name,
    String? email,
    String? phone,
    bool? isActive,
    bool? promoOptIn,
    int? orderCount,
    int? totalBelanja,
    int? rataRataOrder,
    String? levelMember,
    int? poinEstimasi,
    String? segmen,
    String? segmenLabel,
    List<String>? menuFavorit,
    List<String>? tags,
    String? catatanCrm,
    int? openComplaintsCount,
  }) {
    return AdminCustomerItem(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      promoOptIn: promoOptIn ?? this.promoOptIn,
      orderCount: orderCount ?? this.orderCount,
      totalBelanja: totalBelanja ?? this.totalBelanja,
      rataRataOrder: rataRataOrder ?? this.rataRataOrder,
      levelMember: levelMember ?? this.levelMember,
      poinEstimasi: poinEstimasi ?? this.poinEstimasi,
      segmen: segmen ?? this.segmen,
      segmenLabel: segmenLabel ?? this.segmenLabel,
      menuFavorit: menuFavorit ?? this.menuFavorit,
      tags: tags ?? this.tags,
      catatanCrm: catatanCrm ?? this.catatanCrm,
      openComplaintsCount: openComplaintsCount ?? this.openComplaintsCount,
    );
  }
}

/// Kanal pengiriman kampanye sesuai enum Prisma `ChannelKampanye`.
enum CrmCampaignChannel {
  email(apiValue: 'EMAIL', label: 'Email Promo'),
  push(apiValue: 'PUSH', label: 'Notifikasi Aplikasi'),
  emailDanPush(apiValue: 'EMAIL_DAN_PUSH', label: 'Email + Notifikasi');

  const CrmCampaignChannel({
    required this.apiValue,
    required this.label,
  });

  final String apiValue;
  final String label;

  static CrmCampaignChannel fromApi(Object? raw) {
    return switch (raw?.toString()) {
      'PUSH' => CrmCampaignChannel.push,
      'EMAIL_DAN_PUSH' => CrmCampaignChannel.emailDanPush,
      _ => CrmCampaignChannel.email,
    };
  }
}

/// Segmen target kampanye CRM sesuai enum Prisma `SegmenKampanyePelanggan`.
enum CrmCampaignSegment {
  semuaBerizin(
    apiValue: 'SEMUA_BERIZIN',
    label: 'Semua Pelanggan Berizin Promo',
  ),
  belumPernahMemesan(
    apiValue: 'BELUM_PERNAH_MEMESAN',
    label: 'Belum Pernah Memesan',
  ),
  tidakMemesanLagi(
    apiValue: 'TIDAK_MEMESAN_LAGI',
    label: 'Lama Tidak Memesan',
  ),
  pelangganSetia(
    apiValue: 'PELANGGAN_SETIA',
    label: 'Pelanggan Setia',
  ),
  langgananRutin(
    apiValue: 'LANGGANAN_RUTIN',
    label: 'Langganan Rutin',
  ),
  byTag(
    apiValue: 'BY_TAG',
    label: 'Berdasarkan Tag Khusus',
  );

  const CrmCampaignSegment({
    required this.apiValue,
    required this.label,
  });

  final String apiValue;
  final String label;

  static CrmCampaignSegment fromApi(Object? raw) {
    return switch (raw?.toString()) {
      'BELUM_PERNAH_MEMESAN' => CrmCampaignSegment.belumPernahMemesan,
      'TIDAK_MEMESAN_LAGI' => CrmCampaignSegment.tidakMemesanLagi,
      'PELANGGAN_SETIA' => CrmCampaignSegment.pelangganSetia,
      'LANGGANAN_RUTIN' => CrmCampaignSegment.langgananRutin,
      'BY_TAG' => CrmCampaignSegment.byTag,
      _ => CrmCampaignSegment.semuaBerizin,
    };
  }
}

/// Satu kampanye CRM (`/api/v1/customer-campaigns`).
@immutable
class CrmCampaignItem {
  const CrmCampaignItem({
    required this.id,
    required this.title,
    required this.subject,
    required this.body,
    required this.segment,
    this.inactiveDays,
    this.authorName,
    this.channel = CrmCampaignChannel.email,
    this.filterTag,
    this.status = 'DRAF',
    this.totalTarget = 0,
    this.totalTerkirim = 0,
    this.totalGagal = 0,
  });

  final int id;
  final String title;
  final String subject;
  final String body;
  final CrmCampaignSegment segment;
  final int? inactiveDays;
  final String? authorName;
  final CrmCampaignChannel channel;
  final String? filterTag;
  final String status;
  final int totalTarget;
  final int totalTerkirim;
  final int totalGagal;

  bool get isDraft => status == 'DRAF';
}

/// Payload simpan draf kampanye CRM.
@immutable
class CrmCampaignDraft {
  const CrmCampaignDraft({
    required this.title,
    required this.subject,
    required this.body,
    required this.segment,
    this.inactiveDays,
    this.channel = CrmCampaignChannel.email,
    this.filterTag,
  });

  final String title;
  final String subject;
  final String body;
  final CrmCampaignSegment segment;
  final int? inactiveDays;
  final CrmCampaignChannel channel;
  final String? filterTag;
}

/// Satu data komplain pelanggan (`/api/v1/complaints`).
@immutable
class CrmComplaintItem {
  const CrmComplaintItem({
    required this.id,
    required this.pelangganId,
    required this.pelangganNama,
    this.pelangganEmail = '',
    this.pelangganTelepon,
    this.pesananId,
    this.pesananKode,
    required this.judul,
    required this.deskripsi,
    this.status = 'BARU',
    this.tanggapanAdmin,
    this.dibuatPada,
  });

  final int id;
  final int pelangganId;
  final String pelangganNama;
  final String pelangganEmail;
  final String? pelangganTelepon;
  final int? pesananId;
  final String? pesananKode;
  final String judul;
  final String deskripsi;
  final String status;
  final String? tanggapanAdmin;
  final String? dibuatPada;
}

/// Log pengiriman per pelanggan pada sebuah kampanye (`/api/v1/customer-campaigns/:id/logs`).
@immutable
class CrmCampaignLogItem {
  const CrmCampaignLogItem({
    required this.id,
    required this.pelangganNama,
    required this.pelangganEmail,
    required this.channel,
    required this.status,
    this.detailError,
  });

  final int id;
  final String pelangganNama;
  final String pelangganEmail;
  final String channel;
  final String status;
  final String? detailError;
}
