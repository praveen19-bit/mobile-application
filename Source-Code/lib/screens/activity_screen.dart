import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/craft_route.dart';
import '../core/utils/formatters.dart';
import '../providers/craft_provider.dart';
import '../widgets/cockpit_card.dart';
import '../widgets/empty_state.dart';
import 'item_detail_screen.dart';
import 'settings_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final logs = provider.filteredLogs;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity ledger'),
        actions: [
          IconButton(
            tooltip: 'Settings & Categories',
            onPressed: () => CraftRoute.push<void>(context, const SettingsScreen()),
            icon: const Icon(Icons.tune_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: provider.selectedActionFilter == null,
                    onSelected: (_) => provider.setActionFilter(null),
                  ),
                ),
                ...UsageAction.values.map(
                  (action) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(action.label),
                      selected: provider.selectedActionFilter == action,
                      onSelected: (selected) {
                        provider.setActionFilter(selected ? action : null);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: logs.isEmpty
                ? const EmptyState(
                    icon: Icons.history_outlined,
                    title: 'No matching entries',
                    message:
                        'Every time you add, use, restock, or adjust supplies, an entry appears here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final log = logs[idx];
                      final canOpenItem = log.craftItemId != null &&
                          provider.itemById(log.craftItemId!) != null;
                      return CockpitCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        onTap: canOpenItem
                            ? () => CraftRoute.push<void>(
                                  context,
                                  ItemDetailScreen(itemId: log.craftItemId!),
                                )
                            : null,
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: log.action.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                log.action.icon,
                                color: log.action.color,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.itemName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      log.action.label,
                                      if (log.projectTitle != null &&
                                          log.projectTitle!.isNotEmpty)
                                        log.projectTitle!,
                                      Formatters.relativeTime(log.createdAt),
                                    ].join(' · '),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (log.note.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        log.note,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Formatters.signedQuantity(
                                log.quantityDelta,
                                log.unit,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: log.quantityDelta >= 0
                                    ? scheme.secondary
                                    : scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
