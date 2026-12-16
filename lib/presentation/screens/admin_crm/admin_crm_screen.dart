// lib/presentation/screens/admin_crm/admin_crm_screen.dart
//
// Layar Pelanggan & CRM 360° serta Broadcast Kampanye v3.1 (`/admin/crm`).

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../../data/data_providers.dart';
import '../../../domain/entities/admin_crm_entity.dart';
import '../../providers/admin_crm/admin_crm_controller.dart';
import '../../utils/external_launcher.dart';
import '../../utils/format.dart';

class AdminCrmScreen extends StatefulWidget {
  const AdminCrmScreen({
    super.key = const Key('admin_crm_screen'),
    required this.controllerFactory,
    this.onBack,
    this.isSuperAdmin = true,
  });

  final AdminCrmController Function() controllerFactory;
  final VoidCallback? onBack;
  final bool isSuperAdmin;

  @override
  State<AdminCrmScreen> createState() => _AdminCrmScreenState();
}

class _AdminCrmScreenState extends State<AdminCrmScreen> {
  late final AdminCrmController _controller;
  final TextEditingController _searchController = TextEditingController();

  int? _busyCampaignId;

  static const List<({String code, String label})> _segmentFilters =
      <({String code, String label})>[
    (code: 'SEMUA', label: 'Semua'),
    (code: 'AKTIF', label: 'Pelanggan Aktif'),
    (code: 'PERLU_FOLLOW_UP', label: 'Perlu Follow-Up'),
  ];

  static const List<String> _suggestedTags = <String>[
    'VIP',
    'Suka Pedas',
    'Reseller',
    'Hemat',
    'Kantor',
  ];

  @override
  void initState() {
    super.initState();
    _controller = widget.controllerFactory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.loadAll(includeCampaigns: widget.isSuperAdmin);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? SojuColors.expense : SojuColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ===========================================================================
  // BOTTOM SHEET PROFIL PELANGGAN 360° (TAG, CATATAN, WA FOLLOW-UP)
  // ===========================================================================

  Future<void> _openCustomerDetailSheet(AdminCustomerItem customer) async {
    final TextEditingController tagsCtrl = TextEditingController(
      text: customer.tags.join(', '),
    );
    final TextEditingController notesCtrl = TextEditingController(
      text: customer.catatanCrm,
    );
    bool promoOptIn = customer.promoOptIn;
    bool saving = false;

    final String favMenu = customer.menuFavorit.isNotEmpty
        ? customer.menuFavorit.first.split(' (').first
        : 'menu favorit SOJU';

    final List<({String label, String text})> waTemplates =
        <({String label, String text})>[
      (
        label: 'Sapa Kangen',
        text:
            'Halo Kak ${customer.name}! Lama nggak lihat pesanan Kakak di SOJU FnB nih. Stok $favMenu lagi fresh hari ini, yuk mampir lagi!',
      ),
      (
        label: 'Info Promo',
        text:
            'Halo Kak ${customer.name}! Terima kasih sudah jadi pelanggan setia SOJU FnB. Ada promo spesial minggu ini buat Kakak!',
      ),
      (
        label: 'Cek Kepuasan',
        text:
            'Halo Kak ${customer.name}, terima kasih sudah pesan di SOJU FnB. Bagaimana rasa pesanan terakhirnya? Kalau ada masukan boleh langsung kabari kami ya!',
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SojuColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final double bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: SojuColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: SojuColors.blueSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            customer.name.isNotEmpty
                                ? customer.name.substring(0, 1).toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: SojuColors.brandNavy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                customer.name,
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: SojuColors.ink,
                                ),
                              ),
                              Text(
                                customer.email,
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 12.5,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          icon: const Icon(CupertinoIcons.xmark, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        _BadgeChip(
                          label: customer.segmenLabel,
                          bg: SojuColors.infoSoft,
                          fg: SojuColors.primaryDeep,
                        ),
                        _BadgeChip(
                          label: customer.promoOptIn
                              ? 'Izin Promo Aktif'
                              : 'Tanpa Promo',
                          bg: customer.promoOptIn
                              ? SojuColors.incomeSoft
                              : SojuColors.field,
                          fg: customer.promoOptIn
                              ? SojuColors.positive
                              : SojuColors.inkMuted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // KPI 360° Grid
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _MiniKpiCard(
                            label: 'Total Belanja',
                            value: formatRupiah(customer.totalBelanja),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniKpiCard(
                            label: 'Rata-rata Order',
                            value: formatRupiah(customer.rataRataOrder),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _MiniKpiCard(
                            label: 'Total Pesanan',
                            value: '${customer.orderCount} pesanan',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniKpiCard(
                            label: 'Status Segmen',
                            value: customer.segmenLabel,
                          ),
                        ),
                      ],
                    ),

                    if (customer.menuFavorit.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      const Text(
                        'Menu Favorit',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: customer.menuFavorit
                            .map(
                              (String m) => _BadgeChip(
                                label: m,
                                bg: SojuColors.amberSoft,
                                fg: SojuColors.amberInk,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],

                    // Follow-Up WhatsApp 1-Klik
                    if (customer.phone != null &&
                        customer.phone!.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      const Text(
                        'Follow-Up WhatsApp 1-Klik',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: waTemplates
                            .map(
                              (({String label, String text}) tpl) =>
                                  OutlinedButton.icon(
                                onPressed: () =>
                                    launchWhatsAppCustomerFollowUp(
                                  context,
                                  phone: customer.phone!,
                                  message: tpl.text,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: SojuColors.whatsappGreen,
                                  side: const BorderSide(
                                    color: SojuColors.whatsappGreen,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  CupertinoIcons.chat_bubble_text_fill,
                                  size: 14,
                                ),
                                label: Text(
                                  tpl.label,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.family,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Text(
                      'Tag & Catatan Internal Tim',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _suggestedTags.map((String tag) {
                        return ActionChip(
                          label: Text(
                            '+ $tag',
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor: SojuColors.homeBackground,
                          side: const BorderSide(color: SojuColors.hairline),
                          onPressed: () {
                            final List<String> current = tagsCtrl.text
                                .split(',')
                                .map((String s) => s.trim())
                                .where((String s) => s.isNotEmpty)
                                .toList();
                            if (!current.contains(tag)) {
                              current.add(tag);
                              tagsCtrl.text = current.join(', ');
                            }
                          },
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('crm_detail_tags_input'),
                      controller: tagsCtrl,
                      decoration: _inputDecoration(
                        'Tag Pelanggan (pisahkan dengan koma)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('crm_detail_notes_input'),
                      controller: notesCtrl,
                      maxLines: 3,
                      decoration: _inputDecoration('Catatan Internal Tim'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: SojuColors.primary,
                      title: const Text(
                        'Izinkan Broadcast Promo & Voucher',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      value: promoOptIn,
                      onChanged: (bool val) =>
                          setSheetState(() => promoOptIn = val),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      key: const Key('crm_detail_save_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              final List<String> parsedTags = tagsCtrl.text
                                  .split(',')
                                  .map((String s) => s.trim())
                                  .where((String s) => s.isNotEmpty)
                                  .toSet()
                                  .toList(growable: false);
                              final String? err =
                                  await DataProviders.updateCustomerCrm(
                                customerId: customer.id,
                                catatanCrm: notesCtrl.text.trim(),
                                tags: parsedTags,
                                promosiDiizinkan: promoOptIn,
                              );
                              if (!ctx.mounted) return;
                              setSheetState(() => saving = false);
                              if (err != null) {
                                _showSnack(err, isError: true);
                                return;
                              }
                              _controller.updateCustomerCrmLocal(
                                customerId: customer.id,
                                catatanCrm: notesCtrl.text.trim(),
                                tags: parsedTags,
                                promoOptIn: promoOptIn,
                              );
                              Navigator.of(sheetCtx).pop();
                              _showSnack(
                                'Pengaturan CRM pelanggan berhasil disimpan.',
                              );
                              await _controller.loadAll(
                                includeCampaigns: widget.isSuperAdmin,
                              );
                            },
                      child: Text(
                        saving ? 'Menyimpan...' : 'Simpan Catatan CRM',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }


  // ===========================================================================
  // BOTTOM SHEET KAMPANYE BROADCAST (COMPOSER + UJI COBA + KIRIM + LOGS)
  // ===========================================================================

  Future<void> _openCampaignSheet({CrmCampaignItem? existing}) async {
    final TextEditingController titleCtrl =
        TextEditingController(text: existing?.title ?? '');
    final TextEditingController subjectCtrl =
        TextEditingController(text: existing?.subject ?? '');
    final TextEditingController bodyCtrl =
        TextEditingController(text: existing?.body ?? '');
    final TextEditingController daysCtrl = TextEditingController(
      text: existing?.inactiveDays?.toString() ?? '30',
    );
    final TextEditingController tagCtrl = TextEditingController(
      text: existing?.filterTag ?? '',
    );
    CrmCampaignSegment segment =
        existing?.segment ?? CrmCampaignSegment.semuaBerizin;
    CrmCampaignChannel channel =
        existing?.channel ?? CrmCampaignChannel.email;
    int? previewCount;

    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SojuColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final double bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      existing == null
                          ? 'Buat Kampanye Broadcast Promo'
                          : 'Ubah Kampanye Broadcast Promo',
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: SojuColors.blueSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: const Row(
                        children: <Widget>[
                          Icon(
                            CupertinoIcons.paperplane_fill,
                            size: 15,
                            color: SojuColors.brandNavy,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hanya dikirim ke pelanggan yang mengizinkan promo. Kuota email gratis Brevo 300/hari.',
                              style: TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 11.5,
                                color: SojuColors.brandNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      decoration: _inputDecoration('Judul Kampanye Internal'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<CrmCampaignChannel>(
                      value: channel,
                      decoration: _inputDecoration('Kanal Pengiriman'),
                      items: CrmCampaignChannel.values
                          .map(
                            (CrmCampaignChannel ch) =>
                                DropdownMenuItem<CrmCampaignChannel>(
                              value: ch,
                              child: Text(ch.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (CrmCampaignChannel? val) {
                        if (val != null) {
                          setSheetState(() => channel = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subjectCtrl,
                      decoration: _inputDecoration('Subjek Pesan / Email'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<CrmCampaignSegment>(
                      value: segment,
                      decoration: _inputDecoration('Segmen Pelanggan'),
                      items: CrmCampaignSegment.values
                          .map(
                            (CrmCampaignSegment s) =>
                                DropdownMenuItem<CrmCampaignSegment>(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (CrmCampaignSegment? val) {
                        if (val != null) {
                          setSheetState(() {
                            segment = val;
                            previewCount = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        const Text(
                          'Sisipkan:',
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12,
                            color: SojuColors.inkMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          label: const Text(
                            '+ {{nama}}',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () {
                            bodyCtrl.text = '${bodyCtrl.text} {{nama}}'.trim();
                          },
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          label: const Text(
                            '+ {{menu_favorit}}',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () {
                            bodyCtrl.text =
                                '${bodyCtrl.text} {{menu_favorit}}'.trim();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: bodyCtrl,
                      maxLines: 4,
                      decoration: _inputDecoration('Isi Pesan Promosi'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: () async {
                            final int? days =
                                int.tryParse(daysCtrl.text.trim());
                            final int? count = await _controller.previewTarget(
                              segment: segment,
                              inactiveDays: days,
                              filterTag: tagCtrl.text.trim(),
                            );
                            if (ctx.mounted && count != null) {
                              setSheetState(() => previewCount = count);
                            }
                          },
                          icon: const Icon(CupertinoIcons.eye, size: 16),
                          label: const Text('Cek Estimasi'),
                        ),
                        if (previewCount != null) ...<Widget>[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '$previewCount pelanggan memenuhi kriteria',
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SojuColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        final String title = titleCtrl.text.trim();
                        final String subject = subjectCtrl.text.trim();
                        final String body = bodyCtrl.text.trim();
                        if (title.isEmpty || subject.isEmpty || body.isEmpty) {
                          return;
                        }
                        final bool ok = await _controller.saveCampaign(
                          existingId: existing?.id,
                          draft: CrmCampaignDraft(
                            title: title,
                            subject: subject,
                            body: body,
                            segment: segment,
                            channel: channel,
                          ),
                        );
                        if (ok && sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop(true);
                        }
                      },
                      child: const Text('Simpan Draf Kampanye'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      _showSnack('Draf kampanye CRM berhasil disimpan.');
    }
  }

  Future<void> _handleTestSendCampaign(CrmCampaignItem item) async {
    setState(() => _busyCampaignId = item.id);
    try {
      final String msg = await DataProviders.testSendCampaign(item.id);
      _showSnack(msg);
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _busyCampaignId = null);
    }
  }

  Future<void> _handleDispatchCampaign(CrmCampaignItem item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogCtx) {
        return AlertDialog(
          title: const Text('Kirim Broadcast Sekarang?'),
          content: Text(
            'Kampanye "${item.title}" akan dikirim lewat ${item.channel.label} ke segmen ${item.segment.label}. Setelah dikirim, kampanye tidak bisa dikirim ulang.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: SojuColors.primary,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Kirim Sekarang'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;

    setState(() => _busyCampaignId = item.id);
    try {
      final String msg = await DataProviders.dispatchCampaign(item.id);
      _showSnack(msg);
      await _controller.loadAll();
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _busyCampaignId = null);
    }
  }

  Future<void> _openWhatsappQueueSheet(CrmCampaignItem item) async {
    final List<CrmWhatsappQueueItem> queue =
        await DataProviders.fetchCampaignWhatsappQueue(item.id);
    if (!mounted) return;
    final Set<int> sentIds = <int>{};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SojuColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext innerCtx, StateSetter setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Antrean Kirim WhatsApp',
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: SojuColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '${sentIds.length}/${queue.length} dibuka',
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SojuColors.whatsappGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Klik Kirim WA per pelanggan untuk membuka pesan promo yang sudah dipersonalisasi otomatis.',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12.5,
                      color: SojuColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (queue.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'Belum ada pelanggan dengan nomor WhatsApp valid pada segmen ini.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 420),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: queue.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, int i) {
                          final CrmWhatsappQueueItem row = queue[i];
                          final bool done = sentIds.contains(row.pelangganId);
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: done
                                  ? const Color(0xFFF0FDF4)
                                  : SojuColors.field,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: done
                                    ? const Color(0xFFBBF7D0)
                                    : SojuColors.hairline,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        row.nama,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.family,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: SojuColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        row.noTelepon,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.family,
                                          fontSize: 12,
                                          color: SojuColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () {
                                    setSheetState(
                                      () => sentIds.add(row.pelangganId),
                                    );
                                    launchExternalUrl(
                                      innerCtx,
                                      row.waUrl,
                                      failureMessage:
                                          'Tidak dapat membuka WhatsApp untuk ${row.nama}.',
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: done
                                        ? SojuColors.positive
                                        : SojuColors.whatsappGreen,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  icon: Icon(
                                    done
                                        ? CupertinoIcons.checkmark_alt
                                        : CupertinoIcons.chat_bubble_text_fill,
                                    size: 14,
                                  ),
                                  label: Text(done ? 'Dibuka' : 'Kirim WA'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openCampaignLogsSheet(CrmCampaignItem item) async {
    final List<CrmCampaignLogItem> logs =
        await DataProviders.fetchCampaignLogs(item.id);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SojuColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Laporan Kirim: ${item.title}',
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: SojuColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Terkirim ${item.totalTerkirim} • Gagal ${item.totalGagal} • Target ${item.totalTarget}',
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 12.5,
                  color: SojuColors.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              if (logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Belum ada catatan pengiriman.',
                      style: TextStyle(color: SojuColors.inkMuted),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: logs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, int i) {
                      final CrmCampaignLogItem l = logs[i];
                      final bool ok = l.status == 'TERKIRIM';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${l.pelangganNama} (${l.channel})',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          l.detailError ?? l.pelangganEmail,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: _BadgeChip(
                          label: ok ? 'Terkirim' : 'Gagal',
                          bg: ok ? SojuColors.incomeSoft : SojuColors.expenseSoft,
                          fg: ok ? SojuColors.positive : SojuColors.expense,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: SojuColors.homeBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SojuColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SojuColors.hairline),
      ),
    );
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: SojuColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = math.min(constraints.maxWidth, 480);
            final double scale = width / 430;

            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? _) {
                    final AdminCrmState state = _controller.state;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildTopBar(scale, topInset, state),
                        _buildSummaryRow(scale, state.summary),
                        _buildTabSwitcher(scale, state),
                        if (state.errorMessage != null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              16 * scale,
                              6 * scale,
                              16 * scale,
                              0,
                            ),
                            child: Container(
                              padding: EdgeInsets.all(10 * scale),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12 * scale),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    CupertinoIcons.exclamationmark_circle,
                                    color: SojuColors.expense,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.errorMessage!,
                                      style: TextStyle(
                                        fontFamily: AppTypography.family,
                                        fontSize: 12 * scale,
                                        color: SojuColors.expense,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      CupertinoIcons.xmark,
                                      size: 16,
                                    ),
                                    onPressed: _controller.clearError,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Expanded(
                          child: state.isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: SojuColors.primary,
                                  ),
                                )
                              : switch (state.activeTab) {
                                  AdminCrmTab.customers =>
                                    _buildCustomersTab(scale, state),
                                  AdminCrmTab.campaigns =>
                                    _buildCampaignsTab(scale, state),
                                },
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(double scale, double topInset, AdminCrmState state) {
    return Container(
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28 * scale),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x18000000),
            offset: Offset(0, 2),
            blurRadius: 12,
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        16 * scale,
        math.max(12 * scale, 22 * scale - topInset),
        16 * scale,
        16 * scale,
      ),
      child: Row(
        children: <Widget>[
          if (widget.onBack != null) ...<Widget>[
            GestureDetector(
              key: const Key('super_admin_module_back'),
              onTap: widget.onBack,
              child: Container(
                width: 42 * scale,
                height: 42 * scale,
                decoration: const BoxDecoration(
                  color: SojuColors.field,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.back,
                  size: 18 * scale,
                  color: SojuColors.ink,
                ),
              ),
            ),
            SizedBox(width: 12 * scale),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Pelanggan & CRM',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 19 * scale,
                    fontWeight: FontWeight.w700,
                    color: SojuColors.ink,
                  ),
                ),
                Text(
                  'Profil 360°, tindak lanjut WA & broadcast promo',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12 * scale,
                    color: SojuColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (state.activeTab == AdminCrmTab.campaigns && widget.isSuperAdmin)
            FilledButton.icon(
              key: const Key('admin_crm_add_campaign'),
              onPressed: () => _openCampaignSheet(),
              style: FilledButton.styleFrom(
                backgroundColor: SojuColors.primary,
                padding: EdgeInsets.symmetric(
                  horizontal: 12 * scale,
                  vertical: 10 * scale,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14 * scale),
                ),
              ),
              icon: const Icon(CupertinoIcons.add, size: 16),
              label: const Text('Kampanye'),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(double scale, AdminCustomerSummary s) {
    final List<({String label, String val})> items = <({
      String label,
      String val,
    })>[
      (label: 'Total', val: '${s.total}'),
      (label: 'Aktif', val: '${s.active}'),
      (label: 'Follow-Up', val: '${s.perluFollowUp}'),
      (label: 'Izin Promo', val: '${s.promoOptIn}'),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16 * scale, 12 * scale, 16 * scale, 4 * scale),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: 6 * scale),
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(
                  vertical: 9 * scale,
                  horizontal: 4 * scale,
                ),
                decoration: BoxDecoration(
                  color: SojuColors.surface,
                  borderRadius: BorderRadius.circular(14 * scale),
                  border: Border.all(color: SojuColors.hairline),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      items[i].val,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.primaryDeep,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 10 * scale,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabSwitcher(double scale, AdminCrmState state) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16 * scale, 8 * scale, 16 * scale, 4 * scale),
      child: Container(
        padding: EdgeInsets.all(4 * scale),
        decoration: BoxDecoration(
          color: SojuColors.surface,
          borderRadius: BorderRadius.circular(14 * scale),
          border: Border.all(color: SojuColors.hairline),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _CrmTabButton(
                label: 'Pelanggan (${state.customers.length})',
                selected: state.activeTab == AdminCrmTab.customers,
                onTap: () => _controller.selectTab(AdminCrmTab.customers),
              ),
            ),
            if (widget.isSuperAdmin)
              Expanded(
                child: _CrmTabButton(
                  label: 'Kampanye CRM (${state.campaigns.length})',
                  selected: state.activeTab == AdminCrmTab.campaigns,
                  onTap: () => _controller.selectTab(AdminCrmTab.campaigns),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomersTab(double scale, AdminCrmState state) {
    final List<AdminCustomerItem> visible = state.visibleCustomers;

    return Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(16 * scale, 8 * scale, 16 * scale, 6 * scale),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (String q) => _controller.loadAll(query: q),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau email pelanggan...',
                    prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                    filled: true,
                    fillColor: SojuColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14 * scale),
                      borderSide: const BorderSide(color: SojuColors.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14 * scale),
                      borderSide: const BorderSide(color: SojuColors.hairline),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8 * scale),
              PopupMenuButton<String>(
                initialValue: state.statusFilter,
                onSelected: (String s) => _controller.loadAll(status: s),
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'semua', child: Text('Semua')),
                  PopupMenuItem<String>(value: 'aktif', child: Text('Aktif')),
                  PopupMenuItem<String>(
                    value: 'nonaktif',
                    child: Text('Nonaktif'),
                  ),
                ],
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12 * scale,
                    vertical: 11 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: SojuColors.surface,
                    borderRadius: BorderRadius.circular(14 * scale),
                    border: Border.all(color: SojuColors.hairline),
                  ),
                  child: const Icon(
                    CupertinoIcons.slider_horizontal_3,
                    color: SojuColors.ink,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Segment filter pills
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16 * scale),
            itemCount: _segmentFilters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, int i) {
              final ({String code, String label}) seg = _segmentFilters[i];
              final bool selected = state.segmentFilter == seg.code;
              return ChoiceChip(
                label: Text(
                  seg.label,
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : SojuColors.inkMuted,
                  ),
                ),
                selected: selected,
                selectedColor: SojuColors.primary,
                backgroundColor: SojuColors.surface,
                side: const BorderSide(color: SojuColors.hairline),
                onSelected: (_) => _controller.selectSegmentFilter(seg.code),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.person_2,
                        size: 46 * scale,
                        color: SojuColors.inkMuted,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Belum ada akun pelanggan pada segmen ini.',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontWeight: FontWeight.w600,
                          color: SojuColors.ink,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _controller.loadAll(),
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      16 * scale,
                      6 * scale,
                      16 * scale,
                      32 * scale,
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => SizedBox(height: 10 * scale),
                    itemBuilder: (BuildContext context, int index) {
                      final AdminCustomerItem c = visible[index];
                      return InkWell(
                        key: Key('crm_customer_card_${c.id}'),
                        borderRadius: BorderRadius.circular(16 * scale),
                        onTap: () => _openCustomerDetailSheet(c),
                        child: Container(
                          padding: EdgeInsets.all(14 * scale),
                          decoration: BoxDecoration(
                            color: SojuColors.surface,
                            borderRadius: BorderRadius.circular(16 * scale),
                            border: Border.all(color: SojuColors.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      c.name,
                                      style: TextStyle(
                                        fontFamily: AppTypography.family,
                                        fontSize: 15 * scale,
                                        fontWeight: FontWeight.w700,
                                        color: SojuColors.ink,
                                      ),
                                    ),
                                  ),
                                  _BadgeChip(
                                    label: c.segmenLabel,
                                    bg: c.segmen == 'AKTIF'
                                        ? SojuColors.incomeSoft
                                        : SojuColors.amberSoft,
                                    fg: c.segmen == 'AKTIF'
                                        ? SojuColors.positive
                                        : SojuColors.amberInk,
                                  ),
                                  if (widget.isSuperAdmin)
                                    Switch(
                                      activeColor: SojuColors.primary,
                                      value: c.isActive,
                                      onChanged: (bool val) =>
                                          _controller.toggleCustomerStatus(
                                        customer: c,
                                        isActive: val,
                                      ),
                                    ),
                                ],
                              ),
                              Text(
                                c.email,
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 12.5 * scale,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                              if (c.phone != null) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  c.phone!,
                                  style: TextStyle(
                                    fontFamily: AppTypography.family,
                                    fontSize: 12 * scale,
                                    color: SojuColors.inkMuted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: <Widget>[
                                  _BadgeChip(
                                    label: '${c.orderCount} Pesanan',
                                    bg: SojuColors.infoSoft,
                                    fg: SojuColors.primary,
                                  ),
                                  if (c.totalBelanja > 0)
                                    _BadgeChip(
                                      label: formatRupiah(c.totalBelanja),
                                      bg: const Color(0xFFF1F5F9),
                                      fg: SojuColors.ink,
                                    ),
                                  _BadgeChip(
                                    label: c.segmenLabel,
                                    bg: SojuColors.blueSoft,
                                    fg: SojuColors.brandNavy,
                                  ),
                                  InkWell(
                                    key: Key('crm_promo_toggle_${c.id}'),
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () async {
                                      final ScaffoldMessengerState messenger =
                                          ScaffoldMessenger.of(context);
                                      final String? err =
                                          await DataProviders.updateCustomerCrm(
                                        customerId: c.id,
                                        catatanCrm: c.catatanCrm,
                                        tags: c.tags,
                                        promosiDiizinkan: !c.promoOptIn,
                                      );
                                      if (!mounted) return;
                                      if (err != null) {
                                        messenger.showSnackBar(
                                          SnackBar(content: Text(err)),
                                        );
                                      } else {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              !c.promoOptIn
                                                  ? 'Izin promo diaktifkan untuk ${c.name}.'
                                                  : 'Izin promo dimatikan untuk ${c.name}.',
                                            ),
                                          ),
                                        );
                                        await _controller.loadAll();
                                      }
                                    },
                                    child: _BadgeChip(
                                      label: c.promoOptIn
                                          ? 'Izin Promo ✓'
                                          : 'Tanpa Promo (Ketuk Aktifkan)',
                                      bg: c.promoOptIn
                                          ? SojuColors.incomeSoft
                                          : SojuColors.field,
                                      fg: c.promoOptIn
                                          ? SojuColors.positive
                                          : SojuColors.inkMuted,
                                    ),
                                  ),
                                  ...c.tags.take(2).map(
                                        (String tag) => _BadgeChip(
                                          label: '#$tag',
                                          bg: SojuColors.amberSoft,
                                          fg: SojuColors.amberInk,
                                        ),
                                      ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }


  Widget _buildCampaignsTab(double scale, AdminCrmState state) {
    if (state.campaigns.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              CupertinoIcons.speaker_2,
              size: 46 * scale,
              color: SojuColors.inkMuted,
            ),
            const SizedBox(height: 10),
            const Text(
              'Belum ada draf kampanye promosi.',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontWeight: FontWeight.w600,
                color: SojuColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _openCampaignSheet(),
              child: const Text('Buat Kampanye Baru'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _controller.loadAll(),
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16 * scale, 8 * scale, 16 * scale, 32 * scale),
        itemCount: state.campaigns.length,
        separatorBuilder: (_, __) => SizedBox(height: 10 * scale),
        itemBuilder: (BuildContext context, int index) {
          final CrmCampaignItem item = state.campaigns[index];
          final bool isBusy = _busyCampaignId == item.id;
          return Container(
            padding: EdgeInsets.all(15 * scale),
            decoration: BoxDecoration(
              color: SojuColors.surface,
              borderRadius: BorderRadius.circular(16 * scale),
              border: Border.all(color: SojuColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    _BadgeChip(
                      label: item.segment.label,
                      bg: SojuColors.infoSoft,
                      fg: SojuColors.primary,
                    ),
                    _BadgeChip(
                      label: item.channel.label,
                      bg: const Color(0xFFF1F5F9),
                      fg: SojuColors.ink,
                    ),
                    _buildCampaignStatusBadge(item.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 15 * scale,
                    fontWeight: FontWeight.w700,
                    color: SojuColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Subjek: ${item.subject}',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12.5 * scale,
                    fontWeight: FontWeight.w600,
                    color: SojuColors.primaryDeep,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.body,
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12.5 * scale,
                    height: 1.4,
                    color: SojuColors.inkMuted,
                  ),
                ),
                if (item.isDraft) ...<Widget>[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (_) {
                      final int est = state.customers.where((AdminCustomerItem c) {
                        if (!c.isActive || !c.promoOptIn) return false;
                        return switch (item.segment) {
                          CrmCampaignSegment.semuaBerizin => true,
                          CrmCampaignSegment.pelangganAktif => c.segmen == 'AKTIF',
                          CrmCampaignSegment.perluFollowUp =>
                            c.segmen == 'PERLU_FOLLOW_UP',
                        };
                      }).length;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'Estimasi penerima: $est pelanggan aktif (izin promo)',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: SojuColors.brandNavy,
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (!item.isDraft) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Hasil kirim: ${item.totalTerkirim}/${item.totalTarget} terkirim${item.totalGagal > 0 ? ' • ${item.totalGagal} gagal' : ''}',
                    style: const TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SojuColors.positive,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (item.isDraft)
                      OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => _openCampaignSheet(existing: item),
                        icon: const Icon(CupertinoIcons.pencil, size: 15),
                        label: const Text('Ubah'),
                      ),
                    OutlinedButton.icon(
                      key: Key('campaign_wa_queue_${item.id}'),
                        onPressed: isBusy
                            ? null
                            : () => _openWhatsappQueueSheet(item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SojuColors.whatsappGreen,
                          side: const BorderSide(color: Color(0xFFA7F3D0)),
                        ),
                        icon: const Icon(
                          CupertinoIcons.chat_bubble_text_fill,
                          size: 14,
                        ),
                        label: const Text('Buka WA'),
                      ),
                    OutlinedButton.icon(
                      key: Key('campaign_test_send_${item.id}'),
                      onPressed: isBusy
                          ? null
                          : () => _handleTestSendCampaign(item),
                      icon: const Icon(CupertinoIcons.mail, size: 15),
                      label: const Text('Uji Coba'),
                    ),
                    if (item.isDraft)
                      FilledButton.icon(
                        key: Key('campaign_dispatch_${item.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: SojuColors.primary,
                        ),
                        onPressed: isBusy
                            ? null
                            : () => _handleDispatchCampaign(item),
                        icon: const Icon(
                          CupertinoIcons.paperplane_fill,
                          size: 14,
                        ),
                        label: Text(isBusy ? 'Mengirim...' : 'Kirim Broadcast'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => _openCampaignLogsSheet(item),
                        icon: const Icon(CupertinoIcons.doc_text, size: 15),
                        label: const Text('Laporan'),
                      ),
                    TextButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _controller.deleteCampaign(item.id),
                      style: TextButton.styleFrom(
                        foregroundColor: SojuColors.expense,
                      ),
                      icon: const Icon(CupertinoIcons.trash, size: 15),
                      label: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCampaignStatusBadge(String status) {
    return switch (status) {
      'TERKIRIM' => const _BadgeChip(
          label: 'Terkirim',
          bg: SojuColors.incomeSoft,
          fg: SojuColors.positive,
        ),
      'SEBAGIAN_GAGAL' => const _BadgeChip(
          label: 'Sebagian Gagal',
          bg: SojuColors.amberSoft,
          fg: SojuColors.amberInk,
        ),
      'GAGAL' => const _BadgeChip(
          label: 'Gagal',
          bg: SojuColors.expenseSoft,
          fg: SojuColors.expense,
        ),
      'MENGIRIM' => const _BadgeChip(
          label: 'Mengirim...',
          bg: SojuColors.blueSoft,
          fg: SojuColors.brandNavy,
        ),
      _ => const _BadgeChip(
          label: 'Draf',
          bg: SojuColors.field,
          fg: SojuColors.inkMuted,
        ),
    };
  }
}

class _MiniKpiCard extends StatelessWidget {
  const _MiniKpiCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: SojuColors.homeBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SojuColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 11,
              color: SojuColors.inkMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: SojuColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _CrmTabButton extends StatelessWidget {
  const _CrmTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? SojuColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : SojuColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTypography.family,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
