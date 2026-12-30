import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/app_user.dart';
import '../../models/craft_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/role_gate.dart';

class RequestsQueueScreen extends StatefulWidget {
  const RequestsQueueScreen({super.key});

  @override
  State<RequestsQueueScreen> createState() => _RequestsQueueScreenState();
}

class _RequestsQueueScreenState extends State<RequestsQueueScreen> {
  RequestStatus? _statusFilter;

  Future<void> _updateStatus(CraftRequest req, RequestStatus next) async {
    final actor = context.read<AuthProvider>().currentUser;
    if (actor == null) return;
    try {
      await context.read<CraftProvider>().updateRequestStatus(
            requestId: req.id!,
            status: next,
            agentId: actor.id,
            agentName: actor.fullName,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Marked as ${next.label}.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final requests = _statusFilter == null
        ? provider.requests
        : provider.requests.where((r) => r.status == _statusFilter).toList();
    final scheme = Theme.of(context).colorScheme;

    return RoleGate(
      allowedRoles: const {UserRole.agent, UserRole.admin},
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Customer requests'),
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
                      label: Text('All (${provider.requests.length})'),
                      selected: _statusFilter == null,
                      onSelected: (_) => setState(() => _statusFilter = null),
                    ),
                  ),
                  ...RequestStatus.values.map((s) {
                    final count =
                        provider.requests.where((r) => r.status == s).length;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${s.label} ($count)'),
                        selected: _statusFilter == s,
                        onSelected: (sel) =>
                            setState(() => _statusFilter = sel ? s : null),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: requests.isEmpty
                  ? const EmptyState(
                      icon: Icons.assignment_outlined,
                      title: 'Queue is clear',
                      message:
                          'Incoming customer craft requests will appear here for approval and fulfillment.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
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
                                        fontWeight: FontWeight.w800,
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
                                      color:
                                          req.status.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      req.status.label.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: req.status.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${req.customerName} · ${Formatters.quantity(req.quantityRequested)} ${req.unit} · ${Formatters.relativeTime(req.createdAt)}',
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
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    req.documentsVerified
                                        ? Icons.verified_outlined
                                        : Icons.description_outlined,
                                    size: 15,
                                    color: req.documentsVerified
                                        ? scheme.secondary
                                        : scheme.error,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      req.documentsVerified
                                          ? 'Documents verified'
                                          : (req.missingDocs.isNotEmpty
                                              ? 'Pending docs: ${req.missingDocs}'
                                              : 'Documents pending verification'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: req.documentsVerified
                                            ? scheme.secondary
                                            : scheme.error,
                                      ),
                                    ),
                                  ),
                                  if (!req.documentsVerified &&
                                      req.status != RequestStatus.rejected)
                                    TextButton(
                                      onPressed: () => provider
                                          .setRequestDocumentsVerified(
                                        requestId: req.id!,
                                        verified: true,
                                      ),
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(0, 30),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: const Text('Mark verified'),
                                    ),
                                ],
                              ),
                              if (req.status == RequestStatus.pending ||
                                  req.status == RequestStatus.approved) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (req.status == RequestStatus.pending) ...[
                                      Expanded(
                                        child: FilledButton.tonal(
                                          onPressed: () => _updateStatus(
                                            req,
                                            RequestStatus.approved,
                                          ),
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 38),
                                          ),
                                          child: const Text('Approve'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () => _updateStatus(
                                          req,
                                          RequestStatus.fulfilled,
                                        ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 38),
                                        ),
                                        child: const Text('Fulfill'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.outlined(
                                      tooltip: 'Reject request',
                                      onPressed: () => _updateStatus(
                                        req,
                                        RequestStatus.rejected,
                                      ),
                                      icon: Icon(Icons.close, color: scheme.error),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
