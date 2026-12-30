import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/transfer_case.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/confirm_dialog.dart';

class TransferDetailScreen extends StatelessWidget {
  const TransferDetailScreen({super.key, required this.transferId});

  final int transferId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final tc = provider.transferById(transferId);
    final scheme = Theme.of(context).colorScheme;

    if (tc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transfer case')),
        body: const Center(child: Text('Transfer case not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tc.applicationId),
        actions: [
          IconButton(
            tooltip: 'Copy App ID',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: tc.applicationId));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Application ID copied.')),
                );
              }
            },
            icon: const Icon(Icons.copy),
          ),
          IconButton(
            tooltip: 'Delete case',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete ${tc.applicationId}?',
                message: 'This permanently removes the transfer case record.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteTransferCase(tc.id!);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          CockpitCard(
            useGradient: true,
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tc.applicationId,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tc.vehicleLabel,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: tc.status.progress,
                    minHeight: 6,
                    backgroundColor:
                        scheme.outlineVariant.withValues(alpha: 0.5),
                    valueColor: AlwaysStoppedAnimation<Color>(tc.status.color),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: TransferCaseStatus.values.map((s) {
                    return ChoiceChip(
                      label: Text(s.label),
                      selected: tc.status == s,
                      onSelected: (_) =>
                          provider.updateTransferCase(tc.copyWith(status: s)),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CASE SUMMARY',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _Line('Transfer type', tc.transferType.label),
                _Line('RTO office', tc.rtoOffice),
                _Line('Seller', tc.sellerName),
                _Line('Buyer', tc.buyerName),
                _Line(
                  'Fee amount',
                  tc.feeAmount > 0 ? Formatters.currency(tc.feeAmount) : '—',
                ),
                _Line('Updated', Formatters.shortDate(tc.updatedAt)),
                if (tc.notes.isNotEmpty) ...[
                  const Divider(height: 18),
                  Text(tc.notes, style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
