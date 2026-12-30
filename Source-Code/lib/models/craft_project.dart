import '../core/constants/craft_constants.dart';

class CraftProject {
  const CraftProject({
    this.id,
    required this.title,
    this.description = '',
    this.status = ProjectStatus.planned,
    this.dueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String description;
  final ProjectStatus status;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  CraftProject copyWith({
    int? id,
    String? title,
    String? description,
    ProjectStatus? status,
    DateTime? dueDate,
    bool clearDueDate = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CraftProject(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'status': status.dbValue,
      'due_date': dueDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CraftProject.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    final dueRaw = map['due_date'] as String?;
    return CraftProject(
      id: (map['id'] as num?)?.toInt(),
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      status: ProjectStatus.fromDb(map['status'] as String? ?? 'planned'),
      dueDate: dueRaw != null && dueRaw.isNotEmpty ? DateTime.tryParse(dueRaw) : null,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
