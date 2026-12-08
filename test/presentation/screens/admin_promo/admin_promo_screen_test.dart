// test/presentation/screens/admin_promo/admin_promo_screen_test.dart
//
// Widget & unit test Pusat Promo & Voucher Admin (`/admin/promos`) + parsing meta notifikasi.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/themes/app_theme.dart';
import 'package:soju_fe/data/data_providers.dart';
import 'package:soju_fe/presentation/providers/notifications/notifications_controller.dart';
import 'package:soju_fe/presentation/screens/admin_promo/admin_promo_screen.dart';

void main() {
  setUp(() {
    DataProviders.resetAuth();
  });

  test('AppInboxNotification mem-parsing meta pesananId & kode untuk aksi cepat', () {
    final AppInboxNotification? notif = AppInboxNotification.tryFromJson(
      <String, Object?>{
        'id': 42,
        'tipe': 'PESANAN_BARU',
        'judul': 'Pesanan Baru #PSN-1001',
        'pesan': 'Ada pesanan baru.',
        'actionUrl': '/dashboard/orders?kode=PSN-1001',
        'dibuatPada': '2026-12-08T10:00:00.000Z',
        'meta': <String, Object?>{'pesananId': 88, 'kode': 'PSN-1001'},
      },
    );

    expect(notif, isNotNull);
    expect(notif!.pesananId, 88);
    expect(notif.kodePesanan, 'PSN-1001');
    expect(notif.canQuickProcessOrder, isTrue);
  });

  testWidgets(
    'AdminPromoScreen menampilkan 3 tab (Diskon, Flash Sale, Voucher) dan dapat berpindah tab',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const AdminPromoScreen(
            dataSourceFactory: DataProviders.createAdminPromoDataSource,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pusat Promo & Voucher'), findsOneWidget);
      expect(find.text('Diskon Frozen Akhir Pekan'), findsOneWidget);

      // Pindah ke Flash Sale
      await tester.tap(find.textContaining('Flash Sale'));
      await tester.pumpAndSettle();
      expect(find.text('Flash Sale Sosis Solo'), findsOneWidget);

      // Pindah ke Voucher
      await tester.tap(find.textContaining('Voucher ('));
      await tester.pumpAndSettle();
      expect(find.text('HEMATSOJU'), findsOneWidget);
    },
  );
}
