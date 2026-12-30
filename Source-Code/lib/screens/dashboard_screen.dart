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
import 'agent/requests_queue_screen.dart';
import 'item_detail_screen.dart';
import 'notifications/notifications_screen.dart';
import 'settings_screen.dart';
import 'transfers/create_transfer_case_screen.dart';
import 'transfers/transfers_screen.dart';
import 'vault/document_vault_screen.dart';
import 'vehicles/register_vehicle_screen.dart';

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
    final activeTransfers = provider.activeTransfers;
    final pendingDocs = provider.pendingDocumentRequests;
    final completedCases = provider.completedCasesCount;
    final lowItems = provider.lowStockItems;
    final totalAlerts = provider.totalAlertCount;
    final recentLogs = provider.usageLogs.take(4).toList();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final totalCases = activeTransfers.length + completedCases;
    final completionRatio =
        totalCases == 0 ? 1.0 : completedCases / totalCases;
    final completionPct = (completionRatio * 100).round();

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
            tooltip: 'Alerts & Notifications',
            onPressed: () => CraftRoute.push<void>(
              context,
              const NotificationsScreen(),
            ),
            icon: Badge(
              isLabelVisible: provider.unreadNotificationCount > 0,
              label: Text('${provider.unreadNotificationCount}'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Settings & Theme',
            onPressed: () =>
                CraftRoute.push<void>(context, const SettingsScreen()),
            icon: const Icon(Icons.tune_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
        children: [
          // Hero cockpit summary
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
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
                            'LIVE OPS',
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
                    RepaintBoundary(
                      child: RadialGauge(
                        value: completionRatio,
                        label: 'Closed',
                        valueText: '$completionPct%',
                        size: 112,
                        strokeWidth: 9,
                        accentColor: scheme.secondary,
                      ),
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
                          const SizedBox(height: 8),
                          Text(
                            '${activeTransfers.length} active · ${pendingDocs.length} docs pending · $completedCases completed',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Primary Transfer Telemetry KPI Grid
          Row(
            children: [
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Active transfers',
                  value: '${activeTransfers.length}',
                  icon: Icons.swap_horiz_rounded,
                  accent: scheme.tertiary,
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const RequestsQueueScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Pending docs',
                  value: '${pendingDocs.length}',
                  icon: Icons.description_outlined,
                  accent: pendingDocs.isNotEmpty
                      ? scheme.primary
                      : scheme.secondary,
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const RequestsQueueScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Completed cases',
                  value: '$completedCases',
                  icon: Icons.check_circle_outline,
                  accent: scheme.secondary,
                  onTap: onOpenProjects,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Alerts',
                  value: '$totalAlerts',
                  icon: Icons.notifications_active_outlined,
                  accent: totalAlerts > 0 ? scheme.error : scheme.secondary,
                  onTap: () {
                    if (lowItems.isNotEmpty) {
                      provider.setLowStockOnly(true);
                      onOpenInventory();
                    } else {
                      CraftRoute.push<void>(
                        context,
                        const RequestsQueueScreen(),
                      );
                    }
                  },
                ),
              ),
            ],
          ),

          // Quick Actions
          const SizedBox(height: 22),
          const CockpitSectionHeader(title: 'Quick actions'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: QuickActionPill(
                  icon: Icons.swap_horiz_rounded,
                  label: 'New transfer',
                  isPrimary: true,
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const CreateTransferCaseScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QuickActionPill(
                  icon: Icons.folder_open_outlined,
                  label: 'Cases (${provider.transferCases.length})',
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const TransfersScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: QuickActionPill(
                  icon: Icons.directions_car_outlined,
                  label: 'Register vehicle',
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const RegisterVehicleScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QuickActionPill(
                  icon: Icons.folder_copy_outlined,
                  label: 'Vault (${provider.documents.length})',
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const DocumentVaultScreen(),
                  ),
                ),
              ),
            ],
          ),

          // Alerts (Pending Documents + Low Stock)
          if (totalAlerts > 0) ...[
            const SizedBox(height: 24),
            CockpitSectionHeader(
              title: 'Alerts',
              badge: '$totalAlerts',
              actionLabel: 'Review',
              onAction: () => CraftRoute.push<void>(
                context,
                const RequestsQueueScreen(),
              ),
            ),
            const SizedBox(height: 8),
            ...pendingDocs.take(2).map(
                  (req) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CockpitCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      borderColor: scheme.error.withValues(alpha: 0.42),
                      onTap: () => CraftRoute.push<void>(
                        context,
                        const RequestsQueueScreen(),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: scheme.error.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.description_outlined,
                              color: scheme.error,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  req.itemName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  req.missingDocs.isNotEmpty
                                      ? 'Docs missing: ${req.missingDocs}'
                                      : 'Document verification pending',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () =>
                                provider.setRequestDocumentsVerified(
                              requestId: req.id!,
                              verified: true,
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text(
                              'Verify',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ...lowItems.take(2).map((item) {
              final cat = provider.categoryById(item.categoryId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CockpitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
                              'Low stock: ${Formatters.quantity(item.quantity)} ${item.unit} left',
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
                        child: const Text(
                          'Restock',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          // Category distribution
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
                                  CraftConstants.iconForKey(
                                    entry.category.iconKey,
                                  ),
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
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
                                backgroundColor: scheme.outlineVariant
                                    .withValues(alpha: 0.5),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(color),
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
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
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
                          color: recentLogs[i].action.color
                              .withValues(alpha: 0.14),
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
