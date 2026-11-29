import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service singleton untuk push notification sistem & lokal (Android & iOS).
/// Aman dijalankan di Flutter Web (graceful no-op fallback).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Inisialisasi channel dan settings notifikasi platform.
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (kIsWeb) {
      if (kDebugMode) {
        debugPrint('[NotificationService] Running on Web - OS notifications bypassed.');
      }
      _isInitialized = true;
      return;
    }

    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (kDebugMode) {
            debugPrint('[NotificationService] Notification tapped: ${response.payload}');
          }
        },
      );

      // Request permission Android 13+ (API 33+)
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
      }

      _isInitialized = true;
      if (kDebugMode) {
        debugPrint('[NotificationService] Initialized successfully.');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[NotificationService] Initialization error: $e');
      }
    }
  }

  /// Menampilkan notifikasi push sistem.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) {
      if (kDebugMode) {
        debugPrint('[NotificationService WEB SIMULATION] $title: $body');
      }
      return;
    }

    if (!_isInitialized) {
      await initialize();
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'soju_operasional_channel',
      'SOJU Operasional & Pesanan',
      channelDescription:
          'Notifikasi pesanan customer baru, pencatatan kas, dan audit operasional SOJU.',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }
}
