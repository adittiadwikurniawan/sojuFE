// test/presentation/stabilisasi_v31_mobile_test.dart
//
// Unit & widget test stabilisasi SOJU FnB v3.1 Mobile:
// - RupiahInputFormatter live grouping & batas maksimum Rp 999.999.999
// - ErrorHumanizer penerjemah error teknis menjadi Bahasa Indonesia ramah
// - Custom FieldErrorCard, FormErrorCard, PageErrorCard, PasswordStrengthChecklist
// - CustomerBottomNavBar 3-Tab (Menu | Pesanan | Profil) dengan CupertinoIcons

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/core/utils/error_humanizer.dart';
import 'package:soju_fe/core/utils/rupiah_input_formatter.dart';
import 'package:soju_fe/presentation/widgets/customer_bottom_nav_bar.dart';
import 'package:soju_fe/presentation/widgets/feedback/field_error_card.dart';
import 'package:soju_fe/presentation/widgets/feedback/form_error_card.dart';
import 'package:soju_fe/presentation/widgets/feedback/page_error_card.dart';
import 'package:soju_fe/presentation/widgets/feedback/password_strength_checklist.dart';

void main() {
  group('RupiahInputFormatter v3.1', () {
    const RupiahInputFormatter formatter = RupiahInputFormatter();

    test('memformat angka dengan pemisah ribuan titik secara live', () {
      final TextEditingValue res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '20000'),
      );
      expect(res.text, '20.000');

      final TextEditingValue res2 = formatter.formatEditUpdate(
        res,
        const TextEditingValue(text: '300000'),
      );
      expect(res2.text, '300.000');
    });

    test('membatasi nilai maksimum sesuai defaultMaxValue (999.999.999)', () {
      final TextEditingValue res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '9999999999999'),
      );
      expect(res.text, '999.999.999');
      expect(RupiahInputFormatter.parseDigits(res.text), 999999999);
    });
  });

  group('ErrorHumanizer v3.1', () {
    test('menerjemahkan SocketException dan error teknis menjadi pesan ramah', () {
      expect(
        humanizeError('SocketException: Connection refused'),
        contains('Periksa koneksi internet'),
      );
      expect(
        humanizeError('Internal Server Error 500'),
        contains('Terjadi kendala'),
      );
      expect(
        humanizeError('Exception: Email sudah terdaftar'),
        'Email sudah terdaftar',
      );
    });
  });

  group('Custom Error Cards & PasswordStrengthChecklist', () {
    testWidgets('merender FieldErrorCard, FormErrorCard, dan PageErrorCard',
        (WidgetTester tester) async {
      bool retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const FieldErrorCard(message: 'Harga wajib diisi'),
                const FormErrorCard(
                  title: 'Gagal menyimpan',
                  message: 'Nominal melebihi batas wajar.',
                ),
                PageErrorCard(
                  title: 'Koneksi terputus',
                  message: 'Silakan muat ulang halaman.',
                  onRetry: () => retried = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Harga wajib diisi'), findsOneWidget);
      expect(find.text('Gagal menyimpan'), findsOneWidget);
      expect(find.text('Nominal melebihi batas wajar.'), findsOneWidget);
      expect(find.text('Koneksi terputus'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      expect(retried, isTrue);
    });

    testWidgets('PasswordStrengthChecklist mengevaluasi 4 syarat sandi kuat',
        (WidgetTester tester) async {
      expect(PasswordStrengthResult.evaluate('lemah').isValid, isFalse);
      expect(PasswordStrengthResult.evaluate('Rahasia123!').isValid, isTrue);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PasswordStrengthChecklist(password: 'Rahasia123!'),
          ),
        ),
      );
      expect(find.text('Minimal 8 karakter'), findsOneWidget);
      expect(find.text('Minimal 1 huruf besar (A-Z)'), findsOneWidget);
      expect(find.text('Minimal 1 angka (0-9)'), findsOneWidget);
      expect(find.textContaining('Minimal 1 simbol'), findsOneWidget);
    });
  });

  group('CustomerBottomNavBar 3-Tab', () {
    testWidgets('menampilkan tepat 3 tab: Menu, Pesanan, Profil',
        (WidgetTester tester) async {
      CustomerNavTab? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: CustomerBottomNavBar(
              activeTab: CustomerNavTab.menu,
              onTabSelected: (CustomerNavTab tab) => selected = tab,
            ),
          ),
        ),
      );

      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Pesanan'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Beranda'), findsNothing);
      expect(find.text('Keranjang'), findsNothing);

      await tester.tap(find.byKey(const Key('customer_nav_pesanan')));
      expect(selected, CustomerNavTab.pesanan);
    });
  });
}
