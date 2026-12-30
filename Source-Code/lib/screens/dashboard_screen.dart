import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/craft_route.dart';
import '../core/utils/formatters.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/cockpit_card.dart';
import '../widgets/cockpit_section_header.dart';
import '../widgets/quantity_sheet.dart';
import '../widgets/radial_gauge.dart';
import '../widgets/telemetry_metric.dart';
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

    final healthyCount = (stats.totalItems - stats.lowStockCount).clamp(0, stats.totalItems);
    final healthRatio = stats.totalItems == 0 ? 1.0 : healthyCount / stats.totalItems;
    final healthPct = (healthRatio * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Used Craft Track'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings & Theme',
            onPressed: () => CraftRoute.push<void>(context, const SettingsScreen()),
            icon: const Icon(Icons.tune_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
        children: [
          // Hero automotive instrument cluster
          CockpitCard(
            useGradient: true,
            radius: 24,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'STUDIO TELEMETRY',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: scheme.primary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: scheme.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: scheme.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'OFFLINE READY',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: scheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    RadialGauge(
                      value: healthRatio,
                      label: 'Health',
                      valueText: '$healthPct%',
                      size: 112,
                      strokeWidth: 9,
                      accentColor: healthRatio >= 0.7
                          ? scheme.secondary
                          : scheme.primary,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EST. STASH VALUE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Formatters.currency(stats.totalValue),
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${stats.totalItems} tracked items · ${Formatters.quantity(stats.totalUnits)} total units',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: QuickActionPill(
                        icon: Icons.add,
                        label: 'Add item',
                        isPrimary: true,
                        onTap: () => CraftRoute.push<void>(
                          context,
                          const AddEditItemScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: QuickActionPill(
                        icon: Icons.handyman_outlined,
                        label: 'New project',
                        onTap: () => CraftRoute.push<void>(
                          context,
                          const AddEditProjectScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Telemetry KPI grid
          Row(
            children: [
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Items',
                  value: '${stats.totalItems}',
                  icon: Icons.inventory_2_outlined,
                  accent: scheme.primary,
                  onTap: onOpenInventory,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Low stock',
                  value: '${stats.lowStockCount}',
                  icon: Icons.warning_amber_rounded,
                  accent: stats.lowStockCount > 0
                      ? scheme.error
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
                child: TelemetryMetricTile(
                  label: 'Active',
                  value: '${stats.activeProjectCount}',
                  icon: Icons.handyman_outlined,
                  accent: scheme.tertiary,
                  onTap: onOpenProjects,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Completed',
                  value: '${stats.completedProjectCount}',
                  icon: Icons.check_circle_outline,
                  accent: scheme.secondary,
                  onTap: onOpenProjects,
                ),
              ),
            ],
          ),

          // Low stock alerts
          if (lowItems.isNotEmpty) ...[
            const SizedBox(height: 24),
            CockpitSectionHeader(
              title: 'Attention required',
              badge: '${lowItems.length}',
              actionLabel: 'View all',
              onAction: () {
                provider.setLowStockOnly(true);
                onOpenInventory();
              },
            ),
            const SizedBox(height: 8),
            ...lowItems.take(3).map((item) {
              final cat = provider.categoryById(item.categoryId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CockpitCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  borderColor: scheme.primary.withValues(alpha: 0.4),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    ItemDetailScreen(itemId: item.id!),
                  ),
                  child: Row(
                    children: [
                      CategoryIconAvatar(category: cat, size: 40, iconSize: 19),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Formatters.quantity(item.quantity)} ${item.unit} left · min ${Formatters.quantity(item.minThreshold)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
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
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Restock', style: TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          // Category breakdown
          if (stats.breakdown.isNotEmpty) ...[
            const SizedBox(height: 24),
            const CockpitSectionHeader(title: 'Category distribution'),
            const SizedBox(height: 10),
            CockpitCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (var i = 0; i < stats.breakdown.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    Builder(builder: (_) {
                      final entry = stats.breakdown[i];
                      final ratio = stats.totalItems > 0
                          ? entry.itemCount / stats.totalItems
                          : 0.0;
                      final color = Color(entry.category.colorValue);
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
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
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${entry.itemCount}  ·  ${Formatters.currency(entry.totalValue)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 5,
                                backgroundColor: scheme.outlineVariant.withValues(alpha: 0.5),
                                valueColor: AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],

          // Recent activity
          const SizedBox(height: 24),
          CockpitSectionHeader(
            title: 'Recent telemetry',
            actionLabel: 'Full log',
            onAction: onOpenActivity,
          ),
          const SizedBox(height: 8),
          if (recentLogs.isEmpty)
            CockpitCard(
              child: Text(
                'No movements logged yet. Add or use a supply item to start recording.',
                style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          else
            CockpitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < recentLogs.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 60),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: recentLogs[i].action.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          recentLogs[i].action.icon,
                          color: recentLogs[i].action.color,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        recentLogs[i].itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${recentLogs[i].action.label} · ${Formatters.relativeTime(recentLogs[i].createdAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Text(
                        Formatters.signedQuantity(
                          recentLogs[i].quantityDelta,
                          recentLogs[i].unit,
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: recentLogs[i].quantityDelta >= 0
                              ? scheme.secondary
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
