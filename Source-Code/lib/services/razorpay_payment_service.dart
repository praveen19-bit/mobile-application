import 'dart:math';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/formatters.dart';
import '../models/payment_transaction.dart';

/// Pluggable Razorpay payment & refund gateway contract.
///
/// SECURITY: Never embed your Razorpay `key_secret` in client Flutter code.
/// In production, `createOrder`, signature verification (HMAC-SHA256), and
/// `issueRefund` must execute on your backend server, while checkout opens
/// the native `razorpay_flutter` sheet using only your public `key_id`.
abstract class RazorpayGateway {
  bool get isTestMode;

  Future<PaymentTransaction> processPayment({
    int? transferCaseId,
    required String applicationId,
    required String customerName,
    required String serviceLabel,
    required double amountInr,
    required PaymentMethod method,
  });

  Future<PaymentTransaction> issueRefund({
    required PaymentTransaction transaction,
    required double refundAmountInr,
    required String reason,
  });
}

class TestModeRazorpayGateway implements RazorpayGateway {
  TestModeRazorpayGateway();

  final Random _rng = Random.secure();

  @override
  bool get isTestMode => true;

  String _randHex(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(length, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  @override
  Future<PaymentTransaction> processPayment({
    int? transferCaseId,
    required String applicationId,
    required String customerName,
    required String serviceLabel,
    required double amountInr,
    required PaymentMethod method,
  }) async {
    if (amountInr <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }
    final now = DateTime.now();
    final rcptNum = _rng.nextInt(90000) + 10000;
    return PaymentTransaction(
      orderId: 'order_${_randHex(14)}',
      paymentId: 'pay_${_randHex(14)}',
      receiptNumber: 'RCPT-${now.year}-$rcptNum',
      transferCaseId: transferCaseId,
      applicationId: applicationId,
      customerName: customerName,
      serviceLabel: serviceLabel,
      amountInr: amountInr,
      method: method,
      status: PaymentStatus.paid,
      isTestMode: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<PaymentTransaction> issueRefund({
    required PaymentTransaction transaction,
    required double refundAmountInr,
    required String reason,
  }) async {
    if (!transaction.canRefund) {
      throw StateError('This transaction is not eligible for a refund.');
    }
    if (refundAmountInr <= 0 ||
        refundAmountInr > transaction.refundableAmount + 0.001) {
      throw ArgumentError(
        'Refund must be between ₹1 and ${PaymentTransaction.formatInr(transaction.refundableAmount)}.',
      );
    }
    final newRefunded = transaction.refundedAmountInr + refundAmountInr;
    final isFull = newRefunded >= transaction.amountInr - 0.001;
    return transaction.copyWith(
      refundedAmountInr: isFull ? transaction.amountInr : newRefunded,
      status: isFull ? PaymentStatus.refunded : PaymentStatus.partiallyRefunded,
      refundId: 'rfnd_${_randHex(14)}',
      refundReason: reason.trim(),
      updatedAt: DateTime.now(),
    );
  }
}

abstract final class ReceiptPdfGenerator {
  static Future<Uint8List> generateReceipt(PaymentTransaction txn) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'PAYMENT RECEIPT',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.amber800,
                        ),
                      ),
                      pw.Text(
                        'Used Craft Track · Vehicle Transfer Services',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      txn.receiptNumber,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      txn.isTestMode ? 'RAZORPAY TEST MODE' : 'RAZORPAY LIVE',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.grey800, thickness: 1.5),
            pw.SizedBox(height: 14),
            _line('Customer', txn.customerName),
            _line('Service', txn.serviceLabel),
            _line('Application ID', txn.applicationId),
            _line('Date', Formatters.shortDate(txn.createdAt)),
            _line('Payment Method', txn.method.label),
            _line('Status', txn.status.label.toUpperCase()),
            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 8),
            _line('Razorpay Order ID', txn.orderId),
            _line('Razorpay Payment ID', txn.paymentId),
            if (txn.refundId.isNotEmpty) _line('Refund ID', txn.refundId),
            if (txn.refundReason.isNotEmpty)
              _line('Refund Reason', txn.refundReason),
            pw.SizedBox(height: 14),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey400),
              ),
              child: pw.Column(
                children: [
                  _line('Amount Paid', 'INR ${txn.amountInr.toStringAsFixed(2)}'),
                  if (txn.refundedAmountInr > 0)
                    _line(
                      'Refunded',
                      '- INR ${txn.refundedAmountInr.toStringAsFixed(2)}',
                    ),
                  pw.Divider(color: PdfColors.grey500),
                  _line(
                    'Net Retained',
                    'INR ${txn.refundableAmount.toStringAsFixed(2)}',
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey400),
            pw.Text(
              'Computer-generated receipt. Verify production settlement against your Razorpay Dashboard.',
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _line(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 150,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
