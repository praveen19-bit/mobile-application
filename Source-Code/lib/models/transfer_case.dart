import 'dart:math';

import 'package:material_ui/material_ui.dart';

enum TransferType {
  ownership('ownership', 'Ownership Transfer', Icons.swap_horiz_rounded),
  interStateNoc('inter_state_noc', 'Inter-State NOC', Icons.public_outlined),
  hypothecation('hypothecation', 'Hypothecation Removal', Icons.account_balance_outlined),
  duplicateRc('duplicate_rc', 'Duplicate RC', Icons.copy_all_outlined),
  permit('permit', 'Commercial Permit', Icons.local_shipping_outlined);

  const TransferType(this.dbValue, this.label, this.icon);

  final String dbValue;
  final String label;
  final IconData icon;

  static TransferType fromDb(String value) {
    return TransferType.values.firstWhere(
      (t) => t.dbValue == value,
      orElse: () => TransferType.ownership,
    );
  }
}

enum TransferCaseStatus {
  initiated('initiated', 'Initiated', Color(0xFF60A5FA)),
  docsVerified('docs_verified', 'Docs Verified', Color(0xFFF59E0B)),
  rtoSubmitted('rto_submitted', 'RTO Submitted', Color(0xFFA78BFA)),
  completed('completed', 'Completed', Color(0xFF34D399)),
  cancelled('cancelled', 'Cancelled', Color(0xFFF87171));

  const TransferCaseStatus(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  double get progress => switch (this) {
        TransferCaseStatus.initiated => 0.2,
        TransferCaseStatus.docsVerified => 0.5,
        TransferCaseStatus.rtoSubmitted => 0.8,
        TransferCaseStatus.completed => 1.0,
        TransferCaseStatus.cancelled => 0.0,
      };

  static TransferCaseStatus fromDb(String value) {
    return TransferCaseStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => TransferCaseStatus.initiated,
    );
  }
}

class TransferCase {
  const TransferCase({
    this.id,
    required this.applicationId,
    required this.vehicleId,
    required this.vehicleLabel,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.rtoOffice,
    required this.transferType,
    this.status = TransferCaseStatus.initiated,
    this.feeAmount = 0,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String applicationId;
  final int vehicleId;
  final String vehicleLabel;
  final int buyerId;
  final String buyerName;
  final int sellerId;
  final String sellerName;
  final String rtoOffice;
  final TransferType transferType;
  final TransferCaseStatus status;
  final double feeAmount;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  static final Random _rng = Random.secure();

  static String generateApplicationId([DateTime? now]) {
    final year = (now ?? DateTime.now()).year;
    final code = _rng.nextInt(90000) + 10000;
    return 'UCT-$year-$code';
  }

  TransferCase copyWith({
    int? id,
    String? applicationId,
    int? vehicleId,
    String? vehicleLabel,
    int? buyerId,
    String? buyerName,
    int? sellerId,
    String? sellerName,
    String? rtoOffice,
    TransferType? transferType,
    TransferCaseStatus? status,
    double? feeAmount,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransferCase(
      id: id ?? this.id,
      applicationId: applicationId ?? this.applicationId,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleLabel: vehicleLabel ?? this.vehicleLabel,
      buyerId: buyerId ?? this.buyerId,
      buyerName: buyerName ?? this.buyerName,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      rtoOffice: rtoOffice ?? this.rtoOffice,
      transferType: transferType ?? this.transferType,
      status: status ?? this.status,
      feeAmount: feeAmount ?? this.feeAmount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'application_id': applicationId,
      'vehicle_id': vehicleId,
      'vehicle_label': vehicleLabel,
      'buyer_id': buyerId,
      'buyer_name': buyerName,
      'seller_id': sellerId,
      'seller_name': sellerName,
      'rto_office': rtoOffice,
      'transfer_type': transferType.dbValue,
      'status': status.dbValue,
      'fee_amount': feeAmount,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory TransferCase.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return TransferCase(
      id: (map['id'] as num?)?.toInt(),
      applicationId: map['application_id'] as String? ?? '',
      vehicleId: (map['vehicle_id'] as num).toInt(),
      vehicleLabel: map['vehicle_label'] as String? ?? '',
      buyerId: (map['buyer_id'] as num).toInt(),
      buyerName: map['buyer_name'] as String? ?? '',
      sellerId: (map['seller_id'] as num).toInt(),
      sellerName: map['seller_name'] as String? ?? '',
      rtoOffice: map['rto_office'] as String? ?? '',
      transferType: TransferType.fromDb(map['transfer_type'] as String? ?? 'ownership'),
      status: TransferCaseStatus.fromDb(map['status'] as String? ?? 'initiated'),
      feeAmount: (map['fee_amount'] as num?)?.toDouble() ?? 0,
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
