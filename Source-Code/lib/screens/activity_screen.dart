import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../providers/craft_provider.dart';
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final log = logs[idx];
                      final canOpenItem = log.craftItemId != null &&
                          provider.itemById(log.craftItemId!) != null;
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          onTap: canOpenItem
                              ? () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ItemDetailScreen(
                                        itemId: log.craftItemId!,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                          leading: CircleAvatar(
                            backgroundColor:
                                log.action.color.withValues(alpha: 0.14),
                            child: Icon(
                              log.action.icon,
                              color: log.action.color,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            log.itemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                          trailing: Text(
                            Formatters.signedQuantity(
                              log.quantityDelta,
                              log.unit,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: log.quantityDelta >= 0
                                  ? const Color(0xFF2E7D5B)
                                  : scheme.primary,
                            ),
                          ),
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
