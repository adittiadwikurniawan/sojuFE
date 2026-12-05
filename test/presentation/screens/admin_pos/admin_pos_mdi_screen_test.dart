import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/presentation/screens/admin_pos/admin_pos_mdi_screen.dart';

void main() {
  testWidgets(
    'AdminPosMdiScreen preserves Hold Bill state across multiple tabs via IndexedStack',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AdminPosMdiScreen(),
        ),
      );

      // Isi Tab #1 (Pesanan #1)
      await tester.enterText(find.byKey(const Key('pos_customer_bill-1')), 'Kak Rani');
      await tester.tap(find.byKey(const Key('pos_plus_bill-1_1:base')));
      await tester.pump();
      expect(find.text('Simpan Transaksi (Rp 30.000)'), findsOneWidget);

      // Buka Tab #2 (Hold Bill kedua)
      await tester.tap(find.byKey(const Key('pos_mdi_add_tab')));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan #2'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('pos_customer_bill-2')), 'Pak Budi');
      await tester.tap(find.byKey(const Key('pos_plus_bill-2_2:base')));
      await tester.pump();
      expect(find.text('Simpan Transaksi (Rp 35.000)'), findsOneWidget);

      // Kembali ke Tab #1 -> input Kak Rani & nominal Rp 30.000 tetap utuh!
      await tester.tap(find.byKey(const Key('pos_mdi_tab_0')));
      await tester.pumpAndSettle();
      expect(find.text('Simpan Transaksi (Rp 30.000)'), findsOneWidget);
      expect(find.text('Kak Rani'), findsOneWidget);
    },
  );
}
