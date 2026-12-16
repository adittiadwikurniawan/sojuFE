import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/services/api_client/api_client.dart';
import 'package:soju_fe/core/services/api_client/api_response.dart';
import 'package:soju_fe/data/datasources/remote/notification_remote_datasource.dart';
import 'package:soju_fe/presentation/providers/notifications/notifications_controller.dart';
import 'package:soju_fe/presentation/screens/notifications/notifications_screen.dart';

class _FakeNotifApiClient implements ApiClient {
  int markReadCalls = 0;
  int markAllCalls = 0;
  Object? lastPatchBody;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async {
    return ApiResponse(
      statusCode: 200,
      body: <String, Object?>{
        'success': true,
        'data': <String, Object?>{
          'unreadCount': 1,
          'notifications': <Map<String, Object?>>[
            <String, Object?>{
              'id': 10,
              'tipe': 'PEMBAYARAN_LUNAS',
              'judul': 'Pembayaran Lunas #PSN-10',
              'pesan': 'Pembayaran Rp 50.000 diterima. Menunggu konfirmasi dapur.',
              'actionUrl': '/dashboard/orders?kode=PSN-10',
              'dibacaPada': null,
              'dibuatPada': DateTime.now().toIso8601String(),
            },
          ],
        },
      },
    );
  }

  @override
  Future<ApiResponse> patch(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async {
    lastPatchBody = body;
    if (path.endsWith('/read-all')) {
      markAllCalls += 1;
    } else if (path.endsWith('/read')) {
      markReadCalls += 1;
    }
    return const ApiResponse(
      statusCode: 200,
      body: <String, Object?>{'success': true, 'data': <String, Object?>{}},
    );
  }

  @override
  Future<ApiResponse> post(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('Live NotificationsScreen loads real inbox, marks read, and navigates', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final _FakeNotifApiClient apiClient = _FakeNotifApiClient();
    final NotificationsController controller = NotificationsController(
      dataSource: NotificationRemoteDataSource(apiClient),
      isCustomer: false,
      enableOsPushAlerts: false,
    );
    addTearDown(controller.dispose);

    String? navigatedUrl;
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          controller: controller,
          onOpenNotificationUrl: (String? url) => navigatedUrl = url,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('live_notifications_screen')), findsOneWidget);
    expect(find.text('Pembayaran Lunas #PSN-10'), findsOneWidget);
    expect(find.text('1 Belum Dibaca'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live_notification_10')));
    await tester.pumpAndSettle();

    expect(apiClient.markReadCalls, 1);
    expect(navigatedUrl, '/dashboard/orders?kode=PSN-10');
    expect(controller.unreadCount, 0);
  });

  testWidgets('markAllRead sends empty JSON body and stays 0 across stale polls', (
    WidgetTester tester,
  ) async {
    NotificationsController.resetSharedState();
    addTearDown(NotificationsController.resetSharedState);

    final _FakeNotifApiClient apiClient = _FakeNotifApiClient();
    final NotificationsController controller = NotificationsController(
      dataSource: NotificationRemoteDataSource(apiClient),
      isCustomer: false,
      enableOsPushAlerts: false,
    );
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.unreadCount, 1);

    await controller.markAllRead();
    expect(apiClient.markAllCalls, 1);
    expect(apiClient.lastPatchBody, isA<Map<String, Object?>>());
    expect(controller.unreadCount, 0);
    expect(NotificationsController.adminUnreadCount.value, 0);

    // Simulasi polling 6 detik menerima payload lama dari server sebelum update DB selesai
    await controller.load();
    expect(controller.unreadCount, 0);
    expect(NotificationsController.adminUnreadCount.value, 0);
  });
}
