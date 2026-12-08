// lib/presentation/widgets/global_notification_watcher.dart
//
// Watcher global yang berjalan di shell Admin & Pelanggan saat login:
// 1. Meminta izin Push Notifikasi 1x per sesi melalui PushPermissionDialog.
// 2. Memantau notifikasi baru tiap 6 detik lewat NotificationsController (OS Push).
// 3. Menampilkan banner notifikasi melayang (gaya iOS) di atas layar bila ada
//    notifikasi baru masuk agar selalu terlihat di Android, iOS, macOS, maupun Web.

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/services/notification_service.dart';
import '../../core/themes/app_typography.dart';
import '../../core/themes/soju_colors.dart';
import '../../data/data_providers.dart';
import '../providers/notifications/notifications_controller.dart';
import 'push_permission_dialog.dart';

class GlobalNotificationWatcher extends StatefulWidget {
  const GlobalNotificationWatcher({
    super.key,
    required this.isCustomer,
    required this.enabled,
    required this.child,
    this.pollInterval = const Duration(seconds: 6),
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
  static bool _promptedThisSession = false;

  Timer? _timer;
  Timer? _bannerTimer;
  NotificationsController? _controller;
  StreamSubscription<LocalPushEvent>? _pushSub;
  LocalPushEvent? _activeBanner;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pushSub = NotificationService.instance.onNotification.listen((event) {
      if (!mounted) return;
      _bannerTimer?.cancel();
      setState(() => _activeBanner = event);
      _bannerTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() => _activeBanner = null);
        }
      });
    });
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
    _bannerTimer?.cancel();
    _pushSub?.cancel();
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
    _maybeAskPermission();
  }

  void _maybeAskPermission() {
    if (_promptedThisSession || NotificationService.instance.isPermissionGranted) {
      return;
    }
    _promptedThisSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.enabled || !DataProviders.hasApiClient) return;
      PushPermissionDialog.show(context, isCustomer: widget.isCustomer);
    });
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
  Widget build(BuildContext context) {
    final LocalPushEvent? banner = _activeBanner;
    return Stack(
      children: <Widget>[
        widget.child,
        if (banner != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 10,
            left: 14,
            right: 14,
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () => setState(() => _activeBanner = null),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x241E3A8A),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          CupertinoIcons.bell_fill,
                          size: 18,
                          color: SojuColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              banner.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: SojuColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              banner.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.family,
                                fontSize: 12.5,
                                color: SojuColors.inkMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        CupertinoIcons.xmark,
                        size: 15,
                        color: SojuColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
