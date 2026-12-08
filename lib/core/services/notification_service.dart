import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Payload ringan notifikasi lokal untuk ditampilkan juga sebagai banner in-app.
class LocalPushEvent {
  const LocalPushEvent({
    required this.id,
    required this.title,
    required this.body,
    this.payload,
    this.tipe,
    this.actionUrl,
    this.pesananId,
    this.isCustomer = false,
  });

  final int id;
  final String title;
  final String body;
  final String? payload;
  final String? tipe;
  final String? actionUrl;
  final int? pesananId;
  final bool isCustomer;
}

/// Service singleton untuk push notification sistem & lokal (Android, iOS, macOS)
/// sekaligus menyiarkan banner in-app agar tetap terlihat di semua platform (termasuk Web).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<LocalPushEvent> _inAppController =
      StreamController<LocalPushEvent>.broadcast();
  final StreamController<String> _tapController =
      StreamController<String>.broadcast();

  Stream<LocalPushEvent> get onNotification => _inAppController.stream;
  Stream<String> get onNotificationTap => _tapController.stream;

  bool _isInitialized = false;
  bool _permissionGranted = false;
  bool _alertsEnabled = true;

  bool get isPermissionGranted => _permissionGranted;
  bool get alertsEnabled => _alertsEnabled;

  void setAlertsEnabled(bool enabled) {
    _alertsEnabled = enabled;
  }

  /// Inisialisasi channel dan settings notifikasi platform.
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings darwinSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final String? rawPayload = response.payload;
          if (rawPayload != null && rawPayload.isNotEmpty && !_tapController.isClosed) {
            _tapController.add(rawPayload);
          }
          if (kDebugMode) {
            debugPrint(
              '[NotificationService] Notification tapped: ${response.payload}',
            );
          }
        },
      );

      _isInitialized = true;
      await requestPermission();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[NotificationService] Initialization error: $e');
      }
    }
  }

  /// Meminta izin notifikasi OS secara eksplisit pada Android 13+, iOS, dan macOS.
  Future<bool> requestPermission() async {
    if (kIsWeb) {
      _permissionGranted = true;
      return true;
    }
    if (!_isInitialized) {
      await initialize();
    }

    bool granted = false;
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidImpl =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final bool? res = await androidImpl.requestNotificationsPermission();
        granted = res ?? true;
      }

      final IOSFlutterLocalNotificationsPlugin? iosImpl =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final bool? res = await iosImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = res ?? granted;
      }

      final MacOSFlutterLocalNotificationsPlugin? macImpl =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>();
      if (macImpl != null) {
        final bool? res = await macImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = res ?? granted;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[NotificationService] Permission request error: $e');
      }
    }

    _permissionGranted = granted;
    return granted;
  }

  /// Menampilkan notifikasi push sistem (OS) sekaligus memancarkan event banner in-app.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? tipe,
    String? actionUrl,
    int? pesananId,
    bool isCustomer = false,
  }) async {
    if (!_alertsEnabled) {
      return;
    }
    if (!_inAppController.isClosed) {
      _inAppController.add(
        LocalPushEvent(
          id: id,
          title: title,
          body: body,
          payload: payload,
          tipe: tipe,
          actionUrl: actionUrl,
          pesananId: pesananId,
          isCustomer: isCustomer,
        ),
      );
    }

    if (kIsWeb) {
      return;
    }

    if (!_isInitialized) {
      await initialize();
    }

    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'soju_operasional_channel',
        'SOJU FnB • Pesanan & Pembayaran',
        channelDescription:
            'Notifikasi pesanan baru, pembayaran lunas, dan pembaruan status pesanan SOJU FnB.',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        playSound: true,
        enableVibration: true,
      );

      const DarwinNotificationDetails darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[NotificationService] showNotification error: $e');
      }
    }
  }
}
