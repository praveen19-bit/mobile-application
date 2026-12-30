import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../models/party_profile.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/confirm_dialog.dart';
import 'add_edit_party_screen.dart';

class PartyDetailScreen extends StatefulWidget {
  const PartyDetailScreen({super.key, required this.partyId});

  final int partyId;

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  bool _revealId = false;

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label copied.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final party = provider.partyById(widget.partyId);
    final scheme = Theme.of(context).colorScheme;

    if (party == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text('Profile not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(party.partyType.label),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: () => CraftRoute.push<void>(
              context,
              AddEditPartyScreen(existingParty: party),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete "${party.fullName}"?',
                message: 'Remove this buyer/seller profile and stored ID details.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteParty(party.id!);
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
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: party.partyType.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        party.partyType.icon,
                        color: party.partyType.color,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            party.fullName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          Text(
                            party.partyType.label,
                            style: TextStyle(
                              color: party.partyType.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<DocVerificationStatus>(
                  segments: const [
                    ButtonSegment(
                      value: DocVerificationStatus.pending,
                      label: Text('Pending'),
                    ),
                    ButtonSegment(
                      value: DocVerificationStatus.verified,
                      label: Text('Verified'),
                    ),
                    ButtonSegment(
                      value: DocVerificationStatus.rejected,
                      label: Text('Rejected'),
                    ),
                  ],
                  selected: {party.idDocStatus},
                  onSelectionChanged: (sel) {
                    provider.updateParty(party.copyWith(idDocStatus: sel.first));
                  },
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
                  'CONTACT & ADDRESS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _Row(
                  label: 'Phone',
                  value: party.phone,
                  onCopy: () => _copy('Phone', party.phone),
                ),
                _Row(
                  label: 'Email',
                  value: party.email.isEmpty ? 'Not provided' : party.email,
                  onCopy: party.email.isNotEmpty
                      ? () => _copy('Email', party.email)
                      : null,
                ),
                const Divider(height: 18),
                Text(
                  party.fullAddress.isEmpty ? 'No address on file' : party.fullAddress,
                  style: TextStyle(
                    color: party.fullAddress.isEmpty
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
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
                Row(
                  children: [
                    Text(
                      'IDENTITY DOCUMENT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: scheme.primary,
                      ),
                    ),
                    const Spacer(),
                    if (party.idDocNumber.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => setState(() => _revealId = !_revealId),
                        icon: Icon(
                          _revealId
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 16,
                        ),
                        label: Text(_revealId ? 'Hide' : 'Reveal'),
                      ),
                  ],
                ),
                _Row(label: 'Document type', value: party.idDocType.label),
                _Row(
                  label: 'ID number',
                  value: _revealId && party.idDocNumber.isNotEmpty
                      ? party.idDocNumber
                      : party.maskedDocNumber,
                  onCopy: party.idDocNumber.isNotEmpty
                      ? () => _copy(party.idDocType.label, party.idDocNumber)
                      : null,
                ),
                if (party.idDocNote.isNotEmpty) ...[
                  const Divider(height: 18),
                  Text(
                    party.idDocNote,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          if (party.notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            CockpitCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                party.notes,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.onCopy});

  final String label;
  final String value;
  final VoidCallback? onCopy;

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
          if (onCopy != null) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: onCopy,
              tooltip: 'Copy',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.copy, size: 15, color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
