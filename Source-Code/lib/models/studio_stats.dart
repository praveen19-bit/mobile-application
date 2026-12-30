import 'category_model.dart';

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.itemCount,
    required this.totalValue,
  });

  final CraftCategory category;
  final int itemCount;
  final double totalValue;
}

class StudioStats {
  const StudioStats({
    required this.totalItems,
    required this.totalUnits,
    required this.totalValue,
    required this.lowStockCount,
    required this.activeProjectCount,
    required this.completedProjectCount,
    required this.breakdown,
  });

  final int totalItems;
  final double totalUnits;
  final double totalValue;
  final int lowStockCount;
  final int activeProjectCount;
  final int completedProjectCount;
  final List<CategoryBreakdown> breakdown;
}
