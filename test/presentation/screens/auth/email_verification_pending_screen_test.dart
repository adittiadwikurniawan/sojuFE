import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/presentation/screens/auth/email_verification_pending_screen.dart';

void main() {
  testWidgets(
    'EmailVerificationPendingScreen transitions from Welcome to Cek Email Kamu and triggers resend & continue',
    (WidgetTester tester) async {
      bool continued = false;
      String? resentEmail;

      await tester.pumpWidget(
        MaterialApp(
          home: EmailVerificationPendingScreen(
            name: 'Rani',
            email: 'rani@soju.test',
            onContinue: () => continued = true,
            onResend: (String email) async {
              resentEmail = email;
              return 'Tautan verifikasi baru telah dikirim.';
            },
          ),
        ),
      );

      // Step 1: Welcome screen
      expect(find.textContaining('Halo Rani', findRichText: true), findsOneWidget);
      expect(
        find.textContaining('Selamat Datang di SOJU FnB', findRichText: true),
        findsOneWidget,
      );
      expect(find.byKey(const Key('email_welcome_continue_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('email_welcome_continue_button')));
      await tester.pumpAndSettle();

      // Step 2: Check email screen
      expect(find.text('Cek Email Kamu'), findsOneWidget);
      expect(
        find.textContaining('rani@soju.test', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('email_check_resend_button')));
      await tester.pumpAndSettle();
      expect(resentEmail, 'rani@soju.test');
      expect(find.text('Tautan verifikasi baru telah dikirim.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('email_check_continue_button')));
      await tester.pump();
      expect(continued, isTrue);
    },
  );
}
