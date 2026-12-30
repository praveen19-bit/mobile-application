import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/transfer_case.dart';
import '../../models/vault_document.dart';
import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../services/document_checklist_service.dart';
import '../../services/rto_form_generator.dart';
import '../../widgets/case_lifecycle_timeline.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../payments/checkout_screen.dart';
import '../rto/schedule_visit_screen.dart';
import 'required_docs_screen.dart';

class TransferDetailScreen extends StatelessWidget {
  const TransferDetailScreen({super.key, required this.transferId});

  final int transferId;

  Future<void> _advanceStage(
    BuildContext context, {
    required CraftProvider provider,
    required TransferCase tc,
    required TransferCaseStatus nextStage,
  }) async {
    final noteController = TextEditingController();
    final confirmedNote = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Move to ${nextStage.label}?'),
        content: TextField(
          controller: noteController,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Stage note (optional)',
            hintText: 'e.g. Verified at counter / Token #A42',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(noteController.text.trim()),
            child: const Text('Update stage'),
          ),
        ],
      ),
    );
    noteController.dispose();
    if (confirmedNote == null || !context.mounted) return;
    final actor = context.read<AuthProvider>().currentUser?.fullName ?? 'Agent';
    await provider.updateTransferCase(
      tc.copyWith(status: nextStage),
      actorName: actor,
      stageNote: confirmedNote,
    );
  }

  Future<void> _generateAndSavePdf(
    BuildContext context, {
    required CraftProvider provider,
    required TransferCase tc,
    required String formLabel,
    required String fileName,
    required Future<Uint8List> Function() buildBytes,
    required bool isVerified,
  }) async {
    try {
      final bytes = await buildBytes();
      final hash = sha256.convert(bytes).toString();
      final now = DateTime.now();

      // Store in Document Vault with SHA-256 checksum
      await provider.addDocument(
        VaultDocument(
          title: '$formLabel — ${tc.applicationId}',
          category: VaultDocCategory.transferForm,
          fileName: fileName,
          extension: 'pdf',
          sizeBytes: bytes.length,
          sha256Hash: hash,
          linkedLabel: tc.applicationId,
          status: isVerified ? VaultDocStatus.verified : VaultDocStatus.pending,
          notes: isVerified
              ? 'Generated from verified RC & KYC records.'
              : 'Draft generated — verify pending RC/KYC checks before filing.',
          hasFileData: true,
          uploadedAt: now,
          updatedAt: now,
        ),
        bytes: bytes,
      );

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save $formLabel PDF',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              savedPath != null
                  ? '$formLabel saved to Vault & downloaded.'
                  : '$formLabel saved to Document Vault.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate $formLabel: $e')),
        );
      }
    }
  }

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

    final vehicle = provider.vehicleById(tc.vehicleId);
    final seller = provider.partyById(tc.sellerId);
    final buyer = provider.partyById(tc.buyerId);
    final readiness = RtoFormGenerator.checkReadiness(
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final checklist = DocumentChecklistService.buildChecklist(
      vehicleType: vehicle?.type ?? VehicleType.car,
      transferType: tc.transferType,
      rtoOffice: tc.rtoOffice,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
      transferCase: tc,
      vaultDocuments: provider.documents,
    );
    final events = provider.eventsForTransferCase(tc.id!);
    final nextStage = tc.status.nextStage;
    final actorName =
        context.read<AuthProvider>().currentUser?.fullName ?? 'Agent';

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
                      onSelected: (_) => provider.updateTransferCase(
                        tc.copyWith(status: s),
                        actorName: actorName,
                      ),
                    );
                  }).toList(),
                ),
                if (nextStage != null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _advanceStage(
                        context,
                        provider: provider,
                        tc: tc,
                        nextStage: nextStage,
                      ),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text('Advance to ${nextStage.label}'),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => CraftRoute.push<void>(
                          context,
                          ScheduleVisitScreen(initialCase: tc),
                        ),
                        icon: const Icon(Icons.event_available_outlined, size: 17),
                        label: const Text('RTO visit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => CraftRoute.push<void>(
                          context,
                          CheckoutScreen(initialCase: tc),
                        ),
                        icon: const Icon(Icons.payment, size: 17),
                        label: const Text('Pay fee'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CaseLifecycleTimeline(
            currentStatus: tc.status,
            events: events,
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
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'PRINTABLE RTO PAPERWORK',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: scheme.primary,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      readiness.isFullyVerified
                          ? Icons.verified_outlined
                          : Icons.info_outline,
                      size: 16,
                      color: readiness.isFullyVerified
                          ? scheme.secondary
                          : scheme.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _CheckPill('RC', readiness.rcVerified),
                    _CheckPill('Seller KYC', readiness.sellerKycVerified),
                    _CheckPill('Buyer KYC', readiness.buyerKycVerified),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  readiness.isFullyVerified
                      ? 'All records verified. Generated PDFs are ready for printing & signing.'
                      : 'Some checks are pending — PDFs will be stamped DRAFT until verified.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _generateAndSavePdf(
                          context,
                          provider: provider,
                          tc: tc,
                          formLabel: 'Form 29',
                          fileName: '${tc.applicationId}_Form29.pdf',
                          isVerified: readiness.isFullyVerified,
                          buildBytes: () => RtoFormGenerator.generateForm29(
                            transferCase: tc,
                            vehicle: vehicle,
                            seller: seller,
                            buyer: buyer,
                          ),
                        ),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                        label: const Text('Form 29'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _generateAndSavePdf(
                          context,
                          provider: provider,
                          tc: tc,
                          formLabel: 'Form 30',
                          fileName: '${tc.applicationId}_Form30.pdf',
                          isVerified: readiness.isFullyVerified,
                          buildBytes: () => RtoFormGenerator.generateForm30(
                            transferCase: tc,
                            vehicle: vehicle,
                            seller: seller,
                            buyer: buyer,
                          ),
                        ),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                        label: const Text('Form 30'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => _generateAndSavePdf(
                    context,
                    provider: provider,
                    tc: tc,
                    formLabel: 'Application Packet',
                    fileName: '${tc.applicationId}_Packet.pdf',
                    isVerified: readiness.isFullyVerified,
                    buildBytes: () => RtoFormGenerator.generateApplicationPacket(
                      transferCase: tc,
                      vehicle: vehicle,
                      seller: seller,
                      buyer: buyer,
                    ),
                  ),
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Generate Application Packet (PDF)'),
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
                      'REQUIRED DOCUMENTS (${checklist.completed}/${checklist.total})',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: scheme.primary,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => CraftRoute.push<void>(
                        context,
                        RequiredDocsScreen(
                          initialVehicleType: vehicle?.type ?? VehicleType.car,
                          initialTransferType: tc.transferType,
                          initialRto: tc.rtoOffice,
                        ),
                      ),
                      child: const Text('Open matrix'),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: checklist.completionRatio,
                    minHeight: 5,
                    backgroundColor:
                        scheme.outlineVariant.withValues(alpha: 0.5),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      checklist.completed == checklist.total
                          ? scheme.secondary
                          : scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...checklist.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          item.status.icon,
                          size: 16,
                          color: item.status.color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          item.status.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: item.status.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckPill extends StatelessWidget {
  const _CheckPill(this.label, this.ok);

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = ok ? scheme.secondary : scheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ok ? Icons.check_circle : Icons.schedule, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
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
