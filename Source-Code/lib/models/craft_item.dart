import '../core/constants/craft_constants.dart';

class CraftItem {
  const CraftItem({
    this.id,
    required this.name,
    required this.categoryId,
    required this.quantity,
    required this.unit,
    required this.condition,
    this.location = '',
    this.source = '',
    this.estimatedValue = 0,
    this.minThreshold = 1,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final int categoryId;
  final double quantity;
  final String unit;
  final CraftCondition condition;
  final String location;
  final String source;
  final double estimatedValue;
  final double minThreshold;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLowStock => quantity <= minThreshold;
  bool get isOutOfStock => quantity <= 0;
  double get totalValue => quantity * estimatedValue;

  CraftItem copyWith({
    int? id,
    String? name,
    int? categoryId,
    double? quantity,
    String? unit,
    CraftCondition? condition,
    String? location,
    String? source,
    double? estimatedValue,
    double? minThreshold,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CraftItem(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      condition: condition ?? this.condition,
      location: location ?? this.location,
      source: source ?? this.source,
      estimatedValue: estimatedValue ?? this.estimatedValue,
      minThreshold: minThreshold ?? this.minThreshold,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category_id': categoryId,
      'quantity': quantity,
      'unit': unit,
      'condition': condition.dbValue,
      'location': location,
      'source': source,
      'estimated_value': estimatedValue,
      'min_threshold': minThreshold,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CraftItem.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return CraftItem(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      categoryId: (map['category_id'] as num).toInt(),
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String? ?? 'pcs',
      condition: CraftCondition.fromDb(map['condition'] as String? ?? 'good'),
      location: map['location'] as String? ?? '',
      source: map['source'] as String? ?? '',
      estimatedValue: (map['estimated_value'] as num?)?.toDouble() ?? 0,
      minThreshold: (map['min_threshold'] as num?)?.toDouble() ?? 1,
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
