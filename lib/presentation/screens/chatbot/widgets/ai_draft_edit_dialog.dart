import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../core/utils/rupiah_input_formatter.dart';
import '../../../../domain/entities/ai_chat_entity.dart';
import '../../../utils/format.dart';

/// Mengubah nama field mentah (`nama_barang`, `harga_default`) menjadi label
/// Bahasa Indonesia yang ramah dibaca pengguna.
String humanizeAiDraftField(String field) {
  switch (field.trim().toLowerCase()) {
    case 'nama_barang':
    case 'namabarang':
      return 'Nama Barang';
    case 'harga_default':
    case 'hargadefault':
      return 'Harga Jual Default';
    case 'kode':
      return 'Kode Produk';
    case 'satuan':
      return 'Satuan';
    case 'nominal':
      return 'Nominal';
    case 'tanggal':
      return 'Tanggal';
    case 'jenis_transaksi_id':
    case 'jenistransaksiid':
      return 'Jenis Transaksi';
    case 'detail':
      return 'Keterangan';
    case 'jenis_kas':
    case 'jeniskas':
      return 'Metode / Kas';
    default:
      return field.replaceAll('_', ' ');
  }
}

enum AiDraftEditAction { applyOnly, applyAndConfirm, fallbackChat }

class AiDraftEditResult {
  const AiDraftEditResult({
    required this.action,
    this.updatedDraft,
  });

  final AiDraftEditAction action;
  final AiActionDraft? updatedDraft;
}

/// Popup modal tengah untuk melengkapi atau mengoreksi Draf Produk / Transaksi AI
/// secara langsung (selaras dengan Web `DraftEditModal`).
Future<AiDraftEditResult?> showAiDraftEditDialog(
  BuildContext context, {
  required AiActionDraft draft,
}) {
  return showDialog<AiDraftEditResult>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) => _AiDraftEditDialog(draft: draft),
  );
}

class _AiDraftEditDialog extends StatefulWidget {
  const _AiDraftEditDialog({required this.draft});

  final AiActionDraft draft;

  @override
  State<_AiDraftEditDialog> createState() => _AiDraftEditDialogState();
}

class _AiDraftEditDialogState extends State<_AiDraftEditDialog> {
  static const List<String> _satuanOptions = <String>[
    'pcs',
    'pack',
    'box',
    'porsi',
    'botol',
    'kg',
    'gram',
  ];

  static const List<String> _kasOptions = <String>[
    'TUNAI',
    'QRIS',
    'TRANSFER',
  ];

  late final bool _isProductDraft;

  // Product controllers
  late final TextEditingController _namaCtrl;
  late final TextEditingController _hargaCtrl;
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _varianCtrl;
  late final TextEditingController _deskripsiCtrl;
  late String _selectedSatuan;

  // Transaction controllers
  late final TextEditingController _tanggalCtrl;
  late final TextEditingController _nominalCtrl;
  late final TextEditingController _detailCtrl;
  late final TextEditingController _debitCtrl;
  late final TextEditingController _kreditCtrl;
  late String _selectedKas;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final AiActionDraft d = widget.draft;
    final Map<String, Object?> payload = d.payload;
    _isProductDraft = d.type.toUpperCase() == 'CREATE_PRODUCT' ||
        d.endpoint.trim() == '/api/v1/products';

    // Product init
    final String initNama = _readStr(payload, const <String>['nama_barang', 'namaBarang']);
    final int initHarga = _readInt(
      payload,
      const <String>['harga_default', 'hargaDefault'],
      fallback: d.totalAmount,
    );
    final String initKode = _readStr(payload, const <String>['kode', 'kode_produk']);
    final String initSatuan = _readStr(payload, const <String>['satuan']).toLowerCase();

    _namaCtrl = TextEditingController(text: initNama);
    _hargaCtrl = TextEditingController(
      text: initHarga > 0 ? RupiahInputFormatter.formatDigits(initHarga.toString()) : '',
    );
    _kodeCtrl = TextEditingController(
      text: initKode.isNotEmpty
          ? initKode
          : 'PRD${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    _selectedSatuan = _satuanOptions.contains(initSatuan) ? initSatuan : 'pcs';
    _varianCtrl = TextEditingController(text: _readStr(payload, const <String>['varian']));
    _deskripsiCtrl = TextEditingController(text: _readStr(payload, const <String>['deskripsi']));

    // Transaction init
    final String rawTanggal = _readStr(payload, const <String>['tanggal']);
    final DateTime now = DateTime.now();
    final String today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _tanggalCtrl = TextEditingController(
      text: rawTanggal.length >= 10 ? rawTanggal.substring(0, 10) : today,
    );
    final int initNominal = _readInt(
      payload,
      const <String>['nominal', 'total'],
      fallback: d.totalAmount,
    );
    _nominalCtrl = TextEditingController(
      text: initNominal > 0 ? RupiahInputFormatter.formatDigits(initNominal.toString()) : '',
    );
    _detailCtrl = TextEditingController(text: _readStr(payload, const <String>['detail']));
    _debitCtrl = TextEditingController(text: _readStr(payload, const <String>['debit']));
    _kreditCtrl = TextEditingController(text: _readStr(payload, const <String>['kredit']));
    final String rawKas =
        _readStr(payload, const <String>['jenisKas', 'jenis_kas']).toUpperCase();
    _selectedKas = _kasOptions.contains(rawKas) ? rawKas : 'TUNAI';
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _kodeCtrl.dispose();
    _varianCtrl.dispose();
    _deskripsiCtrl.dispose();
    _tanggalCtrl.dispose();
    _nominalCtrl.dispose();
    _detailCtrl.dispose();
    _debitCtrl.dispose();
    _kreditCtrl.dispose();
    super.dispose();
  }

  String _readStr(Map<String, Object?> map, List<String> keys) {
    for (final String k in keys) {
      final Object? v = map[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString().trim();
      }
    }
    return '';
  }

  int _readInt(Map<String, Object?> map, List<String> keys, {int fallback = 0}) {
    for (final String k in keys) {
      final Object? v = map[k];
      if (v is num && v > 0) return v.round();
      if (v is String) {
        final int parsed = RupiahInputFormatter.parseDigits(v);
        if (parsed > 0) return parsed;
      }
    }
    return fallback;
  }

  AiActionDraft? _buildUpdatedDraft() {
    setState(() => _errorMessage = null);
    final AiActionDraft d = widget.draft;

    if (_isProductDraft) {
      final String cleanNama = _namaCtrl.text.trim();
      final int parsedHarga = RupiahInputFormatter.parseDigits(_hargaCtrl.text);
      final String cleanKode = _kodeCtrl.text.trim().isEmpty
          ? 'PRD${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}'
          : _kodeCtrl.text.trim();
      final String cleanVarian = _varianCtrl.text.trim();
      final String cleanDeskripsi = _deskripsiCtrl.text.trim();

      if (cleanNama.isEmpty) {
        setState(() => _errorMessage = 'Nama barang wajib diisi.');
        return null;
      }
      if (parsedHarga <= 0) {
        setState(() => _errorMessage = 'Harga jual default wajib lebih dari Rp 0.');
        return null;
      }

      final List<AiDraftSummaryRow> rows = <AiDraftSummaryRow>[
        AiDraftSummaryRow(label: 'Nama Barang', value: cleanNama),
        AiDraftSummaryRow(label: 'Kode Produk', value: cleanKode),
        AiDraftSummaryRow(label: 'Harga Default', value: formatRupiah(parsedHarga)),
        AiDraftSummaryRow(label: 'Satuan', value: _selectedSatuan),
        if (cleanVarian.isNotEmpty)
          AiDraftSummaryRow(label: 'Varian', value: cleanVarian),
        if (cleanDeskripsi.isNotEmpty)
          AiDraftSummaryRow(label: 'Deskripsi', value: cleanDeskripsi),
      ];

      final Map<String, Object?> nextPayload = Map<String, Object?>.of(d.payload)
        ..['kode'] = cleanKode
        ..['nama_barang'] = cleanNama
        ..['namaBarang'] = cleanNama
        ..['harga_default'] = parsedHarga
        ..['hargaDefault'] = parsedHarga
        ..['satuan'] = _selectedSatuan
        ..['varian'] = cleanVarian.isEmpty ? null : cleanVarian
        ..['deskripsi'] = cleanDeskripsi.isEmpty ? null : cleanDeskripsi;

      return AiActionDraft(
        id: d.id,
        type: d.type,
        intent: d.intent,
        requiresConfirmation: d.requiresConfirmation,
        endpoint: d.endpoint,
        method: d.method,
        title: 'Draft Produk: $cleanNama',
        sheet: d.sheet,
        summaryRows: rows,
        total: formatRupiah(parsedHarga),
        totalAmount: parsedHarga,
        badge: d.badge,
        dateLabel: d.dateLabel,
        shiftLabel: d.shiftLabel,
        totalLabel: d.totalLabel,
        breakdownTitle: d.breakdownTitle,
        items: <AiDraftLineItem>[
          AiDraftLineItem(
            produkId: null,
            name: cleanNama,
            quantity: 1,
            unit: _selectedSatuan,
            unitPrice: parsedHarga,
            subtotal: parsedHarga,
            method: 'CASH',
          ),
        ],
        confirmLabel: d.confirmLabel,
        correctLabel: d.correctLabel,
        note: d.note,
        payload: nextPayload,
        isReadyToConfirm: true,
        missingFields: const <String>[],
      );
    }

    // Transaction / Order draft
    final String cleanTanggal = _tanggalCtrl.text.trim();
    final int parsedNominal = RupiahInputFormatter.parseDigits(_nominalCtrl.text);
    final String cleanDetail = _detailCtrl.text.trim();
    final String cleanDebit = _debitCtrl.text.trim();
    final String cleanKredit = _kreditCtrl.text.trim();

    if (cleanTanggal.isEmpty ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(cleanTanggal)) {
      setState(
        () => _errorMessage = 'Tanggal wajib diisi dengan format YYYY-MM-DD.',
      );
      return null;
    }
    if (parsedNominal <= 0) {
      setState(() => _errorMessage = 'Nominal transaksi wajib lebih dari Rp 0.');
      return null;
    }

    final Map<String, Object?> nextPayload = Map<String, Object?>.of(d.payload)
      ..['tanggal'] = cleanTanggal
      ..['nominal'] = parsedNominal
      ..['detail'] = cleanDetail.isEmpty ? d.title : cleanDetail
      ..['jenisKas'] = _selectedKas
      ..['jenis_kas'] = _selectedKas
      ..['debit'] = cleanDebit.isEmpty ? null : cleanDebit
      ..['kredit'] = cleanKredit.isEmpty ? null : cleanKredit
      ..['sumberInput'] = 'AI'
      ..['sumber_input'] = 'AI';

    final String namaTrx =
        _readStr(nextPayload, const <String>['nama_transaksi', 'namaTransaksi']);
    final List<AiDraftSummaryRow> rows = <AiDraftSummaryRow>[
      AiDraftSummaryRow(label: 'Tanggal', value: cleanTanggal),
      if (namaTrx.isNotEmpty)
        AiDraftSummaryRow(label: 'Jenis Transaksi', value: namaTrx),
      AiDraftSummaryRow(
        label: 'Keterangan',
        value: cleanDetail.isEmpty ? d.title : cleanDetail,
      ),
      AiDraftSummaryRow(label: 'Metode / Kas', value: _selectedKas),
      if (cleanDebit.isNotEmpty)
        AiDraftSummaryRow(label: 'Debit', value: cleanDebit),
      if (cleanKredit.isNotEmpty)
        AiDraftSummaryRow(label: 'Kredit', value: cleanKredit),
    ];

    final bool hasJenisId =
        nextPayload['jenis_transaksi_id'] != null ||
        nextPayload['jenisTransaksiId'] != null;

    return AiActionDraft(
      id: d.id,
      type: d.type,
      intent: d.intent,
      requiresConfirmation: d.requiresConfirmation,
      endpoint: d.endpoint,
      method: d.method,
      title: d.title,
      sheet: d.sheet,
      summaryRows: rows,
      total: formatRupiah(parsedNominal),
      totalAmount: parsedNominal,
      badge: d.badge,
      dateLabel: cleanTanggal,
      shiftLabel: d.shiftLabel,
      totalLabel: d.totalLabel,
      breakdownTitle: d.breakdownTitle,
      items: const <AiDraftLineItem>[],
      confirmLabel: d.confirmLabel,
      correctLabel: d.correctLabel,
      note: d.note,
      payload: nextPayload,
      isReadyToConfirm: hasJenisId,
      missingFields: hasJenisId
          ? const <String>[]
          : const <String>['jenis_transaksi_id'],
    );
  }

  InputDecoration _dec(String hint, {String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        fontFamily: AppTypography.family,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: SojuColors.brandNavy,
      ),
      filled: true,
      fillColor: SojuColors.chatSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SojuColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SojuColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SojuColors.primary, width: 1.5),
      ),
    );
  }

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: SojuColors.ink,
          ),
          children: required
              ? const <InlineSpan>[
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: SojuColors.expense),
                  ),
                ]
              : const <InlineSpan>[],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<String> missingHuman =
        widget.draft.missingFields.map(humanizeAiDraftField).toList();

    return Dialog(
      key: const Key('ai_draft_edit_dialog'),
      backgroundColor: SojuColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: SojuColors.infoSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.edit_note_rounded,
                      color: SojuColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _isProductDraft
                              ? 'Lengkapi Draf Produk'
                              : 'Lengkapi Draf Transaksi',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SojuColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Isi langsung di sini tanpa perlu mengetik ulang di chat.',
                          style: TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12,
                            color: SojuColors.analyticsMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: SojuColors.analyticsLabel),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SojuColors.hairline),

            // Form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (missingHuman.isNotEmpty) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: SojuColors.demoSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: SojuColors.demoBorder),
                        ),
                        child: Text(
                          'Belum terisi dari chat: ${missingHuman.join(', ')}',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SojuColors.demoInk,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_isProductDraft) ...<Widget>[
                      _label('Nama Barang', required: true),
                      TextField(
                        controller: _namaCtrl,
                        decoration: _dec('Contoh: Dimsum Ayam Original 10 pcs'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Harga Jual Default', required: true),
                                TextField(
                                  controller: _hargaCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: const <TextInputFormatter>[
                                    RupiahInputFormatter(),
                                  ],
                                  decoration: _dec('25.000', prefixText: 'Rp '),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Satuan'),
                                DropdownButtonFormField<String>(
                                  value: _selectedSatuan,
                                  decoration: _dec('pcs'),
                                  items: _satuanOptions
                                      .map(
                                        (String s) => DropdownMenuItem<String>(
                                          value: s,
                                          child: Text(s),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (String? val) {
                                    if (val != null) {
                                      setState(() => _selectedSatuan = val);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Kode Produk'),
                                TextField(
                                  controller: _kodeCtrl,
                                  decoration: _dec('PRD766660'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Varian (opsional)'),
                                TextField(
                                  controller: _varianCtrl,
                                  decoration: _dec('Original, Pedas'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _label('Deskripsi (opsional)'),
                      TextField(
                        controller: _deskripsiCtrl,
                        maxLines: 3,
                        decoration: _dec('Keterangan singkat produk...'),
                      ),
                    ] else ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Tanggal', required: true),
                                TextField(
                                  controller: _tanggalCtrl,
                                  decoration: _dec('YYYY-MM-DD'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Nominal', required: true),
                                TextField(
                                  controller: _nominalCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: const <TextInputFormatter>[
                                    RupiahInputFormatter(),
                                  ],
                                  decoration: _dec('150.000', prefixText: 'Rp '),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _label('Keterangan'),
                      TextField(
                        controller: _detailCtrl,
                        decoration: _dec('Contoh: Penjualan dimsum 5 pack'),
                      ),
                      const SizedBox(height: 12),
                      _label('Metode / Kas'),
                      DropdownButtonFormField<String>(
                        value: _selectedKas,
                        decoration: _dec('TUNAI'),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: 'TUNAI',
                            child: Text('Tunai (Kas)'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'QRIS',
                            child: Text('QRIS / Midtrans'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'TRANSFER',
                            child: Text('Transfer Bank'),
                          ),
                        ],
                        onChanged: (String? val) {
                          if (val != null) {
                            setState(() => _selectedKas = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Debit (opsional)'),
                                TextField(
                                  controller: _debitCtrl,
                                  decoration: _dec('Kas Tunai'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _label('Kredit (opsional)'),
                                TextField(
                                  controller: _kreditCtrl,
                                  decoration: _dec('Pendapatan'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_errorMessage != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: SojuColors.expenseSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SojuColors.notificationUrgentInk,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const Divider(height: 1, color: SojuColors.hairline),

            // Footer actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            final AiActionDraft? updated = _buildUpdatedDraft();
                            if (updated == null) return;
                            Navigator.of(context).pop(
                              AiDraftEditResult(
                                action: AiDraftEditAction.applyOnly,
                                updatedDraft: updated,
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SojuColors.ink,
                            side: const BorderSide(color: SojuColors.hairline),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'Terapkan',
                            style: TextStyle(
                              fontFamily: AppTypography.family,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () {
                            final AiActionDraft? updated = _buildUpdatedDraft();
                            if (updated == null) return;
                            Navigator.of(context).pop(
                              AiDraftEditResult(
                                action: AiDraftEditAction.applyAndConfirm,
                                updatedDraft: updated,
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: SojuColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: Text(
                            _isProductDraft
                                ? 'Simpan Produk'
                                : 'Simpan Transaksi',
                            style: const TextStyle(
                              fontFamily: AppTypography.family,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(
                        const AiDraftEditResult(
                          action: AiDraftEditAction.fallbackChat,
                        ),
                      ),
                      child: const Text(
                        'Koreksi lewat chat saja',
                        style: TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SojuColors.analyticsMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
