class CraftCategory {
  const CraftCategory({
    this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
  });

  final int? id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;

  CraftCategory copyWith({
    int? id,
    String? name,
    String? iconKey,
    int? colorValue,
    bool? isDefault,
  }) {
    return CraftCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'icon_key': iconKey,
      'color_value': colorValue,
      'is_default': isDefault ? 1 : 0,
    };
  }

  factory CraftCategory.fromMap(Map<String, Object?> map) {
    return CraftCategory(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      iconKey: map['icon_key'] as String? ?? 'box',
      colorValue: (map['color_value'] as num?)?.toInt() ?? 0xFFB85D3B,
      isDefault: ((map['is_default'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}
