import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';

/// Item katalog ringkas untuk layar Kasir & Tahan Pesanan Mobile.
class PosMenuOption {
  const PosMenuOption({
    required this.produkId,
    required this.nama,
    required this.harga,
    this.produkVarianId,
    this.stok,
  });

  final int produkId;
  final int? produkVarianId;
  final String nama;
  final int harga;
  final int? stok;

  String get key => '$produkId:${produkVarianId ?? "base"}';
}

class _PosBillDraft {
  _PosBillDraft({required this.id, required this.label});

  final String id;
  final String label;
  final TextEditingController customerName = TextEditingController();
  final TextEditingController voucherCode = TextEditingController();
  String kanal = 'Order WA';
  String metodeBayar = 'Tunai';
  bool isMember = false;
  final Map<String, int> quantities = <String, int>{};

  void dispose() {
    customerName.dispose();
    voucherCode.dispose();
  }
}

/// Layar Kasir & Tahan Pesanan Mobile (Hold Bill MDI Quick-Switch Pill Bar + IndexedStack).
class AdminPosMdiScreen extends StatefulWidget {
  const AdminPosMdiScreen({
    super.key,
    this.onBack,
    this.loadMenu,
    this.onSubmitOrder,
    this.initialMenu,
  });

  final VoidCallback? onBack;
  final Future<List<PosMenuOption>> Function()? loadMenu;
  final Future<String> Function({
    required String namaPelanggan,
    required String kanal,
    required String metodeBayar,
    required String voucherKode,
    required bool isMember,
    required List<Map<String, Object?>> items,
  })? onSubmitOrder;
  final List<PosMenuOption>? initialMenu;

  @override
  State<AdminPosMdiScreen> createState() => _AdminPosMdiScreenState();
}

class _AdminPosMdiScreenState extends State<AdminPosMdiScreen> {
  static const Color _primaryBlue = Color(0xFF1565F5);
  static const Color _navy = Color(0xFF1E3A8A);

  final List<_PosBillDraft> _tabs = <_PosBillDraft>[
    _PosBillDraft(id: 'bill-1', label: 'Pesanan #1'),
  ];
  int _activeIndex = 0;
  int _counter = 1;
  bool _loading = false;
  bool _submitting = false;
  String? _statusMessage;
  bool _statusIsError = false;
  late List<PosMenuOption> _menu = widget.initialMenu ??
      const <PosMenuOption>[
        PosMenuOption(produkId: 1, nama: 'Dimsum Ayam 500gr', harga: 30000, stok: 20),
        PosMenuOption(produkId: 2, nama: 'Nugget Homemade 500gr', harga: 35000, stok: 15),
        PosMenuOption(produkId: 3, nama: 'Gyoza Ayam Frozen', harga: 28000, stok: 18),
      ];

  @override
  void initState() {
    super.initState();
    if (widget.loadMenu != null) {
      _fetchMenu();
    }
  }

  @override
  void dispose() {
    for (final _PosBillDraft tab in _tabs) {
      tab.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchMenu() async {
    setState(() => _loading = true);
    try {
      final List<PosMenuOption> loaded = await widget.loadMenu!();
      if (mounted && loaded.isNotEmpty) {
        setState(() => _menu = loaded);
      }
    } catch (_) {
      // Tetap gunakan fallback list bila offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addHoldBillTab() {
    _counter += 1;
    setState(() {
      _tabs.add(_PosBillDraft(id: 'bill-$_counter', label: 'Pesanan #$_counter'));
      _activeIndex = _tabs.length - 1;
    });
  }

  void _closeTab(int index) {
    if (_tabs.length <= 1) return;
    final _PosBillDraft removed = _tabs.removeAt(index);
    removed.dispose();
    setState(() {
      if (_activeIndex >= _tabs.length) {
        _activeIndex = _tabs.length - 1;
      }
    });
  }

  String _formatRp(int amount) {
    final String raw = amount.toString();
    final StringBuffer buf = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final int rev = raw.length - i;
      buf.write(raw[i]);
      if (rev > 1 && rev % 3 == 1) {
        buf.write('.');
      }
    }
    return 'Rp $buf';
  }

  int _subtotalFor(_PosBillDraft tab) {
    int total = 0;
    for (final PosMenuOption item in _menu) {
      final int qty = tab.quantities[item.key] ?? 0;
      total += item.harga * qty;
    }
    return total;
  }

  Future<void> _submitActiveTab() async {
    final _PosBillDraft tab = _tabs[_activeIndex];
    final List<Map<String, Object?>> payloadItems = <Map<String, Object?>>[];
    for (final PosMenuOption item in _menu) {
      final int qty = tab.quantities[item.key] ?? 0;
      if (qty > 0) {
        payloadItems.add(<String, Object?>{
          'produkId': item.produkId,
          'produkVarianId': item.produkVarianId,
          'qty': qty,
        });
      }
    }
    if (payloadItems.isEmpty) return;

    setState(() {
      _submitting = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    try {
      String message = 'Transaksi ${tab.label} berhasil dicatat.';
      if (widget.onSubmitOrder != null) {
        message = await widget.onSubmitOrder!(
          namaPelanggan: tab.customerName.text.trim().isEmpty
              ? 'Pelanggan Kasir'
              : tab.customerName.text.trim(),
          kanal: tab.kanal,
          metodeBayar: tab.metodeBayar,
          voucherKode: tab.voucherCode.text.trim().toUpperCase(),
          isMember: tab.isMember,
          items: payloadItems,
        );
      }
      if (!mounted) return;
      setState(() {
        tab.quantities.clear();
        tab.customerName.clear();
        tab.voucherCode.clear();
        _statusMessage = message;
        _statusIsError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: Color(0xFF111827)),
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Kasir & Tahan Pesanan',
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
      ),
      body: Column(
        children: <Widget>[
          // Horizontal Quick-Switch Pill Bar (MDI Mobile)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < _tabs.length; i++) ...<Widget>[
                    _buildTabPill(i),
                    const SizedBox(width: 8),
                  ],
                  OutlinedButton.icon(
                    key: const Key('pos_mdi_add_tab'),
                    onPressed: _addHoldBillTab,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryBlue,
                      side: const BorderSide(color: _primaryBlue),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.plus, size: 16),
                    label: const Text(
                      'Tab Baru',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_statusMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusIsError
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _statusIsError
                      ? const Color(0xFFFECACA)
                      : const Color(0xFF86EFAC),
                ),
              ),
              child: Text(
                _statusMessage!,
                style: TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _statusIsError
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF166534),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _activeIndex,
              children: <Widget>[
                for (int i = 0; i < _tabs.length; i++) _buildTabBody(_tabs[i]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabPill(int index) {
    final _PosBillDraft tab = _tabs[index];
    final bool selected = index == _activeIndex;
    final int itemCount =
        tab.quantities.values.fold<int>(0, (int a, int b) => a + b);

    return GestureDetector(
      key: Key('pos_mdi_tab_$index'),
      onTap: () => setState(() => _activeIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEF4FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _primaryBlue : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (itemCount > 0) ...<Widget>[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              tab.label,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? _navy : const Color(0xFF334155),
              ),
            ),
            if (itemCount > 0) ...<Widget>[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$itemCount',
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
            if (_tabs.length > 1) ...<Widget>[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _closeTab(index),
                child: const Icon(
                  CupertinoIcons.xmark,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabBody(_PosBillDraft tab) {
    final int subtotal = _subtotalFor(tab);

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: <Widget>[
        // Info Pelanggan & Kanal
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                key: Key('pos_customer_${tab.id}'),
                controller: tab.customerName,
                decoration: InputDecoration(
                  labelText: 'Nama Pelanggan (${tab.label})',
                  hintText: 'Mis. Kak Rani',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: tab.kanal,
                      decoration: InputDecoration(
                        labelText: 'Kanal',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'Order WA', child: Text('Order WA')),
                        DropdownMenuItem(
                          value: 'Ambil di Toko',
                          child: Text('Ambil di Toko'),
                        ),
                        DropdownMenuItem(
                          value: 'Kurir Instant',
                          child: Text('Kurir Instant'),
                        ),
                      ],
                      onChanged: (String? v) {
                        if (v != null) setState(() => tab.kanal = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: tab.metodeBayar,
                      decoration: InputDecoration(
                        labelText: 'Bayar',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                        DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                        DropdownMenuItem(
                          value: 'Transfer Bank',
                          child: Text('Transfer'),
                        ),
                      ],
                      onChanged: (String? v) {
                        if (v != null) setState(() => tab.metodeBayar = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Diskon Member',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  CupertinoSwitch(
                    value: tab.isMember,
                    onChanged: (bool v) => setState(() => tab.isMember = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CupertinoActivityIndicator(),
            ),
          )
        else
          for (final PosMenuOption item in _menu)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.nama,
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatRp(item.harga)}${item.stok != null ? ' · Stok ${item.stok}' : ''}',
                          style: const TextStyle(
                            fontFamily: AppTypography.family,
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        key: Key('pos_minus_${tab.id}_${item.key}'),
                        icon: const Icon(
                          CupertinoIcons.minus_circle,
                          color: Color(0xFF475569),
                        ),
                        onPressed: (tab.quantities[item.key] ?? 0) > 0
                            ? () {
                                setState(() {
                                  final int next =
                                      (tab.quantities[item.key] ?? 0) - 1;
                                  if (next <= 0) {
                                    tab.quantities.remove(item.key);
                                  } else {
                                    tab.quantities[item.key] = next;
                                  }
                                });
                              }
                            : null,
                      ),
                      Text(
                        '${tab.quantities[item.key] ?? 0}',
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        key: Key('pos_plus_${tab.id}_${item.key}'),
                        icon: const Icon(
                          CupertinoIcons.plus_circle_fill,
                          color: _primaryBlue,
                        ),
                        onPressed: () {
                          setState(() {
                            tab.quantities[item.key] =
                                (tab.quantities[item.key] ?? 0) + 1;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                key: Key('pos_submit_${tab.id}'),
                onPressed: (_submitting || subtotal == 0) ? null : _submitActiveTab,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(CupertinoIcons.checkmark_alt_circle_fill, size: 19),
                label: Text(
                  _submitting
                      ? 'Menyimpan Transaksi…'
                      : 'Simpan Transaksi (${_formatRp(subtotal)})',
                  style: const TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
