import '../core/constants/craft_constants.dart';

class UsageLog {
  const UsageLog({
    this.id,
    this.craftItemId,
    required this.itemName,
    this.projectId,
    this.projectTitle,
    required this.action,
    required this.quantityDelta,
    required this.unit,
    this.note = '',
    required this.createdAt,
  });

  final int? id;
  final int? craftItemId;
  final String itemName;
  final int? projectId;
  final String? projectTitle;
  final UsageAction action;
  final double quantityDelta;
  final String unit;
  final String note;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'craft_item_id': craftItemId,
      'item_name': itemName,
      'project_id': projectId,
      'project_title': projectTitle,
      'action': action.dbValue,
      'quantity_delta': quantityDelta,
      'unit': unit,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory UsageLog.fromMap(Map<String, Object?> map) {
    return UsageLog(
      id: (map['id'] as num?)?.toInt(),
      craftItemId: (map['craft_item_id'] as num?)?.toInt(),
      itemName: map['item_name'] as String? ?? 'Unknown item',
      projectId: (map['project_id'] as num?)?.toInt(),
      projectTitle: map['project_title'] as String?,
      action: UsageAction.fromDb(map['action'] as String? ?? 'adjusted'),
      quantityDelta: (map['quantity_delta'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String? ?? 'pcs',
      note: map['note'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
