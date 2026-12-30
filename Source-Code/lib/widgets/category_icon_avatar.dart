import 'package:material_ui/material_ui.dart';

import '../core/constants/craft_constants.dart';
import '../models/category_model.dart';

class CategoryIconAvatar extends StatelessWidget {
  const CategoryIconAvatar({
    super.key,
    required this.category,
    this.size = 44,
    this.iconSize = 22,
  });

  final CraftCategory? category;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final color = category != null
        ? Color(category!.colorValue)
        : Theme.of(context).colorScheme.primary;
    final icon = CraftConstants.iconForKey(category?.iconKey ?? 'box');

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}
