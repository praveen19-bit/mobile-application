import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/craft_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';

class CustomerRequestsScreen extends StatelessWidget {
  const CustomerRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final provider = context.watch<CraftProvider>();
    final requests = user != null
        ? provider.requestsForCustomer(user.id)
        : const <CraftRequest>[];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My requests')),
      body: requests.isEmpty
          ? const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No requests yet',
              message:
                  'Browse available supplies and request items you need for your craft project.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
              itemCount: requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final req = requests[idx];
                return CockpitCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              req.itemName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: req.status.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              req.status.label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: req.status.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${Formatters.quantity(req.quantityRequested)} ${req.unit} · ${Formatters.relativeTime(req.updatedAt)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (req.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(req.note, style: const TextStyle(fontSize: 13)),
                      ],
                      if (req.assignedAgentName != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Handled by ${req.assignedAgentName}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
