import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soju_fe/domain/entities/customer_order_entity.dart';
import 'package:soju_fe/presentation/screens/customer/customer_payment_verification_screen.dart';

void main() {
  CustomerOrder buildOrder({required CustomerPaymentStatus paymentStatus}) {
    return CustomerOrder(
      id: 77,
      code: 'PSN-SIM-77',
      customerId: 1,
      recipientName: 'Siti Aminah',
      recipientEmail: 'siti@soju.test',
      recipientPhone: '081234567890',
      recipientAddress: 'Jl. Melati No. 10, Malang',
      total: 76000,
      status: CustomerOrderStatus.menungguKonfirmasi,
      paymentStatus: paymentStatus,
      paymentMethod: paymentStatus == CustomerPaymentStatus.paid ? 'qris' : null,
      midtransOrderId: 'PSN-SIM-77',
      snapToken: 'snap-token-77',
      snapRedirectUrl: 'https://app.sandbox.midtrans.com/snap/v4/redirection/77',
      paymentExpiredAt: DateTime.now().add(const Duration(minutes: 15)),
      paidAt: paymentStatus == CustomerPaymentStatus.paid ? DateTime.now() : null,
      createdAt: DateTime.now(),
      items: const <CustomerOrderItem>[
        CustomerOrderItem(
          id: 1,
          orderId: 77,
          productId: 10,
          productName: 'Dimsum Ayam',
          variant: 'Original',
          unit: 'Pack',
          price: 38000,
          quantity: 2,
          subtotal: 76000,
        ),
      ],
    );
  }

  testWidgets(
      'stays on Menunggu Verifikasi Pembayaran until Midtrans Simulator verifies PAID',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    bool simulatorPaid = false;
    bool viewedOrders = false;

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerPaymentVerificationScreen(
          initialOrder: buildOrder(paymentStatus: CustomerPaymentStatus.pending),
          enableAutoPoll: false,
          syncPayment: (int orderId, {bool silent = false}) async {
            return buildOrder(
              paymentStatus: simulatorPaid
                  ? CustomerPaymentStatus.paid
                  : CustomerPaymentStatus.pending,
            );
          },
          onViewOrders: () => viewedOrders = true,
        ),
      ),
    );
    await tester.pump();

    // 1. Awalnya wajib menunggu verifikasi, BUKAN Pembayaran Berhasil, dan tanpa tombol Simulator Sandbox
    expect(find.text('Menunggu Verifikasi Pembayaran'), findsOneWidget);
    expect(find.byKey(const Key('payment_open_midtrans')), findsOneWidget);
    expect(find.byKey(const Key('payment_open_simulator')), findsNothing);
    expect(find.textContaining('Simulator'), findsNothing);
    expect(find.byKey(const Key('payment_success_title')), findsNothing);

    // 2. Cek sebelum dibayar di Simulator -> tetap menunggu verifikasi
    await tester.ensureVisible(find.byKey(const Key('payment_check_status')));
    await tester.tap(find.byKey(const Key('payment_check_status')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Menunggu Verifikasi Pembayaran'), findsOneWidget);
    expect(find.byKey(const Key('payment_success_title')), findsNothing);

    // 3. Setelah dibayar di Midtrans Simulator -> barulah tampil Pembayaran Berhasil + Struk Digital
    simulatorPaid = true;
    await tester.ensureVisible(find.byKey(const Key('payment_check_status')));
    await tester.tap(find.byKey(const Key('payment_check_status')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('payment_success_title')), findsOneWidget);
    expect(find.text('STRUK DIGITAL SOJU FnB'), findsOneWidget);
    expect(find.text('LUNAS (QRIS)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('payment_success_view_orders')));
    await tester.tap(find.byKey(const Key('payment_success_view_orders')));
    await tester.pumpAndSettle();
    expect(viewedOrders, isTrue);
  });
}
