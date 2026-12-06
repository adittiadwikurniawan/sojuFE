// test/presentation/screens/admin_crm/admin_crm_tahap4_test.dart
//
// Widget & unit test CRM Tahap 4: Profil 360°, Komplain Pelanggan, & Broadcast Kampanye.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/themes/app_theme.dart';
import 'package:soju_fe/data/data_providers.dart';
import 'package:soju_fe/data/datasources/mock/admin_crm_mock_datasource.dart';
import 'package:soju_fe/data/repositories/admin_crm_repository_impl.dart';
import 'package:soju_fe/domain/entities/admin_crm_entity.dart';
import 'package:soju_fe/presentation/screens/admin_crm/admin_crm_screen.dart';

void main() {
  setUp(() {
    DataProviders.resetAuth();
  });

  test('AdminCrmRepositoryImpl mem-parsing metrik 360° dan kanal kampanye',
      () async {
    final AdminCrmRepositoryImpl repo = AdminCrmRepositoryImpl(
      AdminCrmMockDataSource(),
    );

    final summaryRes = await repo.fetchCustomerSummary();
    expect(summaryRes.isSuccess, isTrue);
    expect(summaryRes.valueOrNull!.komplainTerbuka, 1);

    final customersRes = await repo.fetchCustomers();
    expect(customersRes.isSuccess, isTrue);
    final AdminCustomerItem siti = customersRes.valueOrNull!.first;
    expect(siti.levelMember, 'Silver');
    expect(siti.totalBelanja, 620000);
    expect(siti.poinEstimasi, 62);
    expect(siti.segmen, 'RUTIN');
    expect(siti.tags, contains('VIP'));

    final campaignsRes = await repo.fetchCampaigns();
    expect(campaignsRes.isSuccess, isTrue);
    final CrmCampaignItem camp = campaignsRes.valueOrNull!.first;
    expect(camp.channel, CrmCampaignChannel.email);
    expect(camp.status, 'DRAF');
  });

  testWidgets(
    'AdminCrmScreen membuka Profil 360°, menyimpan catatan CRM, tab Komplain, dan aksi Broadcast',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const AdminCrmScreen(
            controllerFactory: DataProviders.createAdminCrmController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap kartu pelanggan -> Profil 360° terbuka
      await tester.tap(find.byKey(const Key('crm_customer_card_1')));
      await tester.pumpAndSettle();

      expect(find.text('Follow-Up WhatsApp 1-Klik'), findsOneWidget);
      expect(find.text('62 poin'), findsOneWidget);
      expect(find.text('Menu Favorit'), findsOneWidget);

      // Edit catatan & simpan
      await tester.enterText(
        find.byKey(const Key('crm_detail_notes_input')),
        'Suka sosis solo pedas',
      );
      await tester.ensureVisible(find.byKey(const Key('crm_detail_save_btn')));
      await tester.tap(find.byKey(const Key('crm_detail_save_btn')));
      await tester.pumpAndSettle();

      expect(
        find.text('Tag & catatan pelanggan berhasil disimpan.'),
        findsOneWidget,
      );

      // 2. Pindah ke tab Komplain
      await tester.tap(find.textContaining('Komplain ('));
      await tester.pumpAndSettle();

      expect(find.text('Saus sambal kurang 1 sachet'), findsOneWidget);

      // 3. Pindah ke tab Kampanye CRM & uji coba kirim
      await tester.tap(find.textContaining('Kampanye CRM'));
      await tester.pumpAndSettle();

      expect(find.text('Email Promo'), findsOneWidget);
      expect(find.byKey(const Key('campaign_test_send_1')), findsOneWidget);
      expect(find.byKey(const Key('campaign_dispatch_1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('campaign_test_send_1')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Email uji coba kampanye'), findsOneWidget);
    },
  );
}
