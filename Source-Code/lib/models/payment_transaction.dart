import 'package:material_ui/material_ui.dart';

enum PaymentStatus {
  paid('paid', 'Paid', Color(0xFF34D399), Icons.check_circle_outline),
  pending('pending', 'Pending', Color(0xFFF59E0B), Icons.schedule),
  failed('failed', 'Failed', Color(0xFFF87171), Icons.error_outline),
  partiallyRefunded(
    'partially_refunded',
    'Partial Refund',
    Color(0xFF60A5FA),
    Icons.replay_outlined,
  ),
  refunded('refunded', 'Refunded', Color(0xFFA78BFA), Icons.undo);

  const PaymentStatus(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static PaymentStatus fromDb(String value) {
    return PaymentStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => PaymentStatus.pending,
    );
  }
}

enum PaymentMethod {
  upi('upi', 'UPI', Icons.qr_code_2_outlined),
  card('card', 'Card', Icons.credit_card_outlined),
  netbanking('netbanking', 'NetBanking', Icons.account_balance_outlined),
  wallet('wallet', 'Wallet', Icons.account_balance_wallet_outlined);

  const PaymentMethod(this.dbValue, this.label, this.icon);

  final String dbValue;
  final String label;
  final IconData icon;

  static PaymentMethod fromDb(String value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.dbValue == value,
      orElse: () => PaymentMethod.upi,
    );
  }
}

class PaymentTransaction {
  const PaymentTransaction({
    this.id,
    required this.orderId,
    required this.paymentId,
    required this.receiptNumber,
    this.transferCaseId,
    required this.applicationId,
    required this.customerName,
    required this.serviceLabel,
    required this.amountInr,
    this.refundedAmountInr = 0,
    this.currency = 'INR',
    this.method = PaymentMethod.upi,
    this.status = PaymentStatus.paid,
    this.refundId = '',
    this.refundReason = '',
    this.isTestMode = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String orderId;
  final String paymentId;
  final String receiptNumber;
  final int? transferCaseId;
  final String applicationId;
  final String customerName;
  final String serviceLabel;
  final double amountInr;
  final double refundedAmountInr;
  final String currency;
  final PaymentMethod method;
  final PaymentStatus status;
  final String refundId;
  final String refundReason;
  final bool isTestMode;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get refundableAmount {
    final rem = amountInr - refundedAmountInr;
    return rem < 0 ? 0 : rem;
  }

  bool get canRefund =>
      (status == PaymentStatus.paid ||
          status == PaymentStatus.partiallyRefunded) &&
      refundableAmount > 0;

  String get formattedAmount => formatInr(amountInr);
  String get formattedRefunded => formatInr(refundedAmountInr);

  static String formatInr(double value) {
    return '₹${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}';
  }

  PaymentTransaction copyWith({
    int? id,
    String? orderId,
    String? paymentId,
    String? receiptNumber,
    int? transferCaseId,
    String? applicationId,
    String? customerName,
    String? serviceLabel,
    double? amountInr,
    double? refundedAmountInr,
    String? currency,
    PaymentMethod? method,
    PaymentStatus? status,
    String? refundId,
    String? refundReason,
    bool? isTestMode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentTransaction(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      paymentId: paymentId ?? this.paymentId,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      transferCaseId: transferCaseId ?? this.transferCaseId,
      applicationId: applicationId ?? this.applicationId,
      customerName: customerName ?? this.customerName,
      serviceLabel: serviceLabel ?? this.serviceLabel,
      amountInr: amountInr ?? this.amountInr,
      refundedAmountInr: refundedAmountInr ?? this.refundedAmountInr,
      currency: currency ?? this.currency,
      method: method ?? this.method,
      status: status ?? this.status,
      refundId: refundId ?? this.refundId,
      refundReason: refundReason ?? this.refundReason,
      isTestMode: isTestMode ?? this.isTestMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'order_id': orderId,
        'payment_id': paymentId,
        'receipt_number': receiptNumber,
        'transfer_case_id': transferCaseId,
        'application_id': applicationId,
        'customer_name': customerName,
        'service_label': serviceLabel,
        'amount_inr': amountInr,
        'refunded_amount_inr': refundedAmountInr,
        'currency': currency,
        'method': method.dbValue,
        'status': status.dbValue,
        'refund_id': refundId,
        'refund_reason': refundReason,
        'is_test_mode': isTestMode ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory PaymentTransaction.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return PaymentTransaction(
      id: (map['id'] as num?)?.toInt(),
      orderId: map['order_id'] as String? ?? '',
      paymentId: map['payment_id'] as String? ?? '',
      receiptNumber: map['receipt_number'] as String? ?? '',
      transferCaseId: (map['transfer_case_id'] as num?)?.toInt(),
      applicationId: map['application_id'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? '',
      serviceLabel: map['service_label'] as String? ?? '',
      amountInr: (map['amount_inr'] as num?)?.toDouble() ?? 0,
      refundedAmountInr: (map['refunded_amount_inr'] as num?)?.toDouble() ?? 0,
      currency: map['currency'] as String? ?? 'INR',
      method: PaymentMethod.fromDb(map['method'] as String? ?? 'upi'),
      status: PaymentStatus.fromDb(map['status'] as String? ?? 'pending'),
      refundId: map['refund_id'] as String? ?? '',
      refundReason: map['refund_reason'] as String? ?? '',
      isTestMode: ((map['is_test_mode'] as num?)?.toInt() ?? 1) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
