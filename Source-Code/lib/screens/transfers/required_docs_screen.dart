import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../models/transfer_case.dart';
import '../../models/vehicle.dart';
import '../../providers/craft_provider.dart';
import '../../services/document_checklist_service.dart';
import '../../widgets/cockpit_card.dart';
import '../vault/document_vault_screen.dart';

class RequiredDocsScreen extends StatefulWidget {
  const RequiredDocsScreen({
    super.key,
    this.initialVehicleType = VehicleType.car,
    this.initialTransferType = TransferType.ownership,
    this.initialRto = 'TN-37 Coimbatore North',
  });

  final VehicleType initialVehicleType;
  final TransferType initialTransferType;
  final String initialRto;

  @override
  State<RequiredDocsScreen> createState() => _RequiredDocsScreenState();
}

class _RequiredDocsScreenState extends State<RequiredDocsScreen> {
  late VehicleType _vehicleType;
  late TransferType _transferType;
  late String _stateCode;
  late final TextEditingController _rtoController;

  @override
  void initState() {
    super.initState();
    _vehicleType = widget.initialVehicleType;
    _transferType = widget.initialTransferType;
    _stateCode = DocumentChecklistService.inferStateCode(widget.initialRto);
    _rtoController = TextEditingController(text: widget.initialRto);
  }

  @override
  void dispose() {
    _rtoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final summary = DocumentChecklistService.buildChecklist(
      vehicleType: _vehicleType,
      transferType: _transferType,
      rtoOffice: _rtoController.text.trim(),
      stateCodeOverride: _stateCode,
      vaultDocuments: provider.documents,
    );
    final pct = (summary.completionRatio * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Required documents'),
        actions: [
          IconButton(
            tooltip: 'Open Vault',
            onPressed: () =>
                CraftRoute.push<void>(context, const DocumentVaultScreen()),
            icon: const Icon(Icons.folder_copy_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FILTER BY VEHICLE, TRANSFER, STATE & RTO',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<VehicleType>(
                  segments: VehicleType.values
                      .map(
                        (t) => ButtonSegment(
                          value: t,
                          icon: Icon(t.icon, size: 17),
                          label: Text(
                            t == VehicleType.twoWheeler ? '2-Wheel' : t.label,
                          ),
                        ),
                      )
                      .toList(),
                  selected: {_vehicleType},
                  onSelectionChanged: (sel) =>
                      setState(() => _vehicleType = sel.first),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TransferType>(
                  initialValue: _transferType,
                  decoration: const InputDecoration(labelText: 'Transfer type'),
                  items: TransferType.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _transferType = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _stateCode,
                        decoration: const InputDecoration(labelText: 'State'),
                        items: DocumentChecklistService.supportedStates.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text('${e.key} · ${e.value}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _stateCode = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _rtoController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'RTO office'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CockpitCard(
            useGradient: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${summary.completed} / ${summary.total} COMPLETED',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: summary.completed == summary.total
                            ? scheme.secondary
                            : scheme.primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: summary.completionRatio,
                    minHeight: 7,
                    backgroundColor:
                        scheme.outlineVariant.withValues(alpha: 0.5),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      summary.completed == summary.total
                          ? scheme.secondary
                          : scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${summary.pendingReview} pending review · ${summary.missing} missing · ${summary.flagged} flagged',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...summary.items.map(
            (doc) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CockpitCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => CraftRoute.push<void>(
                  context,
                  const DocumentVaultScreen(),
                ),
                child: Row(
                  children: [
                    Icon(doc.status.icon, color: doc.status.color, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            doc.reason,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: doc.status.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        doc.status.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: doc.status.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
