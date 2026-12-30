import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../models/vault_document.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import 'document_preview_screen.dart';

class DocumentVaultScreen extends StatefulWidget {
  const DocumentVaultScreen({super.key});

  @override
  State<DocumentVaultScreen> createState() => _DocumentVaultScreenState();
}

class _DocumentVaultScreenState extends State<DocumentVaultScreen> {
  final _searchController = TextEditingController();
  VaultDocCategory? _categoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showUploadSheet() async {
    final titleController = TextEditingController();
    final linkController = TextEditingController();
    final notesController = TextEditingController();
    var selectedCategory = _categoryFilter ?? VaultDocCategory.rc;

    Uint8List? pickedBytes;
    String? pickedFileName;
    String? pickedExt;
    String? error;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          final scheme = Theme.of(ctx).colorScheme;

          Future<void> pickFile() async {
            final res = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: VaultDocument.allowedExtensions.toList(),
              withData: true,
            );
            if (res == null || res.files.isEmpty) return;
            final file = res.files.first;
            final ext = (file.extension ?? '').toLowerCase();
            if (!VaultDocument.allowedExtensions.contains(ext)) {
              setSheetState(() => error = 'Allowed types: PDF, JPG, PNG, WEBP.');
              return;
            }
            if (file.bytes == null || file.bytes!.isEmpty) {
              setSheetState(() => error = 'Could not read selected file bytes.');
              return;
            }
            if (file.bytes!.length > VaultDocument.maxFileSizeBytes) {
              setSheetState(() => error = 'File exceeds 10 MB limit.');
              return;
            }
            final safeName = VaultDocument.sanitizeFileName(file.name);
            setSheetState(() {
              pickedBytes = file.bytes;
              pickedFileName = safeName;
              pickedExt = ext;
              error = null;
              if (titleController.text.trim().isEmpty) {
                titleController.text = safeName;
              }
            });
          }

          Future<void> saveDoc() async {
            if (pickedBytes == null || pickedFileName == null || pickedExt == null) {
              setSheetState(() => error = 'Select a PDF or image file first.');
              return;
            }
            final title = titleController.text.trim();
            if (title.isEmpty) {
              setSheetState(() => error = 'Enter a document title.');
              return;
            }
            setSheetState(() {
              saving = true;
              error = null;
            });
            try {
              final digest = sha256.convert(pickedBytes!).toString();
              final now = DateTime.now();
              await context.read<CraftProvider>().addDocument(
                    VaultDocument(
                      title: title,
                      category: selectedCategory,
                      fileName: pickedFileName!,
                      extension: pickedExt!,
                      sizeBytes: pickedBytes!.length,
                      sha256Hash: digest,
                      linkedLabel: linkController.text.trim(),
                      status: VaultDocStatus.pending,
                      notes: notesController.text.trim(),
                      hasFileData: true,
                      uploadedAt: now,
                      updatedAt: now,
                    ),
                    bytes: pickedBytes,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            } catch (e) {
              setSheetState(() {
                saving = false;
                error = 'Upload failed: $e';
              });
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Upload document',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'PDF, JPG, PNG, or WEBP · max 10 MB · SHA-256 verified',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: VaultDocCategory.values.map((c) {
                      return ChoiceChip(
                        label: Text(c.label),
                        selected: selectedCategory == c,
                        onSelected: (_) =>
                            setSheetState(() => selectedCategory = c),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: saving ? null : pickFile,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      pickedFileName ?? 'Choose PDF or image file',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Document title *',
                      hintText: 'e.g. RC Front & Back — TN37CX4521',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: linkController,
                    decoration: const InputDecoration(
                      labelText: 'Linked plate / App ID (optional)',
                      hintText: 'e.g. TN37CX4521 or UCT-2026-40812',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: TextStyle(
                        color: scheme.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: saving ? null : saveDoc,
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_outline),
                    label: const Text('Save to vault'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    titleController.dispose();
    linkController.dispose();
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final query = _searchController.text.trim().toLowerCase();
    final docs = provider.documents.where((d) {
      if (_categoryFilter != null && d.category != _categoryFilter) return false;
      if (query.isNotEmpty) {
        return d.title.toLowerCase().contains(query) ||
            d.fileName.toLowerCase().contains(query) ||
            d.linkedLabel.toLowerCase().contains(query);
      }
      return true;
    }).toList();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Document vault')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showUploadSheet,
        icon: const Icon(Icons.upload_file),
        label: const Text('Upload'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search RC, insurance, ID, plate, or App ID…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () => setState(() => _searchController.clear()),
                        icon: const Icon(Icons.close),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All (${provider.documents.length})'),
                    selected: _categoryFilter == null,
                    onSelected: (_) => setState(() => _categoryFilter = null),
                  ),
                ),
                ...VaultDocCategory.values.map((c) {
                  final count =
                      provider.documents.where((d) => d.category == c).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${c.label} ($count)'),
                      selected: _categoryFilter == c,
                      onSelected: (sel) =>
                          setState(() => _categoryFilter = sel ? c : null),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: docs.isEmpty
                ? EmptyState(
                    icon: Icons.folder_copy_outlined,
                    title: 'No documents in this folder',
                    message:
                        'Upload RC, insurance, ID, address proof, and signed transfer forms with SHA-256 integrity verification.',
                    actionLabel: 'Upload document',
                    onAction: _showUploadSheet,
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final doc = docs[idx];
                      return RepaintBoundary(
                        child: CockpitCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => CraftRoute.push<void>(
                            context,
                            DocumentPreviewScreen(documentId: doc.id!),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: doc.category.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  doc.isImage
                                      ? Icons.image_outlined
                                      : doc.category.icon,
                                  color: doc.category.color,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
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
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${doc.category.label} · ${doc.extension.toUpperCase()} · ${doc.formattedSize}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (doc.linkedLabel.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        doc.linkedLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ],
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
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: doc.status.color,
                                  ),
                                ),
                              ),
                            ],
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
