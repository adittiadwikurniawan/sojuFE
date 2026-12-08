// lib/domain/entities/admin_crm_entity.dart
//
// Entity domain Pelanggan & Kampanye CRM v3.1 (`ADMIN` & `SUPER_ADMIN`).

import 'package:flutter/foundation.dart';

/// Ringkasan statistik pelanggan (`/api/v1/customers/summary`).
@immutable
class AdminCustomerSummary {
  const AdminCustomerSummary({
    this.total = 0,
    this.active = 0,
    this.inactive = 0,
    this.promoOptIn = 0,
    this.perluFollowUp = 0,
  });

  final int total;
  final int active;
  final int inactive;
  final int promoOptIn;
  final int perluFollowUp;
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
    this.segmen = 'PERLU_FOLLOW_UP',
    this.segmenLabel = 'Perlu Follow-Up',
    this.menuFavorit = const <String>[],
    this.tags = const <String>[],
    this.catatanCrm = '',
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
  final String segmen;
  final String segmenLabel;
  final List<String> menuFavorit;
  final List<String> tags;
  final String catatanCrm;

  AdminCustomerItem copyWith({
    String? name,
    String? email,
    String? phone,
    bool? isActive,
    bool? promoOptIn,
    int? orderCount,
    int? totalBelanja,
    int? rataRataOrder,
    String? segmen,
    String? segmenLabel,
    List<String>? menuFavorit,
    List<String>? tags,
    String? catatanCrm,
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
      segmen: segmen ?? this.segmen,
      segmenLabel: segmenLabel ?? this.segmenLabel,
      menuFavorit: menuFavorit ?? this.menuFavorit,
      tags: tags ?? this.tags,
      catatanCrm: catatanCrm ?? this.catatanCrm,
    );
  }
}

/// Kanal pengiriman kampanye sesuai enum Prisma `ChannelKampanye` v3.1.
enum CrmCampaignChannel {
  email(apiValue: 'EMAIL', label: 'Email Promo'),
  push(apiValue: 'PUSH', label: 'Notifikasi Aplikasi'),
  emailDanPush(apiValue: 'EMAIL_DAN_PUSH', label: 'Email + Notifikasi'),
  whatsapp(apiValue: 'WHATSAPP', label: 'WhatsApp 1-Klik');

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
      'WHATSAPP' => CrmCampaignChannel.whatsapp,
      _ => CrmCampaignChannel.email,
    };
  }
}

/// Segmen target kampanye CRM sesuai enum Prisma `SegmenKampanyePelanggan` v3.1 (3-pill).
enum CrmCampaignSegment {
  semuaBerizin(
    apiValue: 'SEMUA_BERIZIN',
    label: 'Semua Pelanggan Berizin Promo',
  ),
  pelangganAktif(
    apiValue: 'PELANGGAN_AKTIF',
    label: 'Pelanggan Aktif',
  ),
  perluFollowUp(
    apiValue: 'PERLU_FOLLOW_UP',
    label: 'Perlu Follow-Up',
  );

  const CrmCampaignSegment({
    required this.apiValue,
    required this.label,
  });

  final String apiValue;
  final String label;

  static CrmCampaignSegment fromApi(Object? raw) {
    return switch (raw?.toString()) {
      'PELANGGAN_AKTIF' => CrmCampaignSegment.pelangganAktif,
      'PERLU_FOLLOW_UP' => CrmCampaignSegment.perluFollowUp,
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

/// Satu penerima pada antrean Broadcast WhatsApp 1-Klik (`/api/v1/customer-campaigns/:id/whatsapp-queue`).
@immutable
class CrmWhatsappQueueItem {
  const CrmWhatsappQueueItem({
    required this.pelangganId,
    required this.nama,
    required this.noTelepon,
    required this.message,
    required this.waUrl,
    this.menuFavorit,
  });

  final int pelangganId;
  final String nama;
  final String noTelepon;
  final String? menuFavorit;
  final String message;
  final String waUrl;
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
