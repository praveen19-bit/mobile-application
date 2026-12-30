import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../models/craft_item.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/condition_badge.dart';
import '../widgets/empty_state.dart';
import 'add_edit_item_screen.dart';
import 'item_detail_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFilterSheet(CraftProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final live = context.watch<CraftProvider>();
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Filter inventory',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.clearInventoryFilters();
                          setSheetState(() {});
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Condition',
                    style: Theme.of(ctx).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Any'),
                        selected: live.selectedCondition == null,
                        onSelected: (_) => provider.setConditionFilter(null),
                      ),
                      ...CraftCondition.values.map(
                        (c) => FilterChip(
                          label: Text(c.label),
                          selected: live.selectedCondition == c,
                          onSelected: (selected) {
                            provider.setConditionFilter(selected ? c : null);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Low stock items only'),
                    subtitle: const Text('Show items at or below minimum threshold'),
                    value: live.lowStockOnly,
                    onChanged: provider.setLowStockOnly,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final items = provider.filteredItems;
    final scheme = Theme.of(context).colorScheme;

    if (_searchController.text != provider.searchQuery &&
        provider.searchQuery.isEmpty) {
      _searchController.clear();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          PopupMenuButton<InventorySort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: provider.sort,
            onSelected: provider.setSort,
            itemBuilder: (ctx) => InventorySort.values
                .map(
                  (s) => PopupMenuItem(
                    value: s,
                    child: Row(
                      children: [
                        if (provider.sort == s)
                          Icon(Icons.check, size: 18, color: scheme.primary)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(s.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          IconButton(
            tooltip: 'Filters',
            onPressed: () => _openFilterSheet(provider),
            icon: Badge(
              isLabelVisible:
                  provider.selectedCondition != null || provider.lowStockOnly,
              child: const Icon(Icons.tune),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AddEditItemScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: provider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search supplies, location, source…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected:
                        provider.selectedCategoryId == null && !provider.lowStockOnly,
                    onSelected: (_) {
                      provider.setCategoryFilter(null);
                      provider.setLowStockOnly(false);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: const Icon(Icons.warning_amber_rounded, size: 16),
                    label: const Text('Low stock'),
                    selected: provider.lowStockOnly,
                    onSelected: provider.setLowStockOnly,
                  ),
                ),
                ...provider.categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.name),
                      selected: provider.selectedCategoryId == cat.id,
                      onSelected: (selected) {
                        provider.setCategoryFilter(selected ? cat.id : null);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: provider.hasActiveInventoryFilters
                        ? 'No matching craft items'
                        : 'Your studio stash is empty',
                    message: provider.hasActiveInventoryFilters
                        ? 'Try clearing your search or filters to see everything.'
                        : 'Add leftover fabric, yarn, beads, paint, or tools to start tracking.',
                    actionLabel: provider.hasActiveInventoryFilters
                        ? 'Clear filters'
                        : 'Add first item',
                    onAction: () {
                      if (provider.hasActiveInventoryFilters) {
                        _searchController.clear();
                        provider.clearInventoryFilters();
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddEditItemScreen(),
                          ),
                        );
                      }
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) => _CraftItemCard(item: items[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CraftItemCard extends StatelessWidget {
  const _CraftItemCard({required this.item});

  final CraftItem item;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CraftProvider>();
    final category = provider.categoryById(item.categoryId);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemDetailScreen(itemId: item.id!),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryIconAvatar(category: category, size: 46, iconSize: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (item.isLowStock)
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: Color(0xFFC58B2A),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConditionBadge(condition: item.condition),
                        if (item.location.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                item.location,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          '${Formatters.quantity(item.quantity)} ${item.unit}',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: item.isLowStock
                                ? const Color(0xFFB27418)
                                : scheme.onSurface,
                          ),
                        ),
                        if (item.estimatedValue > 0) ...[
                          Text(
                            '  ·  ${Formatters.currency(item.totalValue)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const Spacer(),
                        _StepperButton(
                          icon: Icons.remove,
                          tooltip: 'Use 1',
                          onPressed: item.quantity <= 0
                              ? null
                              : () => provider.adjustItemQuantity(
                                    itemId: item.id!,
                                    delta: -1,
                                    action: UsageAction.used,
                                    note: 'Quick decrement',
                                  ),
                        ),
                        const SizedBox(width: 6),
                        _StepperButton(
                          icon: Icons.add,
                          tooltip: 'Restock 1',
                          onPressed: () => provider.adjustItemQuantity(
                            itemId: item.id!,
                            delta: 1,
                            action: UsageAction.restocked,
                            note: 'Quick restock',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton.outlined(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        minimumSize: const Size(34, 34),
        maximumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      icon: Icon(icon, size: 17),
    );
  }
}
