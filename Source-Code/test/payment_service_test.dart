import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/payment_transaction.dart';
import 'package:used_craft_track/services/razorpay_payment_service.dart';

void main() {
  test('processes test payment, partial refund, and full refund cap', () async {
    final gateway = TestModeRazorpayGateway();
    final paid = await gateway.processPayment(
      applicationId: 'UCT-2026-10001',
      customerName: 'Maya Patel',
      serviceLabel: 'Ownership Transfer',
      amountInr: 2000,
      method: PaymentMethod.upi,
    );
    expect(paid.status, PaymentStatus.paid);
    expect(paid.orderId, startsWith('order_'));
    expect(paid.paymentId, startsWith('pay_'));

    final partial = await gateway.issueRefund(
      transaction: paid,
      refundAmountInr: 500,
      reason: 'Courier waived',
    );
    expect(partial.status, PaymentStatus.partiallyRefunded);
    expect(partial.refundableAmount, 1500);

    expect(
      () => gateway.issueRefund(
        transaction: partial,
        refundAmountInr: 1800,
        reason: 'Too much',
      ),
      throwsA(isA<ArgumentError>()),
    );

    final full = await gateway.issueRefund(
      transaction: partial,
      refundAmountInr: 1500,
      reason: 'Cancelled',
    );
    expect(full.status, PaymentStatus.refunded);
    expect(full.canRefund, isFalse);
  });

  test('generates valid payment receipt PDF bytes', () async {
    final gateway = TestModeRazorpayGateway();
    final paid = await gateway.processPayment(
      applicationId: 'UCT-2026-10002',
      customerName: 'Rohan Mehta',
      serviceLabel: 'RTO Filing',
      amountInr: 1200,
      method: PaymentMethod.card,
    );
    final bytes = await ReceiptPdfGenerator.generateReceipt(paid);
    expect(bytes.length, greaterThan(500));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}
