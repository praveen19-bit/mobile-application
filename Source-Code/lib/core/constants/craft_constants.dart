import 'package:material_ui/material_ui.dart';

enum CraftCondition {
  brandNew('new', 'New', Color(0xFF2E7D5B)),
  likeNew('like_new', 'Like New', Color(0xFF1E7484)),
  good('good', 'Good', Color(0xFFB27418)),
  fair('fair', 'Fair', Color(0xFFC25934)),
  leftover('leftover', 'Leftover', Color(0xFF6B5B7B));

  const CraftCondition(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  static CraftCondition fromDb(String value) {
    return CraftCondition.values.firstWhere(
      (c) => c.dbValue == value,
      orElse: () => CraftCondition.good,
    );
  }
}

enum ProjectStatus {
  planned('planned', 'Planned', Color(0xFF5F6E82)),
  inProgress('in_progress', 'In Progress', Color(0xFFC58B2A)),
  completed('completed', 'Completed', Color(0xFF2E7D5B));

  const ProjectStatus(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  static ProjectStatus fromDb(String value) {
    return ProjectStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => ProjectStatus.planned,
    );
  }
}

enum UsageAction {
  added('added', 'Added', Color(0xFF2E7D5B), Icons.add_circle_outline),
  used('used', 'Used', Color(0xFFB85D3B), Icons.remove_circle_outline),
  restocked('restocked', 'Restocked', Color(0xFF1E7484), Icons.inventory_2_outlined),
  adjusted('adjusted', 'Adjusted', Color(0xFFB27418), Icons.tune),
  deleted('deleted', 'Removed', Color(0xFF8C4141), Icons.delete_outline);

  const UsageAction(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static UsageAction fromDb(String value) {
    return UsageAction.values.firstWhere(
      (a) => a.dbValue == value,
      orElse: () => UsageAction.adjusted,
    );
  }
}

enum InventorySort {
  updatedDesc('Recently updated'),
  nameAsc('Name (A–Z)'),
  quantityAsc('Lowest stock'),
  valueDesc('Highest value');

  const InventorySort(this.label);
  final String label;
}

abstract final class CraftConstants {
  static const List<String> commonUnits = [
    'pcs',
    'skeins',
    'm',
    'cm',
    'sheets',
    'rolls',
    'g',
    'kg',
    'bottles',
    'jars',
    'packs',
    'spools',
    'yards',
  ];

  static const Map<String, IconData> categoryIcons = {
    'fabric': Icons.checkroom_outlined,
    'yarn': Icons.gesture_outlined,
    'paper': Icons.description_outlined,
    'beads': Icons.auto_awesome_outlined,
    'wood': Icons.handyman_outlined,
    'paint': Icons.palette_outlined,
    'recycle': Icons.recycling_outlined,
    'scissors': Icons.content_cut_outlined,
    'glue': Icons.water_drop_outlined,
    'box': Icons.inventory_2_outlined,
  };

  static const List<int> categoryColors = [
    0xFFB85D3B, // Terracotta
    0xFF4E6E58, // Sage
    0xFFC58B2A, // Ochre
    0xFF1E7484, // Teal
    0xFF6B5B7B, // Plum
    0xFF8A5A44, // Walnut
    0xFF3E6990, // Denim
    0xFF9C4A5E, // Rose Clay
  ];

  static IconData iconForKey(String key) {
    return categoryIcons[key] ?? Icons.category_outlined;
  }
}
