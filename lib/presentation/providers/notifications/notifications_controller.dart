// lib/presentation/providers/notifications/notifications_controller.dart
//
// Controller inbox notifikasi real-time lintas peran (Admin & Customer)
// yang terhubung ke `/api/v1/notifications` atau `/api/customer/notifications`
// serta memicu OS Local Notification saat notifikasi baru tiba.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/datasources/remote/notification_remote_datasource.dart';

@immutable
class AppInboxNotification {
  const AppInboxNotification({
    required this.id,
    required this.tipe,
    required this.judul,
    required this.pesan,
    required this.dibuatPada,
    this.actionUrl,
    this.dibacaPada,
    this.pesananId,
    this.kodePesanan,
  });

  final int id;
  final String tipe;
  final String judul;
  final String pesan;
  final String? actionUrl;
  final DateTime? dibacaPada;
  final DateTime dibuatPada;
  final int? pesananId;
  final String? kodePesanan;

  bool get isUnread => dibacaPada == null;

  bool get canQuickProcessOrder {
    final String upper = tipe.toUpperCase();
    return (upper == 'PESANAN_BARU' || upper == 'PEMBAYARAN_LUNAS') &&
        pesananId != null &&
        pesananId! > 0;
  }

  AppInboxNotification copyWith({DateTime? dibacaPada}) {
    return AppInboxNotification(
      id: id,
      tipe: tipe,
      judul: judul,
      pesan: pesan,
      actionUrl: actionUrl,
      dibacaPada: dibacaPada ?? this.dibacaPada,
      dibuatPada: dibuatPada,
      pesananId: pesananId,
      kodePesanan: kodePesanan,
    );
  }

  static AppInboxNotification? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final int? id = int.tryParse(raw['id']?.toString() ?? '');
    if (id == null) return null;
    final String judul = (raw['judul'] ?? '').toString().trim();
    final String pesan = (raw['pesan'] ?? '').toString().trim();
    if (judul.isEmpty && pesan.isEmpty) return null;

    DateTime parseDate(Object? v, {required DateTime fallback}) {
      if (v is String && v.trim().isNotEmpty) {
        return DateTime.tryParse(v.trim())?.toLocal() ?? fallback;
      }
      return fallback;
    }

    final Object? dibacaRaw = raw['dibacaPada'];
    final DateTime? dibacaPada =
        dibacaRaw is String && dibacaRaw.trim().isNotEmpty
            ? DateTime.tryParse(dibacaRaw.trim())?.toLocal()
            : null;

    final String? actionUrl = raw['actionUrl'] is String &&
            (raw['actionUrl'] as String).trim().isNotEmpty
        ? (raw['actionUrl'] as String).trim()
        : null;

    int? pesananId;
    String? kodePesanan;
    final Object? metaRaw = raw['meta'];
    if (metaRaw is Map) {
      final Object? pidRaw = metaRaw['pesananId'] ?? metaRaw['orderId'];
      if (pidRaw is int && pidRaw > 0) {
        pesananId = pidRaw;
      } else if (pidRaw != null) {
        final int? parsedPid = int.tryParse(pidRaw.toString());
        if (parsedPid != null && parsedPid > 0) pesananId = parsedPid;
      }
      final Object? kodeRaw = metaRaw['kode'] ?? metaRaw['orderCode'];
      if (kodeRaw is String && kodeRaw.trim().isNotEmpty) {
        kodePesanan = kodeRaw.trim();
      }
    }

    return AppInboxNotification(
      id: id,
      tipe: (raw['tipe'] ?? 'INFO').toString().trim(),
      judul: judul.isNotEmpty ? judul : 'Notifikasi SOJU',
      pesan: pesan,
      actionUrl: actionUrl,
      dibacaPada: dibacaPada,
      dibuatPada: parseDate(raw['dibuatPada'], fallback: DateTime.now()),
      pesananId: pesananId,
      kodePesanan: kodePesanan,
    );
  }
}

class NotificationsController extends ChangeNotifier {
  NotificationsController({
    required NotificationRemoteDataSource? dataSource,
    required this.isCustomer,
    bool enableOsPushAlerts = true,
  })  : _dataSource = dataSource,
        _enableOsPushAlerts = enableOsPushAlerts;

  /// Counter unread reaktif bersama agar badge lonceng di Dashboard & layar
  /// Notifikasi selalu sinkron setelah notifikasi dibaca.
  static final ValueNotifier<int> adminUnreadCount = ValueNotifier<int>(0);
  static final ValueNotifier<int> customerUnreadCount = ValueNotifier<int>(0);

  static final Set<int> _locallyReadAdminIds = <int>{};
  static final Set<int> _locallyReadCustomerIds = <int>{};
  static DateTime? _markedAllAdminReadAt;
  static DateTime? _markedAllCustomerReadAt;

  static void resetSharedState() {
    adminUnreadCount.value = 0;
    customerUnreadCount.value = 0;
    _locallyReadAdminIds.clear();
    _locallyReadCustomerIds.clear();
    _markedAllAdminReadAt = null;
    _markedAllCustomerReadAt = null;
  }

  Set<int> get _locallyReadIds =>
      isCustomer ? _locallyReadCustomerIds : _locallyReadAdminIds;

  DateTime? get _markedAllReadAt =>
      isCustomer ? _markedAllCustomerReadAt : _markedAllAdminReadAt;

  set _markedAllReadAt(DateTime? value) {
    if (isCustomer) {
      _markedAllCustomerReadAt = value;
    } else {
      _markedAllAdminReadAt = value;
    }
  }

  void _syncSharedUnread() {
    final ValueNotifier<int> target =
        isCustomer ? customerUnreadCount : adminUnreadCount;
    target.value = unreadCount;
  }

  final NotificationRemoteDataSource? _dataSource;
  final bool isCustomer;
  final bool _enableOsPushAlerts;

  bool _isLoading = false;
  String? _errorMessage;
  List<AppInboxNotification> _items = const <AppInboxNotification>[];
  final Set<int> _knownIds = <int>{};
  bool _hasLoadedOnce = false;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<AppInboxNotification> get items => _items;
  int get unreadCount =>
      _items.where((AppInboxNotification n) => n.isUnread).length;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> load() async {
    final NotificationRemoteDataSource? ds = _dataSource;
    if (ds == null) {
      _items = const <AppInboxNotification>[];
      _errorMessage = null;
      _safeNotify();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final Map<String, Object?> response = await ds.fetchNotifications(
        isCustomer: isCustomer,
      );
      final Object? data = response['data'];
      final List<Object?> rawList = data is Map && data['notifications'] is List
          ? data['notifications'] as List<Object?>
          : (data is List ? data : const <Object?>[]);

      final DateTime localNow = DateTime.now();
      final DateTime? markedAllAt = _markedAllReadAt;
      final List<AppInboxNotification> parsed = rawList
          .map(AppInboxNotification.tryFromJson)
          .whereType<AppInboxNotification>()
          .map((AppInboxNotification n) {
            if (!n.isUnread) {
              _locallyReadIds.remove(n.id);
              return n;
            }
            if (_locallyReadIds.contains(n.id) ||
                (markedAllAt != null && !n.dibuatPada.isAfter(markedAllAt))) {
              return n.copyWith(dibacaPada: markedAllAt ?? localNow);
            }
            return n;
          })
          .toList(growable: false);

      if (_hasLoadedOnce && _enableOsPushAlerts) {
        for (final AppInboxNotification notif in parsed) {
          if (notif.isUnread && !_knownIds.contains(notif.id)) {
            final String encodedPayload = jsonEncode(<String, Object?>{
              'id': notif.id,
              'tipe': notif.tipe,
              'actionUrl': notif.actionUrl,
              'pesananId': notif.pesananId,
              'isCustomer': isCustomer,
            });
            NotificationService.instance.showNotification(
              id: notif.id,
              title: notif.judul,
              body: notif.pesan,
              payload: encodedPayload,
              tipe: notif.tipe,
              actionUrl: notif.actionUrl,
              pesananId: notif.pesananId,
              isCustomer: isCustomer,
            );
          }
        }
      }

      for (final AppInboxNotification notif in parsed) {
        _knownIds.add(notif.id);
      }
      _hasLoadedOnce = true;
      _items = parsed;
      _errorMessage = null;
      _syncSharedUnread();
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat notifikasi. Coba tarik ke bawah untuk muat ulang.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> refresh() => load();

  Future<void> markRead(int id) async {
    final DateTime now = DateTime.now();
    _locallyReadIds.add(id);
    _items = _items
        .map(
          (AppInboxNotification n) =>
              n.id == id && n.isUnread ? n.copyWith(dibacaPada: now) : n,
        )
        .toList(growable: false);
    _syncSharedUnread();
    _safeNotify();

    final NotificationRemoteDataSource? ds = _dataSource;
    if (ds != null) {
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          await ds.markRead(isCustomer: isCustomer, id: id);
          break;
        } catch (_) {
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 400));
          }
        }
      }
    }
  }

  Future<void> markAllRead() async {
    final ValueNotifier<int> sharedTarget =
        isCustomer ? customerUnreadCount : adminUnreadCount;
    if (unreadCount == 0 && sharedTarget.value == 0) return;
    final DateTime now = DateTime.now();
    _markedAllReadAt = now;
    for (final AppInboxNotification n in _items) {
      if (n.isUnread) _locallyReadIds.add(n.id);
    }
    _items = _items
        .map(
          (AppInboxNotification n) =>
              n.isUnread ? n.copyWith(dibacaPada: now) : n,
        )
        .toList(growable: false);
    _syncSharedUnread();
    _safeNotify();

    final NotificationRemoteDataSource? ds = _dataSource;
    if (ds != null) {
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          await ds.markAllRead(isCustomer: isCustomer);
          break;
        } catch (_) {
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
      }
    }
  }
}
