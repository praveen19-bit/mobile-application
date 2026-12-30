class ProjectMaterial {
  const ProjectMaterial({
    this.id,
    required this.projectId,
    required this.craftItemId,
    required this.quantityUsed,
    this.notes = '',
    required this.addedAt,
  });

  final int? id;
  final int projectId;
  final int craftItemId;
  final double quantityUsed;
  final String notes;
  final DateTime addedAt;

  ProjectMaterial copyWith({
    int? id,
    int? projectId,
    int? craftItemId,
    double? quantityUsed,
    String? notes,
    DateTime? addedAt,
  }) {
    return ProjectMaterial(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      craftItemId: craftItemId ?? this.craftItemId,
      quantityUsed: quantityUsed ?? this.quantityUsed,
      notes: notes ?? this.notes,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'project_id': projectId,
      'craft_item_id': craftItemId,
      'quantity_used': quantityUsed,
      'notes': notes,
      'added_at': addedAt.toIso8601String(),
    };
  }

  factory ProjectMaterial.fromMap(Map<String, Object?> map) {
    return ProjectMaterial(
      id: (map['id'] as num?)?.toInt(),
      projectId: (map['project_id'] as num).toInt(),
      craftItemId: (map['craft_item_id'] as num).toInt(),
      quantityUsed: (map['quantity_used'] as num?)?.toDouble() ?? 0,
      notes: map['notes'] as String? ?? '',
      addedAt: DateTime.tryParse(map['added_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
