import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../models/app_user.dart';
import '../../models/transfer_case.dart';
import '../../models/vault_document.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/cockpit_section_header.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/role_gate.dart';
import '../../widgets/telemetry_metric.dart';
import '../transfers/transfer_detail_screen.dart';
import '../vault/document_preview_screen.dart';

class AgentWorkbenchScreen extends StatefulWidget {
  const AgentWorkbenchScreen({super.key});

  @override
  State<AgentWorkbenchScreen> createState() => _AgentWorkbenchScreenState();
}

class _AgentWorkbenchScreenState extends State<AgentWorkbenchScreen> {
  String _scope = 'mine'; // 'mine' | 'unassigned' | 'all'

  Future<void> _requestUpdateDialog(TransferCase tc, String agentName) async {
    final msgCtrl = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Request update · ${tc.applicationId}'),
        content: TextField(
          controller: msgCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'What is needed from the customer?',
            hintText: 'e.g. Please re-upload a clear RC back scan and signed Form 29.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () {
              final text = msgCtrl.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop(text);
            },
            icon: const Icon(Icons.send, size: 16),
            label: const Text('Send alert'),
          ),
        ],
      ),
    );
    msgCtrl.dispose();
    if (message == null || !mounted) return;
    await context.read<CraftProvider>().requestCaseUpdate(
          tc: tc,
          agentName: agentName,
          message: message,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update request sent for ${tc.applicationId}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final user = context.watch<AuthProvider>().currentUser;
    final agentName = user?.fullName ?? 'Agent';
    final scheme = Theme.of(context).colorScheme;

    final cases = provider.transferCases.where((tc) {
      if (_scope == 'mine') {
        return tc.assignedAgentName.toLowerCase() == agentName.toLowerCase();
      }
      if (_scope == 'unassigned') {
        return tc.assignedAgentName.trim().isEmpty;
      }
      return true;
    }).toList();

    final pendingDocs = provider.documents
        .where((d) => d.status != VaultDocStatus.verified)
        .toList();
    final activeAssigned = provider.transferCases
        .where(
          (tc) =>
              tc.assignedAgentName.toLowerCase() == agentName.toLowerCase() &&
              tc.status != TransferCaseStatus.completed &&
              tc.status != TransferCaseStatus.cancelled,
        )
        .length;

    return RoleGate(
      allowedRoles: const {UserRole.agent, UserRole.admin},
      child: Scaffold(
        appBar: AppBar(title: const Text('Agent workbench')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
          children: [
            Row(
              children: [
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'My active',
                    value: '$activeAssigned',
                    icon: Icons.assignment_ind_outlined,
                    accent: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Docs to verify',
                    value: '${pendingDocs.length}',
                    icon: Icons.fact_check_outlined,
                    accent: pendingDocs.isNotEmpty
                        ? scheme.error
                        : scheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const CockpitSectionHeader(title: 'Assigned cases'),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in const [
                    ('mine', 'Assigned to me'),
                    ('unassigned', 'Unassigned'),
                    ('all', 'All cases'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s.$2),
                        selected: _scope == s.$1,
                        onSelected: (_) => setState(() => _scope = s.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (cases.isEmpty)
              const EmptyState(
                icon: Icons.assignment_turned_in_outlined,
                title: 'No cases in this view',
                message: 'Switch filters or claim an unassigned transfer case.',
              )
            else
              ...cases.map((tc) {
                final next = tc.status.nextStage;
                final isMine =
                    tc.assignedAgentName.toLowerCase() == agentName.toLowerCase();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CockpitCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () => CraftRoute.push<void>(
                      context,
                      TransferDetailScreen(transferId: tc.id!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              tc.applicationId,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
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
                                color: tc.status.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                tc.status.label.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: tc.status.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tc.vehicleLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${tc.sellerName} → ${tc.buyerName} · ${tc.rtoOffice}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!isMine)
                              FilledButton.tonalIcon(
                                onPressed: () => provider.updateTransferCase(
                                  tc.copyWith(assignedAgentName: agentName),
                                  actorName: agentName,
                                  stageNote: 'Claimed by $agentName',
                                ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 34),
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                icon: const Icon(Icons.person_add_alt, size: 15),
                                label: const Text('Claim', style: TextStyle(fontSize: 12)),
                              ),
                            OutlinedButton.icon(
                              onPressed: () => _requestUpdateDialog(tc, agentName),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              icon: const Icon(Icons.notifications_active_outlined, size: 15),
                              label: const Text('Request update', style: TextStyle(fontSize: 12)),
                            ),
                            if (next != null)
                              FilledButton.icon(
                                onPressed: () => provider.updateTransferCase(
                                  tc.copyWith(status: next),
                                  actorName: agentName,
                                  stageNote: 'Updated from Agent Workbench',
                                ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 34),
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                icon: const Icon(Icons.arrow_forward, size: 15),
                                label: Text(next.label, style: const TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            if (pendingDocs.isNotEmpty) ...[
              const SizedBox(height: 18),
              CockpitSectionHeader(
                title: 'Documents awaiting verification',
                badge: '${pendingDocs.length}',
              ),
              const SizedBox(height: 8),
              ...pendingDocs.take(5).map(
                (doc) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CockpitCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    onTap: () => CraftRoute.push<void>(
                      context,
                      DocumentPreviewScreen(documentId: doc.id!),
                    ),
                    child: Row(
                      children: [
                        Icon(doc.category.icon, color: doc.category.color, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${doc.category.label} · ${doc.status.label}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: doc.status.color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => provider.updateDocument(
                            doc.copyWith(status: VaultDocStatus.verified),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: const Text('Verify', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
