// lib/presentation/screens/notifications/notifications_screen.dart
//
// Layar Notifikasi lintas peran (Admin & Customer).
// - Saat [controller] atau [controllerFactory] tersedia: menampilkan inbox real-time
//   dari backend (`/api/v1/notifications` atau `/api/customer/notifications`) dengan
//   pull-to-refresh, tandai dibaca, dan navigasi ke detail pesanan.
// - Saat dirender terisolasi di widget test lama tanpa controller: memakai [data].

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../providers/notifications/notifications_controller.dart';
import '../../widgets/role_badge_pill.dart';
import 'models/notifications_view_data.dart';
import 'widgets/notification_card.dart';
import 'widgets/notifications_top_bar.dart';
import 'widgets/urgent_alert_banner.dart';

/// Layar daftar notifikasi.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.data = NotificationsViewData.sample,
    this.controller,
    this.controllerFactory,
    this.onBack,
    this.onReconcile,
    this.onAction,
    this.onOpenNotificationUrl,
    this.onQuickProcessOrder,
  });

  /// Data tampilan statis (khusus mode isolated widget test tanpa controller).
  final NotificationsViewData data;

  /// Controller live yang di-inject langsung.
  final NotificationsController? controller;

  /// Factory controller live dari composition root (`DataProviders`).
  final NotificationsController Function()? controllerFactory;

  /// Aksi tombol kembali.
  final VoidCallback? onBack;

  /// Membuka halaman rekonsiliasi kas (Analytics) dari mode statis.
  final VoidCallback? onReconcile;

  /// Callback aksi mode statis.
  final void Function(
    AppNotificationData notification,
    NotificationActionData action,
  )? onAction;

  /// Navigasi saat notifikasi live ditekan (mis. ke `/admin/orders` atau `/customer/orders`).
  final ValueChanged<String?>? onOpenNotificationUrl;

  /// Aksi cepat konfirmasi/proses pesanan langsung dari kartu notifikasi Admin.
  final Future<bool> Function(AppInboxNotification item, int orderId)?
      onQuickProcessOrder;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationsController? _internalController;
  final Set<String> _readIds = <String>{};
  int _selectedFilterTab = 0; // 0: Semua, 1: Belum Dibaca, 2: Sudah Dibaca
  int? _processingOrderId;

  NotificationsController? get _liveController =>
      widget.controller ?? _internalController;

  bool get _isLiveMode => _liveController != null;

  void _initInternalController() {
    _internalController?.dispose();
    _internalController = null;
    if (widget.controller == null && widget.controllerFactory != null) {
      _internalController = widget.controllerFactory!();
    }
    if (_liveController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _liveController?.load();
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _initInternalController();
  }

  @override
  void didUpdateWidget(covariant NotificationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.controllerFactory != widget.controllerFactory) {
      _initInternalController();
    }
  }

  Future<void> _handleQuickProcess(
    NotificationsController controller,
    AppInboxNotification item,
  ) async {
    final int? orderId = item.pesananId;
    final fn = widget.onQuickProcessOrder;
    if (orderId == null || fn == null || _processingOrderId == orderId) return;
    setState(() => _processingOrderId = orderId);
    try {
      final bool ok = await fn(item, orderId);
      if (ok) {
        await controller.markRead(item.id);
      }
      if (!mounted) return;
      _showSnack(
        ok
            ? 'Pesanan ${item.kodePesanan ?? '#$orderId'} masuk tahap Diproses.'
            : 'Gagal memproses pesanan. Buka halaman Pesanan untuk mengecek status.',
      );
    } finally {
      if (mounted) {
        setState(() => _processingOrderId = null);
      }
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  bool _isUnreadStatic(AppNotificationData notification) =>
      notification.isUnread && !_readIds.contains(notification.id);

  int get _unreadStaticCount =>
      widget.data.notifications.where(_isUnreadStatic).length;

  List<AppNotificationData> get _filteredStaticNotifications {
    switch (_selectedFilterTab) {
      case 1:
        return widget.data.notifications.where(_isUnreadStatic).toList();
      case 2:
        return widget.data.notifications
            .where((AppNotificationData n) => !_isUnreadStatic(n))
            .toList();
      default:
        return widget.data.notifications;
    }
  }

  void _markAllStaticAsRead() {
    setState(() {
      for (final AppNotificationData n in widget.data.notifications) {
        _readIds.add(n.id);
      }
    });
    _showSnack('Semua notifikasi ditandai sudah dibaca.');
  }

  void _handleUrgentTap() {
    final VoidCallback? reconcile = widget.onReconcile;
    if (reconcile != null) {
      reconcile();
      return;
    }
    _showSnack('Rekonsiliasi kas belum tersambung ke API.');
  }

  void _handleStaticAction(
    AppNotificationData notification,
    NotificationActionData action,
  ) {
    if (action.kind == NotificationActionKind.dismiss) {
      setState(() => _readIds.add(notification.id));
      widget.onAction?.call(notification, action);
      return;
    }

    if (action.kind == NotificationActionKind.reconcile) {
      final VoidCallback? reconcile = widget.onReconcile;
      if (reconcile != null) {
        widget.onAction?.call(notification, action);
        reconcile();
        return;
      }
    }

    final void Function(
      AppNotificationData notification,
      NotificationActionData action,
    )? handler = widget.onAction;
    if (handler != null) {
      handler(notification, action);
      return;
    }
    _showSnack('Aksi "${action.label}" belum tersambung ke API.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLiveMode) {
      return _buildLiveScreen(context, _liveController!);
    }
    return _buildStaticScreen(context);
  }

  Widget _buildLiveScreen(
    BuildContext context,
    NotificationsController controller,
  ) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final List<AppInboxNotification> allItems = controller.items;
        final int unreadCount = controller.unreadCount;
        final List<AppInboxNotification> filtered = switch (_selectedFilterTab) {
          1 => allItems.where((AppInboxNotification n) => n.isUnread).toList(),
          2 => allItems.where((AppInboxNotification n) => !n.isUnread).toList(),
          _ => allItems,
        };

        final DateTime now = DateTime.now();
        bool isToday(DateTime d) =>
            d.year == now.year && d.month == now.month && d.day == now.day;

        final List<AppInboxNotification> todayItems =
            filtered.where((AppInboxNotification n) => isToday(n.dibuatPada)).toList();
        final List<AppInboxNotification> earlierItems =
            filtered.where((AppInboxNotification n) => !isToday(n.dibuatPada)).toList();

        return Scaffold(
          key: const Key('live_notifications_screen'),
          backgroundColor: SojuColors.homeBackground,
          body: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double width = math.min(constraints.maxWidth, 480);
                final double scale = width / 430;
                final double topInset = MediaQuery.paddingOf(context).top;
                final double bottomInset = MediaQuery.paddingOf(context).bottom;

                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      children: <Widget>[
                        NotificationsTopBar(
                          scale: scale,
                          topInset: topInset,
                          onBack: widget.onBack,
                          onRefresh: controller.refresh,
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            color: SojuColors.primary,
                            onRefresh: controller.refresh,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.only(
                                bottom: 24 * scale + bottomInset,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  SizedBox(height: 12 * scale),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16 * scale,
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14 * scale,
                                        vertical: 10 * scale,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFFBFDBFE),
                                        ),
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons.bell_fill,
                                            size: 18,
                                            color: SojuColors.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          const Expanded(
                                            child: Text(
                                              'Push Notifikasi Perangkat',
                                              style: TextStyle(
                                                fontFamily: AppTypography.family,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: SojuColors.brandNavy,
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            key: const Key(
                                              'live_notifications_test_push',
                                            ),
                                            onPressed: () async {
                                              await NotificationService.instance
                                                  .requestPermission();
                                              await NotificationService.instance
                                                  .showNotification(
                                                id: DateTime.now()
                                                        .millisecondsSinceEpoch &
                                                    0x7fffffff,
                                                title: 'Notifikasi SOJU Aktif!',
                                                body:
                                                    'Pemberitahuan pesanan & pembayaran siap diterima di perangkat ini.',
                                              );
                                              if (mounted) {
                                                _showSnack(
                                                  'Notifikasi uji coba berhasil dikirim.',
                                                );
                                              }
                                            },
                                            style: TextButton.styleFrom(
                                              backgroundColor:
                                                  SojuColors.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            child: const Text(
                                              'Tes Push',
                                              style: TextStyle(
                                                fontFamily: AppTypography.family,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 12 * scale),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16 * scale,
                                    ),
                                    child: SojuUnderlineTabBar(
                                      tabs: const <String>[
                                        'Semua',
                                        'Belum Dibaca',
                                        'Sudah Dibaca',
                                      ],
                                      selectedIndex: _selectedFilterTab,
                                      badges: <int?>[
                                        allItems.length,
                                        unreadCount,
                                        allItems.length - unreadCount,
                                      ],
                                      onSelected: (int index) => setState(
                                        () => _selectedFilterTab = index,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 14 * scale),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16 * scale,
                                    ),
                                    child: _SectionHeader(
                                      scale: scale,
                                      label: 'HARI INI',
                                      unreadCount: unreadCount,
                                      onMarkAllRead: unreadCount > 0
                                          ? () async {
                                              await controller.markAllRead();
                                              if (mounted) {
                                                _showSnack(
                                                  'Semua notifikasi ditandai sudah dibaca.',
                                                );
                                              }
                                            }
                                          : null,
                                    ),
                                  ),
                                  SizedBox(height: 12 * scale),
                                  if (controller.isLoading && allItems.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 48),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          color: SojuColors.primary,
                                        ),
                                      ),
                                    )
                                  else if (controller.errorMessage != null &&
                                      allItems.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons.exclamationmark_circle,
                                            size: 42,
                                            color: SojuColors.expense,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            controller.errorMessage!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 14,
                                              color: SojuColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          FilledButton(
                                            onPressed: controller.refresh,
                                            style: FilledButton.styleFrom(
                                              backgroundColor: SojuColors.primary,
                                            ),
                                            child: const Text('Coba Lagi'),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (filtered.isEmpty)
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 24 * scale,
                                        vertical: 40 * scale,
                                      ),
                                      child: Column(
                                        children: <Widget>[
                                          const Icon(
                                            CupertinoIcons.bell_slash,
                                            size: 44,
                                            color: SojuColors.inkMuted,
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            _selectedFilterTab == 1
                                                ? 'Semua notifikasi sudah terbaca'
                                                : 'Belum ada notifikasi',
                                            style: const TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: SojuColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'Pembaruan pesanan & pembayaran akan muncul otomatis di sini.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontFamily: AppTypography.family,
                                              fontSize: 13.5,
                                              color: SojuColors.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...<Widget>[
                                    for (final AppInboxNotification item
                                        in todayItems)
                                      _LiveNotificationTile(
                                        item: item,
                                        scale: scale,
                                        isProcessing: item.pesananId != null &&
                                            _processingOrderId == item.pesananId,
                                        onQuickProcess:
                                            widget.onQuickProcessOrder != null &&
                                                    item.canQuickProcessOrder
                                                ? () => _handleQuickProcess(
                                                      controller,
                                                      item,
                                                    )
                                                : null,
                                        onTap: () async {
                                          await controller.markRead(item.id);
                                          widget.onOpenNotificationUrl
                                              ?.call(item.actionUrl);
                                        },
                                      ),
                                    if (earlierItems.isNotEmpty) ...<Widget>[
                                      Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          16 * scale,
                                          12 * scale,
                                          16 * scale,
                                          10 * scale,
                                        ),
                                        child: Text(
                                          'SEBELUMNYA',
                                          style: TextStyle(
                                            fontFamily: AppTypography.family,
                                            fontSize: 11.5 * scale,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.9,
                                            color: const Color(0xFF8393A7),
                                          ),
                                        ),
                                      ),
                                      for (final AppInboxNotification item
                                          in earlierItems)
                                        _LiveNotificationTile(
                                          item: item,
                                          scale: scale,
                                          isProcessing: item.pesananId != null &&
                                              _processingOrderId ==
                                                  item.pesananId,
                                          onQuickProcess:
                                              widget.onQuickProcessOrder !=
                                                          null &&
                                                      item.canQuickProcessOrder
                                                  ? () => _handleQuickProcess(
                                                        controller,
                                                        item,
                                                      )
                                                  : null,
                                          onTap: () async {
                                            await controller.markRead(item.id);
                                            widget.onOpenNotificationUrl
                                                ?.call(item.actionUrl);
                                          },
                                        ),
                                    ],
                                  ],
                                ],
                              ),
                            ),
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
      },
    );
  }

  Widget _buildStaticScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: SojuColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = math.min(constraints.maxWidth, 480);
            final double scale = width / 430;
            final double topInset = MediaQuery.paddingOf(context).top;
            final double bottomInset = MediaQuery.paddingOf(context).bottom;

            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: Column(
                  children: <Widget>[
                    NotificationsTopBar(
                      scale: scale,
                      topInset: topInset,
                      onBack: widget.onBack,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom: 24 * scale + bottomInset,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(height: 9 * scale),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16 * scale,
                              ),
                              child: UrgentAlertBanner(
                                scale: scale,
                                data: widget.data.urgent,
                                onTap: _handleUrgentTap,
                              ),
                            ),
                            SizedBox(height: 16 * scale),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16 * scale,
                              ),
                              child: SojuUnderlineTabBar(
                                tabs: const <String>[
                                  'Semua',
                                  'Belum Dibaca',
                                  'Sudah Dibaca',
                                ],
                                selectedIndex: _selectedFilterTab,
                                badges: <int?>[
                                  widget.data.notifications.length,
                                  _unreadStaticCount,
                                  widget.data.notifications.length -
                                      _unreadStaticCount,
                                ],
                                onSelected: (int index) =>
                                    setState(() => _selectedFilterTab = index),
                              ),
                            ),
                            SizedBox(height: 16 * scale),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16 * scale,
                              ),
                              child: _SectionHeader(
                                scale: scale,
                                label: widget.data.todayLabel,
                                unreadCount: _unreadStaticCount,
                                onMarkAllRead: _unreadStaticCount > 0
                                    ? _markAllStaticAsRead
                                    : null,
                              ),
                            ),
                            SizedBox(height: 14 * scale),
                            if (_filteredStaticNotifications.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24 * scale,
                                  vertical: 32 * scale,
                                ),
                                child: const Column(
                                  children: <Widget>[
                                    Icon(
                                      CupertinoIcons.bell_slash,
                                      size: 44,
                                      color: SojuColors.inkMuted,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Semua notifikasi sudah terbaca',
                                      style: TextStyle(
                                        fontFamily: AppTypography.family,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: SojuColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (final AppNotificationData notification
                                  in _filteredStaticNotifications)
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: 16 * scale,
                                    right: 16 * scale,
                                    bottom: 16 * scale,
                                  ),
                                  child: NotificationCard(
                                    scale: scale,
                                    data: notification,
                                    unread: _isUnreadStatic(notification),
                                    onAction: (NotificationActionData action) =>
                                        _handleStaticAction(
                                      notification,
                                      action,
                                    ),
                                  ),
                                ),
                          ],
                        ),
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
}

class _LiveNotificationTile extends StatelessWidget {
  const _LiveNotificationTile({
    required this.item,
    required this.scale,
    required this.onTap,
    this.onQuickProcess,
    this.isProcessing = false,
  });

  final AppInboxNotification item;
  final double scale;
  final VoidCallback onTap;
  final VoidCallback? onQuickProcess;
  final bool isProcessing;

  IconData _iconForType(String tipe) {
    final String upper = tipe.toUpperCase();
    if (upper.contains('PEMBAYARAN') || upper.contains('LUNAS')) {
      return CupertinoIcons.checkmark_seal_fill;
    }
    if (upper.contains('PESANAN')) {
      return CupertinoIcons.bag_fill;
    }
    return CupertinoIcons.bell_fill;
  }

  Color _accentForType(String tipe) {
    final String upper = tipe.toUpperCase();
    if (upper.contains('PEMBAYARAN') || upper.contains('LUNAS')) {
      return const Color(0xFF047857);
    }
    if (upper.contains('PESANAN')) {
      return SojuColors.primary;
    }
    return const Color(0xFFB45309);
  }

  Color _softBgForType(String tipe) {
    final String upper = tipe.toUpperCase();
    if (upper.contains('PEMBAYARAN') || upper.contains('LUNAS')) {
      return const Color(0xFFECFDF5);
    }
    if (upper.contains('PESANAN')) {
      return const Color(0xFFEEF4FF);
    }
    return const Color(0xFFFEF3C7);
  }

  String _relativeTime(DateTime time) {
    final Duration diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${time.day}/${time.month}/${time.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16 * scale, 0, 16 * scale, 12 * scale),
      child: Material(
        color: item.isUnread ? const Color(0xFFF5F9FF) : SojuColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('live_notification_${item.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: item.isUnread
                    ? const Color(0x401969FF)
                    : SojuColors.hairline,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _softBgForType(item.tipe),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _iconForType(item.tipe),
                    color: _accentForType(item.tipe),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              item.judul,
                              style: TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 14.5,
                                fontWeight: item.isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: SojuColors.ink,
                              ),
                            ),
                          ),
                          if (item.isUnread)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: SojuColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.pesan,
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 13.5,
                          height: 1.4,
                          color: SojuColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _relativeTime(item.dibuatPada),
                        style: const TextStyle(
                          fontFamily: AppTypography.family,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8393A7),
                        ),
                      ),
                      if (onQuickProcess != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            FilledButton(
                              key: Key('live_notification_process_${item.id}'),
                              onPressed: isProcessing ? null : onQuickProcess,
                              style: FilledButton.styleFrom(
                                backgroundColor: SojuColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: Text(
                                isProcessing ? 'Memproses…' : 'Proses Pesanan',
                                style: const TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: onTap,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SojuColors.ink,
                                side: const BorderSide(color: SojuColors.border),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: const Text(
                                'Buka',
                                style: TextStyle(
                                  fontFamily: AppTypography.family,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.scale,
    required this.label,
    required this.unreadCount,
    this.onMarkAllRead,
  });

  final double scale;
  final String label;
  final int unreadCount;
  final VoidCallback? onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 11.5 * scale,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: const Color(0xFF8393A7),
              ),
            ),
            if (unreadCount > 0) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$unreadCount Belum Dibaca',
                  style: TextStyle(
                    fontFamily: AppTypography.family,
                    fontSize: 11 * scale,
                    fontWeight: FontWeight.w700,
                    color: SojuColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (onMarkAllRead != null)
          TextButton(
            onPressed: onMarkAllRead,
            style: TextButton.styleFrom(
              foregroundColor: SojuColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Tandai Semua Dibaca',
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 12 * scale,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
