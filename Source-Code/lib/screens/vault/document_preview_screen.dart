import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/vault_document.dart';
import '../../providers/craft_provider.dart';
import '../../services/document_ocr_service.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/confirm_dialog.dart';

class DocumentPreviewScreen extends StatefulWidget {
  const DocumentPreviewScreen({super.key, required this.documentId});

  final int documentId;

  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  Uint8List? _bytes;
  bool _loading = true;
  bool? _integrityValid;
  OcrExtractionResult? _ocrResult;

  @override
  void initState() {
    super.initState();
    _loadBytes();
  }

  Future<void> _loadBytes() async {
    final provider = context.read<CraftProvider>();
    final doc = provider.documentById(widget.documentId);
    if (doc == null || !doc.hasFileData) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final data = await provider.loadDocumentBytes(widget.documentId);
    bool? valid;
    if (data != null && doc.sha256Hash.isNotEmpty) {
      valid = sha256.convert(data).toString() == doc.sha256Hash;
    }
    if (mounted) {
      setState(() {
        _bytes = data;
        _integrityValid = valid;
        _loading = false;
      });
    }
  }

  Future<void> _runOcr({String? overrideText}) async {
    final provider = context.read<CraftProvider>();
    final doc = provider.documentById(widget.documentId);
    if (doc == null) return;

    final result = DocumentOcrService.scanDocument(
      doc: doc,
      bytes: _bytes,
      overrideText: overrideText,
      vehicles: provider.vehicles,
      parties: provider.parties,
    );
    setState(() => _ocrResult = result);

    if (result.needsReview) {
      final remark = result.isUnreadable
          ? 'OCR flagged unreadable: ${result.unreadableReason ?? 'Low clarity'}'
          : 'OCR mismatch (${result.mismatches.length}): ${result.mismatches.map((m) => m.field).join(', ')}';
      await provider.updateDocument(
        doc.copyWith(
          status: VaultDocStatus.rejected,
          notes: remark,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Flagged for review Ã¢â‚¬â€ $remark')),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OCR check passed with no mismatches detected.'),
        ),
      );
    }
  }

  Future<void> _showManualOcrInput() async {
    final controller = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify OCR text'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText:
                'Paste OCR text (e.g. TN37CX4521 RC-TN37-2022-88412 CHASSIS ME4JF507KNT123456 ENGINE JF50ET9876543 OWNER Maya Patel)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Run check'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (submitted != null && submitted.trim().isNotEmpty) {
      await _runOcr(overrideText: submitted);
    }
  }

  Future<void> _runOcr({String? overrideText}) async {
    final provider = context.read<CraftProvider>();
    final doc = provider.documentById(widget.documentId);
    if (doc == null) return;

    final result = DocumentOcrService.scanDocument(
      doc: doc,
      bytes: _bytes,
      overrideText: overrideText,
      vehicles: provider.vehicles,
      parties: provider.parties,
    );
    setState(() => _ocrResult = result);

    if (result.needsReview) {
      final remark = result.isUnreadable
          ? 'OCR flagged unreadable: ${result.unreadableReason ?? 'Low clarity'}'
          : 'OCR mismatch (${result.mismatches.length}): ${result.mismatches.map((m) => m.field).join(', ')}';
      await provider.updateDocument(
        doc.copyWith(
          status: VaultDocStatus.rejected,
          notes: remark,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Flagged for review â€” $remark')),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OCR check passed with no mismatches detected.'),
        ),
      );
    }
  }

  Future<void> _showManualOcrInput() async {
    final controller = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify OCR text'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText:
                'Paste OCR text (e.g. TN37CX4521 RC-TN37-2022-88412 CHASSIS ME4JF507KNT123456 ENGINE JF50ET9876543 OWNER Maya Patel)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Run check'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (submitted != null && submitted.trim().isNotEmpty) {
      await _runOcr(overrideText: submitted);
    }
  }

  Future<void> _download(VaultDocument doc) async {
    final data = _bytes;
    if (data == null || data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This sample entry has metadata only. Upload a real file to download.'),
        ),
      );
      return;
    }
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Download ${doc.title}',
      fileName: doc.fileName,
      bytes: data,
      type: FileType.custom,
      allowedExtensions: [doc.extension],
    );
    if (!mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved ${doc.fileName}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final doc = provider.documentById(widget.documentId);
    final scheme = Theme.of(context).colorScheme;

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document')),
        body: const Center(child: Text('Document not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.category.label),
        actions: [
          IconButton(
            tooltip: 'Download',
            onPressed: () => _download(doc),
            icon: const Icon(Icons.download_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete "${doc.title}"?',
                message: 'Permanently remove this document from the local vault.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteDocument(doc.id!);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // Preview stage
          CockpitCard(
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: _loading
                ? const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : (_bytes != null && doc.isImage)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 280,
                          child: InteractiveViewer(
                            maxScale: 4,
                            child: Image.memory(
                              _bytes!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      )
                    : SizedBox(
                        height: 170,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                doc.isPdf
                                    ? Icons.picture_as_pdf_outlined
                                    : doc.category.icon,
                                size: 48,
                                color: doc.category.color,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                doc.fileName,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                doc.hasFileData
                                    ? '${doc.extension.toUpperCase()} Ã‚Â· ${doc.formattedSize} Ã‚Â· Tap Download to open'
                                    : 'Sample metadata entry (upload a real file to preview/download)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<VaultDocStatus>(
                  segments: const [
                    ButtonSegment(value: VaultDocStatus.pending, label: Text('Pending')),
                    ButtonSegment(value: VaultDocStatus.verified, label: Text('Verified')),
                    ButtonSegment(value: VaultDocStatus.rejected, label: Text('Rejected')),
                  ],
                  selected: {doc.status},
                  onSelectionChanged: (sel) {
                    provider.updateDocument(doc.copyWith(status: sel.first));
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _download(doc),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Download'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _runOcr(),
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Run OCR'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _showManualOcrInput,
                    icon: const Icon(Icons.text_snippet_outlined, size: 16),
                    label: const Text('Paste OCR text to cross-check'),
                  ),
                ),
              ],
            ),
          ),
          if (_ocrResult != null) ...[
            const SizedBox(height: 14),
            _OcrReportCard(result: _ocrResult!),
          ],
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INTEGRITY & METADATA',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _MetaRow('Folder', doc.category.label),
                _MetaRow('File name', doc.fileName),
                _MetaRow('Size', doc.formattedSize),
                if (doc.linkedLabel.isNotEmpty)
                  _MetaRow('Linked to', doc.linkedLabel),
                _MetaRow('Uploaded', Formatters.shortDate(doc.uploadedAt)),
                if (_integrityValid != null)
                  _MetaRow(
                    'SHA-256 check',
                    _integrityValid! ? 'Verified intact' : 'Mismatch!',
                    valueColor:
                        _integrityValid! ? scheme.secondary : scheme.error,
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Hash: ${doc.sha256Hash}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy checksum',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: doc.sha256Hash),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('SHA-256 hash copied.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy, size: 15),
                    ),
                  ],
                ),
                if (doc.notes.isNotEmpty) ...[
                  const Divider(height: 18),
                  Text(doc.notes, style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OcrReportCard extends StatelessWidget {
  const _OcrReportCard({required this.result});

  final OcrExtractionResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pct = (result.confidence * 100).round();
    final accent = result.needsReview ? scheme.error : scheme.secondary;

    return CockpitCard(
      padding: const EdgeInsets.all(16),
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                result.needsReview
                    ? Icons.warning_amber_rounded
                    : Icons.verified_outlined,
                color: accent,
                size: 19,
              ),
              const SizedBox(width: 8),
              Text(
                result.needsReview ? 'OCR REVIEW REQUIRED' : 'OCR VERIFIED',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: accent,
                ),
              ),
              const Spacer(),
              Text(
                '$pct% confidence',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: result.confidence,
              minHeight: 5,
              backgroundColor: scheme.outlineVariant.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          if (result.isUnreadable && result.unreadableReason != null) ...[
            const SizedBox(height: 12),
            Text(
              result.unreadableReason!,
              style: TextStyle(
                color: scheme.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (result.mismatches.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...result.mismatches.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${m.field} mismatch',
                        style: TextStyle(
                          color: scheme.error,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Expected: ${m.expected} Ã‚Â· Found: ${m.found}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (result.hasAnyField) ...[
            const Divider(height: 18),
            if (result.extractedPlate != null)
              _MetaRow('Extracted plate', result.extractedPlate!),
            if (result.extractedRcNumber != null)
              _MetaRow('Extracted RC #', result.extractedRcNumber!),
            if (result.extractedVin != null)
              _MetaRow('Extracted VIN', result.extractedVin!),
            if (result.extractedEngineNumber != null)
              _MetaRow('Extracted Engine #', result.extractedEngineNumber!),
            if (result.extractedOwnerName != null)
              _MetaRow('Extracted Owner', result.extractedOwnerName!),
            if (result.extractedIdNumber != null)
              _MetaRow('Extracted ID #', result.extractedIdNumber!),
          ],
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

