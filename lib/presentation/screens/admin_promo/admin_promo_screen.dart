// lib/presentation/screens/admin_promo/admin_promo_screen.dart
//
// Layar Pusat Promo & Voucher Admin (`/admin/promos`, khusus SUPER_ADMIN untuk edit).

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/datasources/remote/admin_promo_remote_datasource.dart';
import '../../utils/format.dart';
import '../../widgets/feedback/page_error_card.dart';

class AdminPromoScreen extends StatefulWidget {
  const AdminPromoScreen({
    super.key = const Key('admin_promo_screen'),
    this.dataSourceFactory,
    this.onBack,
    this.isSuperAdmin = true,
  });

  final AdminPromoRemoteDataSource Function()? dataSourceFactory;
  final VoidCallback? onBack;
  final bool isSuperAdmin;

  @override
  State<AdminPromoScreen> createState() => _AdminPromoScreenState();
}

class _AdminPromoScreenState extends State<AdminPromoScreen> {
  late final AdminPromoRemoteDataSource _ds;
  int _tabIndex = 0; // 0: Diskon Produk, 1: Flash Sale, 2: Voucher Toko
  bool _loading = true;
  String? _error;
  List<AdminPromoRule> _rules = const <AdminPromoRule>[];
  List<AdminVoucherItem> _vouchers = const <AdminVoucherItem>[];
  List<AdminPromoProductOption> _products = const <AdminPromoProductOption>[];

  @override
  void initState() {
    super.initState();
    _ds = (widget.dataSourceFactory ?? DataProviders.createAdminPromoDataSource)();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final Future<AdminPromoBundle> bundleFuture = _ds.fetchAll();
      final Future<List<AdminPromoProductOption>> productsFuture =
          _ds.fetchActiveProducts();
      final AdminPromoBundle bundle = await bundleFuture;
      final List<AdminPromoProductOption> products = await productsFuture;
      if (!mounted) return;
      setState(() {
        _rules = bundle.rules;
        _vouchers = bundle.vouchers;
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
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

  Future<void> _openCreateRuleSheet({required String defaultTipe}) async {
    final TextEditingController namaCtrl = TextEditingController();
    final TextEditingController nilaiCtrl = TextEditingController();
    final TextEditingController minQtyCtrl = TextEditingController(text: '1');
    final TextEditingController daysCtrl = TextEditingController(text: '14');
    String tipe = defaultTipe;
    String tipePotongan = 'PERSEN';
    int? selectedProdukId;
    bool bolehDigabung = false;
    bool saving = false;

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
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      defaultTipe == 'FLASH_SALE'
                          ? 'Buat Flash Sale Baru'
                          : 'Buat Diskon Produk',
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('promo_rule_name_input'),
                      controller: namaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Promo',
                        hintText: 'Contoh: Diskon Akhir Pekan 15%',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: tipe,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Promo',
                        border: OutlineInputBorder(),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                          value: 'PROMO_PUBLIK',
                          child: Text('Diskon Produk'),
                        ),
                        DropdownMenuItem(
                          value: 'FLASH_SALE',
                          child: Text('Flash Sale'),
                        ),
                        DropdownMenuItem(
                          value: 'GROSIR',
                          child: Text('Harga Grosir'),
                        ),
                      ],
                      onChanged: (String? v) {
                        if (v != null) setSheetState(() => tipe = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: tipePotongan,
                            decoration: const InputDecoration(
                              labelText: 'Bentuk Potongan',
                              border: OutlineInputBorder(),
                            ),
                            items: const <DropdownMenuItem<String>>[
                              DropdownMenuItem(
                                value: 'PERSEN',
                                child: Text('Persen (%)'),
                              ),
                              DropdownMenuItem(
                                value: 'NOMINAL',
                                child: Text('Rupiah (Rp)'),
                              ),
                            ],
                            onChanged: (String? v) {
                              if (v != null) {
                                setSheetState(() => tipePotongan = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            key: const Key('promo_rule_value_input'),
                            controller: nilaiCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: tipePotongan == 'PERSEN'
                                  ? 'Nilai (%)'
                                  : 'Potongan (Rp)',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: minQtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Minimal Qty',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: daysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Durasi (Hari)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: const Key('promo_rule_product_dropdown'),
                      value: selectedProdukId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Target Menu',
                        border: OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<int?>>[
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Menu SOJU'),
                        ),
                        ..._products.map(
                          (AdminPromoProductOption p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(
                              '${p.namaBarang} (${formatRupiah(p.hargaDefault)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (int? v) {
                        setSheetState(() => selectedProdukId = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: SojuColors.primary,
                      title: const Text(
                        'Boleh digabung promo/voucher lain',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      value: bolehDigabung,
                      onChanged: (bool val) =>
                          setSheetState(() => bolehDigabung = val),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('promo_rule_save_btn'),
                      onPressed: saving
                          ? null
                          : () async {
                              final String nama = namaCtrl.text.trim();
                              final double? nilai =
                                  double.tryParse(nilaiCtrl.text.trim());
                              if (nama.isEmpty || nilai == null || nilai <= 0) {
                                _showSnack(
                                  'Isi nama promo dan nilai potongan yang valid.',
                                  isError: true,
                                );
                                return;
                              }
                              setSheetState(() => saving = true);
                              try {
                                await _ds.saveRule(
                                  nama: nama,
                                  tipe: tipe,
                                  tipePotongan: tipePotongan,
                                  nilai: nilai,
                                  minQty: int.tryParse(minQtyCtrl.text.trim()) ?? 1,
                                  produkId: selectedProdukId,
                                  bolehDigabung: bolehDigabung,
                                  durationDays:
                                      int.tryParse(daysCtrl.text.trim()) ?? 14,
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                                await _load();
                                _showSnack('Promo berhasil disimpan.');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack(
                                  e.toString().replaceFirst('Exception: ', ''),
                                  isError: true,
                                );
                              }
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(saving ? 'Menyimpan…' : 'Simpan Promo'),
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

  Future<void> _openCreateVoucherSheet() async {
    final TextEditingController kodeCtrl = TextEditingController();
    final TextEditingController namaCtrl = TextEditingController();
    final TextEditingController nilaiCtrl = TextEditingController();
    final TextEditingController minBelanjaCtrl = TextEditingController(text: '50000');
    final TextEditingController maksPotonganCtrl = TextEditingController();
    final TextEditingController kuotaCtrl = TextEditingController(text: '50');
    String tipePotongan = 'NOMINAL';
    bool bolehDigabung = true;
    bool saving = false;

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
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'Buat Voucher Toko Baru',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('promo_voucher_code_input'),
                      controller: kodeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode Voucher',
                        hintText: 'Contoh: SOJUHEMAT10',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('promo_voucher_name_input'),
                      controller: namaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Voucher',
                        hintText: 'Contoh: Potongan Ongkir / Belanja Hemat',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: tipePotongan,
                            decoration: const InputDecoration(
                              labelText: 'Tipe',
                              border: OutlineInputBorder(),
                            ),
                            items: const <DropdownMenuItem<String>>[
                              DropdownMenuItem(
                                value: 'NOMINAL',
                                child: Text('Rupiah (Rp)'),
                              ),
                              DropdownMenuItem(
                                value: 'PERSEN',
                                child: Text('Persen (%)'),
                              ),
                            ],
                            onChanged: (String? v) {
                              if (v != null) {
                                setSheetState(() => tipePotongan = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            key: const Key('promo_voucher_value_input'),
                            controller: nilaiCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Nilai Potongan',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (tipePotongan == 'PERSEN') ...<Widget>[
                      TextField(
                        controller: maksPotonganCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Maks. Potongan Rp (Opsional)',
                          hintText: 'Kosongkan agar persen berlaku penuh (1–100%)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: minBelanjaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Min. Belanja (Rp)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: kuotaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Kuota Pakai',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: SojuColors.primary,
                      title: const Text(
                        'Boleh digabung dengan promo menu',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      value: bolehDigabung,
                      onChanged: (bool val) =>
                          setSheetState(() => bolehDigabung = val),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('promo_voucher_save_btn'),
                      onPressed: saving
                          ? null
                          : () async {
                              final String kode = kodeCtrl.text.trim();
                              final String nama = namaCtrl.text.trim();
                              final double? nilai =
                                  double.tryParse(nilaiCtrl.text.trim());
                              if (kode.length < 3 ||
                                  nama.isEmpty ||
                                  nilai == null ||
                                  nilai <= 0) {
                                _showSnack(
                                  'Kode minimal 3 karakter, nama, dan nilai wajib diisi.',
                                  isError: true,
                                );
                                return;
                              }
                              setSheetState(() => saving = true);
                              try {
                                await _ds.saveVoucher(
                                  kode: kode,
                                  nama: nama,
                                  tipePotongan: tipePotongan,
                                  nilai: nilai,
                                  minBelanja: double.tryParse(
                                        minBelanjaCtrl.text.trim(),
                                      ) ??
                                      0,
                                  maksPotongan: tipePotongan == 'PERSEN'
                                      ? double.tryParse(
                                          maksPotonganCtrl.text.trim(),
                                        )
                                      : null,
                                  kuotaTotal: int.tryParse(kuotaCtrl.text.trim()),
                                  bolehDigabung: bolehDigabung,
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                                await _load();
                                _showSnack('Voucher $kode berhasil dibuat.');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack(
                                  e.toString().replaceFirst('Exception: ', ''),
                                  isError: true,
                                );
                              }
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(saving ? 'Menyimpan…' : 'Simpan Voucher'),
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

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;
    final List<AdminPromoRule> diskonRules = _rules
        .where((AdminPromoRule r) => r.tipe != 'FLASH_SALE')
        .toList(growable: false);
    final List<AdminPromoRule> flashRules = _rules
        .where((AdminPromoRule r) => r.tipe == 'FLASH_SALE')
        .toList(growable: false);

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTopBar(scale, topInset),
                    _buildTabs(
                      scale,
                      diskonCount: diskonRules.length,
                      flashCount: flashRules.length,
                      voucherCount: _vouchers.length,
                    ),
                    Expanded(
                      child: _loading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: SojuColors.primary,
                              ),
                            )
                          : _error != null
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        PageErrorCard(
                                          title: 'Promo gagal dimuat',
                                          message: _error!,
                                        ),
                                        const SizedBox(height: 12),
                                        FilledButton(
                                          onPressed: _load,
                                          child: const Text('Coba Lagi'),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : RefreshIndicator(
                                  color: SojuColors.primary,
                                  onRefresh: _load,
                                  child: switch (_tabIndex) {
                                    0 => _buildRuleList(
                                        diskonRules,
                                        scale,
                                        emptyText: 'Belum ada diskon produk aktif.',
                                      ),
                                    1 => _buildRuleList(
                                        flashRules,
                                        scale,
                                        emptyText: 'Belum ada jadwal Flash Sale.',
                                      ),
                                    _ => _buildVoucherList(scale),
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(double scale, double topInset) {
    return Container(
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26 * scale)),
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
              key: const Key('admin_promo_back'),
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
                  'Pusat Promo & Voucher',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 18.5 * scale,
                    fontWeight: FontWeight.w700,
                    color: SojuColors.ink,
                  ),
                ),
                Text(
                  'Kelola diskon produk, flash sale & kode voucher',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 12 * scale,
                    color: SojuColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (widget.isSuperAdmin)
            FilledButton.icon(
              key: const Key('admin_promo_add_btn'),
              onPressed: () {
                if (_tabIndex == 2) {
                  _openCreateVoucherSheet();
                } else {
                  _openCreateRuleSheet(
                    defaultTipe: _tabIndex == 1 ? 'FLASH_SALE' : 'PROMO_PUBLIK',
                  );
                }
              },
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
              icon: const Icon(CupertinoIcons.add, size: 15),
              label: Text(_tabIndex == 2 ? 'Voucher' : 'Promo'),
            ),
        ],
      ),
    );
  }

  Widget _buildTabs(
    double scale, {
    required int diskonCount,
    required int flashCount,
    required int voucherCount,
  }) {
    final List<String> labels = <String>[
      'Diskon ($diskonCount)',
      'Flash Sale ($flashCount)',
      'Voucher ($voucherCount)',
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(16 * scale, 12 * scale, 16 * scale, 8 * scale),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: SojuColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SojuColors.hairline),
        ),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tabIndex = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _tabIndex == i
                          ? SojuColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            _tabIndex == i ? Colors.white : SojuColors.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRuleList(
    List<AdminPromoRule> items,
    double scale, {
    required String emptyText,
  }) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
            child: Column(
              children: <Widget>[
                const Icon(
                  CupertinoIcons.tag,
                  size: 46,
                  color: SojuColors.inkMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  emptyText,
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SojuColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16 * scale, 6, 16 * scale, 32),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) {
        final AdminPromoRule r = items[i];
        final String discountText = r.tipePotongan == 'PERSEN'
            ? 'Diskon ${r.nilai.toStringAsFixed(0)}%'
            : 'Potongan ${formatRupiah(r.nilai.round())}';
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SojuColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SojuColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      r.nama,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SojuColors.ink,
                      ),
                    ),
                  ),
                  if (widget.isSuperAdmin)
                    CupertinoSwitch(
                      value: r.aktif,
                      activeColor: SojuColors.primary,
                      onChanged: (bool val) async {
                        try {
                          await _ds.toggleRule(r, val);
                          await _load();
                        } catch (e) {
                          _showSnack(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$discountText • Min. ${r.minQty} item${r.produkNama != null ? ' • ${r.produkNama}' : ' • Semua Menu'}',
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 12.5,
                  color: SojuColors.inkMuted,
                ),
              ),
              if (widget.isSuperAdmin) ...<Widget>[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      try {
                        await _ds.deleteRule(r.id);
                        await _load();
                        _showSnack('Promo dihapus.');
                      } catch (e) {
                        _showSnack(
                          e.toString().replaceFirst('Exception: ', ''),
                          isError: true,
                        );
                      }
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: SojuColors.expense,
                    ),
                    icon: const Icon(CupertinoIcons.trash, size: 14),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildVoucherList(double scale) {
    if (_vouchers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(vertical: 64, horizontal: 24),
            child: Column(
              children: <Widget>[
                Icon(
                  CupertinoIcons.ticket,
                  size: 46,
                  color: SojuColors.inkMuted,
                ),
                SizedBox(height: 10),
                Text(
                  'Belum ada kode voucher toko.',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SojuColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16 * scale, 6, 16 * scale, 32),
      itemCount: _vouchers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) {
        final AdminVoucherItem v = _vouchers[i];
        final String discountText = v.tipePotongan == 'PERSEN'
            ? 'Diskon ${v.nilai.toStringAsFixed(0)}%'
            : 'Potongan ${formatRupiah(v.nilai.round())}';
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SojuColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SojuColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: SojuColors.blueSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      v.kode,
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.brandNavy,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (widget.isSuperAdmin)
                    CupertinoSwitch(
                      value: v.aktif,
                      activeColor: SojuColors.primary,
                      onChanged: (bool val) async {
                        try {
                          await _ds.toggleVoucher(v, val);
                          await _load();
                        } catch (e) {
                          _showSnack(
                            e.toString().replaceFirst('Exception: ', ''),
                            isError: true,
                          );
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                v.nama,
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: SojuColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$discountText • Min. belanja ${formatRupiah(v.minBelanja.round())}${v.kuotaTotal != null ? ' • Terpakai ${v.kuotaTerpakai}/${v.kuotaTotal}' : ''}',
                style: const TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 12.5,
                  color: SojuColors.inkMuted,
                ),
              ),
              if (widget.isSuperAdmin) ...<Widget>[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      try {
                        await _ds.deleteVoucher(v.id);
                        await _load();
                        _showSnack('Voucher ${v.kode} dihapus.');
                      } catch (e) {
                        _showSnack(
                          e.toString().replaceFirst('Exception: ', ''),
                          isError: true,
                        );
                      }
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: SojuColors.expense,
                    ),
                    icon: const Icon(CupertinoIcons.trash, size: 14),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
