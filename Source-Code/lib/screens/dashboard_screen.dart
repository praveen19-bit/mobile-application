import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/quantity_sheet.dart';
import '../widgets/stat_card.dart';
import 'add_edit_item_screen.dart';
import 'add_edit_project_screen.dart';
import 'item_detail_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenInventory,
    required this.onOpenProjects,
    required this.onOpenActivity,
  });

  final VoidCallback onOpenInventory;
  final VoidCallback onOpenProjects;
  final VoidCallback onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final stats = provider.stats;
    final lowItems = provider.lowStockItems;
    final recentLogs = provider.usageLogs.take(4).toList();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Used Craft Track'),
            Text(
              'Studio inventory & upcycling log',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings & Categories',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Hero summary card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, scheme.tertiary, 0.45)!,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'OFFLINE STUDIO STASH',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.auto_awesome, color: Colors.white70, size: 18),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  Formatters.currency(stats.totalValue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Estimated value across ${stats.totalItems} craft items (${Formatters.quantity(stats.totalUnits)} total units)',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddEditItemScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: scheme.primary,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add item'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddEditProjectScreen(),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                      ),
                      icon: const Icon(Icons.work_outline, size: 18),
                      label: const Text('New project'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // KPI grid
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Stash items',
                  value: '${stats.totalItems}',
                  icon: Icons.inventory_2_outlined,
                  accent: scheme.primary,
                  onTap: onOpenInventory,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Low stock',
                  value: '${stats.lowStockCount}',
                  icon: Icons.warning_amber_rounded,
                  accent: stats.lowStockCount > 0
                      ? const Color(0xFFC58B2A)
                      : scheme.secondary,
                  onTap: () {
                    provider.setLowStockOnly(true);
                    onOpenInventory();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Active projects',
                  value: '${stats.activeProjectCount}',
                  icon: Icons.construction_outlined,
                  accent: scheme.secondary,
                  onTap: onOpenProjects,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Completed',
                  value: '${stats.completedProjectCount}',
                  icon: Icons.check_circle_outline,
                  accent: const Color(0xFF2E7D5B),
                  onTap: onOpenProjects,
                ),
              ),
            ],
          ),

          // Low stock alerts
          if (lowItems.isNotEmpty) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  'Low stock alerts',
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC58B2A).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${lowItems.length}',
                    style: const TextStyle(
                      color: Color(0xFFB27418),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    provider.setLowStockOnly(true);
                    onOpenInventory();
                  },
                  child: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...lowItems.take(3).map((item) {
              final cat = provider.categoryById(item.categoryId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ItemDetailScreen(itemId: item.id!),
                        ),
                      );
                    },
                    leading: CategoryIconAvatar(category: cat, size: 42, iconSize: 20),
                    title: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${Formatters.quantity(item.quantity)} ${item.unit} left · min ${Formatters.quantity(item.minThreshold)}',
                      style: const TextStyle(color: Color(0xFFB27418), fontWeight: FontWeight.w600),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final res = await showQuantitySheet(
                          context,
                          item: item,
                          initialAction: UsageAction.restocked,
                        );
                        if (res == null || !context.mounted) return;
                        await provider.adjustItemQuantity(
                          itemId: item.id!,
                          delta: res.delta,
                          action: res.action,
                          note: res.note,
                        );
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 36),
                      ),
                      child: const Text('Restock'),
                    ),
                  ),
                ),
              );
            }),
          ],

          // Category breakdown
          if (stats.breakdown.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Stash by category',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: stats.breakdown.map((entry) {
                    final ratio = stats.totalItems > 0
                        ? entry.itemCount / stats.totalItems
                        : 0.0;
                    final color = Color(entry.category.colorValue);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          provider.setCategoryFilter(entry.category.id);
                          provider.setLowStockOnly(false);
                          onOpenInventory();
                        },
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  CraftConstants.iconForKey(entry.category.iconKey),
                                  size: 16,
                                  color: color,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    entry.category.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  '${entry.itemCount} · ${Formatters.currency(entry.totalValue)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 7,
                                backgroundColor: color.withValues(alpha: 0.14),
                                valueColor: AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],

          // Recent activity
          const SizedBox(height: 22),
          Row(
            children: [
              Text(
                'Recent activity',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              TextButton(
                onPressed: onOpenActivity,
                child: const Text('See ledger'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (recentLogs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No stock movements logged yet. Add or use a craft item to build your history.',
                  style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < recentLogs.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 64),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: recentLogs[i].action.color.withValues(alpha: 0.14),
                        child: Icon(
                          recentLogs[i].action.icon,
                          color: recentLogs[i].action.color,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        recentLogs[i].itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${recentLogs[i].action.label} · ${Formatters.relativeTime(recentLogs[i].createdAt)}',
                        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      trailing: Text(
                        Formatters.signedQuantity(
                          recentLogs[i].quantityDelta,
                          recentLogs[i].unit,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: recentLogs[i].quantityDelta >= 0
                              ? const Color(0xFF2E7D5B)
                              : scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
