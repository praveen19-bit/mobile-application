import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/condition_badge.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/quantity_sheet.dart';
import 'add_edit_item_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final int itemId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final item = provider.itemById(itemId);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Item details')),
        body: const Center(child: Text('This item is no longer available.')),
      );
    }

    final category = provider.categoryById(item.categoryId);
    final logs = provider.logsForItem(itemId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Item details'),
        actions: [
          IconButton(
            tooltip: 'Edit item',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddEditItemScreen(existingItem: item),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete item',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete "${item.name}"?',
                message:
                    'This removes the item from your stash and unlinks it from projects. Historical usage logs will be preserved.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteItem(itemId);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CategoryIconAvatar(category: category, size: 54, iconSize: 26),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  category?.name ?? 'Uncategorized',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                ConditionBadge(condition: item.condition),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.isLowStock
                          ? const Color(0xFFC58B2A).withValues(alpha: 0.12)
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CURRENT STOCK',
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Formatters.quantity(item.quantity)} ${item.unit}',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: item.isLowStock
                                    ? const Color(0xFFB27418)
                                    : scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'TOTAL VALUE',
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Formatters.currency(item.totalValue),
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (item.isLowStock) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: Color(0xFFB27418),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'At or below low-stock threshold (${Formatters.quantity(item.minThreshold)} ${item.unit})',
                          style: textTheme.bodySmall?.copyWith(
                            color: const Color(0xFFB27418),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: item.quantity <= 0
                              ? null
                              : () async {
                                  final res = await showQuantitySheet(
                                    context,
                                    item: item,
                                    initialAction: UsageAction.used,
                                  );
                                  if (res == null || !context.mounted) return;
                                  await provider.adjustItemQuantity(
                                    itemId: item.id!,
                                    delta: res.delta,
                                    action: res.action,
                                    note: res.note,
                                  );
                                },
                          icon: const Icon(Icons.remove),
                          label: const Text('Log use'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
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
                          icon: const Icon(Icons.add),
                          label: const Text('Restock'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Details',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    icon: Icons.place_outlined,
                    label: 'Location',
                    value: item.location.isEmpty ? 'Not specified' : item.location,
                  ),
                  _DetailRow(
                    icon: Icons.storefront_outlined,
                    label: 'Source',
                    value: item.source.isEmpty ? 'Not specified' : item.source,
                  ),
                  _DetailRow(
                    icon: Icons.payments_outlined,
                    label: 'Value per ${item.unit}',
                    value: Formatters.currency(item.estimatedValue),
                  ),
                  _DetailRow(
                    icon: Icons.notifications_outlined,
                    label: 'Low-stock alert at',
                    value: '${Formatters.quantity(item.minThreshold)} ${item.unit}',
                  ),
                  _DetailRow(
                    icon: Icons.schedule,
                    label: 'Last updated',
                    value: Formatters.shortDate(item.updatedAt),
                  ),
                  if (item.notes.isNotEmpty) ...[
                    const Divider(height: 20),
                    Text(
                      item.notes,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Stock history',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  'No movement history recorded for this item yet.',
                  style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < logs.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 64),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: logs[i].action.color.withValues(alpha: 0.14),
                        child: Icon(
                          logs[i].action.icon,
                          color: logs[i].action.color,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        logs[i].note.isNotEmpty ? logs[i].note : logs[i].action.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        Formatters.relativeTime(logs[i].createdAt),
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Text(
                        Formatters.signedQuantity(logs[i].quantityDelta, logs[i].unit),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: logs[i].quantityDelta >= 0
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
