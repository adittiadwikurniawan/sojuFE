// lib/presentation/widgets/global_notification_watcher.dart
//
// Watcher global ringan yang berjalan di shell Admin & Pelanggan saat login.
// Memantau notifikasi baru dari server lewat NotificationsController dan
// memicu banner OS NotificationService secara otomatis tanpa mengganggu halaman.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../data/data_providers.dart';
import '../providers/notifications/notifications_controller.dart';

class GlobalNotificationWatcher extends StatefulWidget {
  const GlobalNotificationWatcher({
    super.key,
    required this.isCustomer,
    required this.enabled,
    required this.child,
    this.pollInterval = const Duration(seconds: 25),
  });

  final bool isCustomer;
  final bool enabled;
  final Widget child;
  final Duration pollInterval;

  @override
  State<GlobalNotificationWatcher> createState() =>
      _GlobalNotificationWatcherState();
}

class _GlobalNotificationWatcherState extends State<GlobalNotificationWatcher>
    with WidgetsBindingObserver {
  Timer? _timer;
  NotificationsController? _controller;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rebuildController();
  }

  @override
  void didUpdateWidget(covariant GlobalNotificationWatcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.isCustomer != widget.isCustomer) {
      _rebuildController();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimer();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _rebuildController() {
    _timer?.cancel();
    _timer = null;
    _controller?.dispose();
    _controller = null;
    if (!widget.enabled || !DataProviders.hasApiClient) return;

    _controller = DataProviders.createNotificationsController(
      isCustomer: widget.isCustomer,
    );
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!widget.enabled || _controller == null) return;
    _pollOnce();
    _timer = Timer.periodic(widget.pollInterval, (_) => _pollOnce());
  }

  Future<void> _pollOnce() async {
    if (_polling || !mounted || _controller == null) return;
    _polling = true;
    try {
      await _controller!.load();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GlobalNotificationWatcher] poll skipped: $e');
      }
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
