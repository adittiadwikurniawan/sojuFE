// lib/presentation/screens/customer/customer_orders_screen.dart
//
// Layar riwayat pesanan pelanggan SOJU (TASK-025) dengan status badges & breakdown.

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../data/data_providers.dart';
import '../../../../domain/entities/customer_order_entity.dart';
import '../../providers/customer/customer_orders_controller.dart';
import '../../widgets/bottom_glass_overlay.dart';
import '../../widgets/role_badge_pill.dart';
import 'customer_payment_verification_screen.dart';
import 'widgets/order_item_card.dart';

class CustomerOrdersScreen extends StatefulWidget {
  const CustomerOrdersScreen({
    super.key,
    this.controller,
    this.controllerFactory,
    this.onBrowseMenu,
    this.onOpenNotifications,
  });

  final CustomerOrdersController? controller;
  final CustomerOrdersController Function()? controllerFactory;
  final VoidCallback? onBrowseMenu;
  final VoidCallback? onOpenNotifications;

  @override
  State<CustomerOrdersScreen> createState() => _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends State<CustomerOrdersScreen>
    with WidgetsBindingObserver {
  CustomerOrdersController? _internalController;
  int? _pendingPaymentOrderId;
  Timer? _autoPollTimer;
  bool _pollInFlight = false;

  CustomerOrdersController get _controller =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.controller == null) {
      _internalController = widget.controllerFactory?.call();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.orders.isEmpty && !_controller.isLoading) {
        _controller.loadOrders().then((_) => _startAutoPollingIfNeeded());
      } else {
        _startAutoPollingIfNeeded();
      }
    });
  }

  @override
  void dispose() {
    _autoPollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _internalController?.dispose();
    super.dispose();
  }

  int? _findActivePendingOrderId() {
    if (_pendingPaymentOrderId != null) {
      final bool stillPending = _controller.orders.any(
        (CustomerOrder o) =>
            o.id == _pendingPaymentOrderId &&
            !o.isPaid &&
            o.hasSnapUrl &&
            o.status != CustomerOrderStatus.dibatalkan,
      );
      if (stillPending) return _pendingPaymentOrderId;
    }
    return _controller.orders
        .cast<CustomerOrder?>()
        .firstWhere(
          (CustomerOrder? o) =>
              o != null &&
              !o.isPaid &&
              o.hasSnapUrl &&
              o.status != CustomerOrderStatus.dibatalkan,
          orElse: () => null,
        )
        ?.id;
  }

  void _startAutoPollingIfNeeded() {
    if (!mounted || !DataProviders.hasApiClient || !_controller.canSyncPayment) {
      return;
    }
    if (_findActivePendingOrderId() == null) {
      _autoPollTimer?.cancel();
      _autoPollTimer = null;
      return;
    }
    if (_autoPollTimer != null) return;
    _autoPollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || _pollInFlight) return;
      final int? targetId = _findActivePendingOrderId();
      if (targetId == null) {
        _autoPollTimer?.cancel();
        _autoPollTimer = null;
        return;
      }
      _pollInFlight = true;
      try {
        await _handleSyncPayment(
          targetId,
          autoOpenReceipt: true,
          silent: true,
        );
      } finally {
        _pollInFlight = false;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final int? targetId = _findActivePendingOrderId();
    _pendingPaymentOrderId = null;
    if (targetId != null) {
      _handleSyncPayment(targetId, autoOpenReceipt: true, silent: true);
    }
  }

  Future<void> _handlePayMidtrans(CustomerOrder order) async {
    _pendingPaymentOrderId = order.id;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerPaymentVerificationScreen(
          initialOrder: order,
          syncPayment: (int orderId, {bool silent = false}) =>
              _controller.syncOrderPayment(orderId, silent: silent),
          onViewOrders: () {
            Navigator.of(context).pop();
            _controller.refresh();
          },
          onBrowseMenu: widget.onBrowseMenu == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  widget.onBrowseMenu!.call();
                },
        ),
      ),
    );
    if (mounted) {
      _controller.refresh();
    }
  }

  Future<void> _handleSyncPayment(
    int orderId, {
    bool autoOpenReceipt = false,
    bool silent = false,
  }) async {
    final CustomerOrder? updated = await _controller.syncOrderPayment(
      orderId,
      silent: silent,
    );
    if (!mounted) return;
    if (updated != null && updated.isPaid) {
      _autoPollTimer?.cancel();
      _autoPollTimer = null;
      _pendingPaymentOrderId = null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF047857),
            content: Text(
              'Pembayaran Berhasil! Pesanan menunggu konfirmasi dapur SOJU.',
            ),
          ),
        );
      if (autoOpenReceipt) {
        showDigitalReceiptSheet(context, updated);
      }
    } else if (!autoOpenReceipt && !silent) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Status pembayaran masih menunggu. Selesaikan pembayaran di halaman Midtrans.',
            ),
          ),
        );
    }
  }

  Future<void> _openComplaintSheet(CustomerOrder order) async {
    final TextEditingController titleCtrl = TextEditingController();
    final TextEditingController descCtrl = TextEditingController();
    bool submitting = false;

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
              padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Ajukan Keluhan (${order.code})',
                      style: const TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: SojuColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ceritakan kendala pesanan Anda agar tim SOJU dapat segera membantu.',
                      style: TextStyle(
                        fontFamily: AppTypography.family,
                        fontSize: 12.5,
                        color: SojuColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Judul Kendala',
                        hintText: 'Contoh: Saus kurang atau kemasan penyok',
                        filled: true,
                        fillColor: SojuColors.homeBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Ceritakan Detail Kendala',
                        filled: true,
                        fillColor: SojuColors.homeBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: submitting
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().length < 3 ||
                                  descCtrl.text.trim().length < 5) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Mohon lengkapi judul dan rincian kendala.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              setSheetState(() => submitting = true);
                              try {
                                final String msg =
                                    await DataProviders.submitCustomerComplaint(
                                  pesananId: order.id,
                                  judul: titleCtrl.text.trim(),
                                  deskripsi: descCtrl.text.trim(),
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: SojuColors.brandEmerald,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (ctx.mounted) {
                                  setSheetState(() => submitting = false);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        e
                                            .toString()
                                            .replaceFirst('Exception: ', ''),
                                      ),
                                      backgroundColor: SojuColors.expense,
                                    ),
                                  );
                                }
                              }
                            },
                      child: Text(
                        submitting ? 'Mengirim...' : 'Kirim Keluhan ke SOJU',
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final CustomerOrdersController controller = _controller;

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double scale = (width > 480 ? 480 : width) / 430;

            return Scaffold(
              key: const Key('customer_orders_screen'),
              backgroundColor: SojuColors.homeBackground,
              body: SafeArea(
                bottom: false,
                child: RefreshIndicator(
                  onRefresh: controller.refresh,
                  color: SojuColors.primary,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: <Widget>[
                      // Header Section
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            20 * scale,
                            18 * scale,
                            20 * scale,
                            10 * scale,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  const Text(
                                    'Pesanan Saya',
                                    style: TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: SojuColors.ink,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  if (widget.onOpenNotifications != null)
                                    IconButton(
                                      key: const Key('customer_orders_notifications_btn'),
                                      onPressed: widget.onOpenNotifications,
                                      tooltip: 'Notifikasi',
                                      icon: const Icon(
                                        CupertinoIcons.bell,
                                        color: SojuColors.ink,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Riwayat dan status pesanan Anda di SOJU.',
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 13.5,
                                  color: SojuColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Underline Status Tabs (user-friendly dengan jumlah live)
                              SojuUnderlineTabBar(
                                tabs: const <String>[
                                  'Semua',
                                  'Menunggu',
                                  'Diproses',
                                  'Selesai',
                                  'Batal',
                                ],
                                selectedIndex: controller.statusFilter == null
                                    ? 0
                                    : CustomerOrderStatus.values
                                            .indexOf(controller.statusFilter!) +
                                        1,
                                badges: <int?>[
                                  controller.orders.length,
                                  controller.orders
                                      .where((CustomerOrder o) =>
                                          o.status ==
                                          CustomerOrderStatus.menungguKonfirmasi)
                                      .length,
                                  controller.orders
                                      .where((CustomerOrder o) =>
                                          o.status ==
                                          CustomerOrderStatus.diproses)
                                      .length,
                                  controller.orders
                                      .where((CustomerOrder o) =>
                                          o.status ==
                                          CustomerOrderStatus.selesai)
                                      .length,
                                  controller.orders
                                      .where((CustomerOrder o) =>
                                          o.status ==
                                          CustomerOrderStatus.dibatalkan)
                                      .length,
                                ],
                                onSelected: (int index) {
                                  if (index == 0) {
                                    controller.setFilter(null);
                                  } else {
                                    controller.setFilter(
                                      CustomerOrderStatus.values[index - 1],
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Content: Loading / Error / Empty / List
                      if (controller.isLoading && controller.orders.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: SojuColors.primary,
                            ),
                          ),
                        )
                      else if (controller.errorMessage != null &&
                          controller.orders.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 48,
                                    color: SojuColors.expense,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    controller.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 14,
                                      color: SojuColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: controller.loadOrders,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Coba Lagi'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: SojuColors.primary,
                                      foregroundColor: SojuColors.surface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (controller.filteredOrders.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: const BoxDecoration(
                                      color: SojuColors.field,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 38,
                                      color: SojuColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Belum Ada Pesanan',
                                    style: TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: SojuColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Pesanan Anda akan ditampilkan lengkap dengan status terkini di sini.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 13,
                                      color: SojuColors.inkMuted,
                                    ),
                                  ),
                                  if (widget.onBrowseMenu != null) ...<Widget>[
                                    const SizedBox(height: 20),
                                    FilledButton(
                                      key: const Key('customer_orders_empty_browse'),
                                      onPressed: widget.onBrowseMenu,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: SojuColors.primary,
                                        foregroundColor: SojuColors.surface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text('Lihat Menu'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            20 * scale,
                            8 * scale,
                            20 * scale,
                            kBottomContentInset * scale + 24,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (BuildContext context, int index) {
                                final CustomerOrder order =
                                    controller.filteredOrders[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: OrderItemCard(
                                    order: order,
                                    isSyncing:
                                        controller.syncingOrderId == order.id,
                                    onPayMidtrans: () =>
                                        _handlePayMidtrans(order),
                                    onSyncPayment: () => _handleSyncPayment(
                                      order.id,
                                      autoOpenReceipt: true,
                                    ),
                                    onReportComplaint: () =>
                                        _openComplaintSheet(order),
                                  ),
                                );
                              },
                              childCount: controller.filteredOrders.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
