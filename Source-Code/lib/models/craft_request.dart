import 'package:material_ui/material_ui.dart';

enum RequestStatus {
  pending('pending', 'Pending', Color(0xFFF59E0B), Icons.schedule),
  approved('approved', 'Approved', Color(0xFF60A5FA), Icons.thumb_up_outlined),
  fulfilled('fulfilled', 'Fulfilled', Color(0xFF34D399), Icons.check_circle_outline),
  rejected('rejected', 'Rejected', Color(0xFFF87171), Icons.cancel_outlined);

  const RequestStatus(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static RequestStatus fromDb(String value) {
    return RequestStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => RequestStatus.pending,
    );
  }
}

class CraftRequest {
  const CraftRequest({
    this.id,
    required this.craftItemId,
    required this.itemName,
    required this.unit,
    required this.quantityRequested,
    required this.customerId,
    required this.customerName,
    this.assignedAgentId,
    this.assignedAgentName,
    this.status = RequestStatus.pending,
    this.documentsVerified = false,
    this.missingDocs = '',
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int craftItemId;
  final String itemName;
  final String unit;
  final double quantityRequested;
  final String customerId;
  final String customerName;
  final String? assignedAgentId;
  final String? assignedAgentName;
  final RequestStatus status;
  final bool documentsVerified;
  final String missingDocs;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  CraftRequest copyWith({
    int? id,
    int? craftItemId,
    String? itemName,
    String? unit,
    double? quantityRequested,
    String? customerId,
    String? customerName,
    String? assignedAgentId,
    String? assignedAgentName,
    RequestStatus? status,
    bool? documentsVerified,
    String? missingDocs,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CraftRequest(
      id: id ?? this.id,
      craftItemId: craftItemId ?? this.craftItemId,
      itemName: itemName ?? this.itemName,
      unit: unit ?? this.unit,
      quantityRequested: quantityRequested ?? this.quantityRequested,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      assignedAgentId: assignedAgentId ?? this.assignedAgentId,
      assignedAgentName: assignedAgentName ?? this.assignedAgentName,
      status: status ?? this.status,
      documentsVerified: documentsVerified ?? this.documentsVerified,
      missingDocs: missingDocs ?? this.missingDocs,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'craft_item_id': craftItemId,
      'item_name': itemName,
      'unit': unit,
      'quantity_requested': quantityRequested,
      'customer_id': customerId,
      'customer_name': customerName,
      'assigned_agent_id': assignedAgentId,
      'assigned_agent_name': assignedAgentName,
      'status': status.dbValue,
      'documents_verified': documentsVerified ? 1 : 0,
      'missing_docs': missingDocs,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CraftRequest.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return CraftRequest(
      id: (map['id'] as num?)?.toInt(),
      craftItemId: (map['craft_item_id'] as num).toInt(),
      itemName: map['item_name'] as String? ?? 'Unknown item',
      unit: map['unit'] as String? ?? 'pcs',
      quantityRequested: (map['quantity_requested'] as num?)?.toDouble() ?? 1,
      customerId: map['customer_id'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? 'Customer',
      assignedAgentId: map['assigned_agent_id'] as String?,
      assignedAgentName: map['assigned_agent_name'] as String?,
      status: RequestStatus.fromDb(map['status'] as String? ?? 'pending'),
      documentsVerified: ((map['documents_verified'] as num?)?.toInt() ?? 0) == 1,
      missingDocs: map['missing_docs'] as String? ?? '',
      note: map['note'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
