import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../models/craft_item.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/condition_badge.dart';
import '../widgets/confirm_dialog.dart';
import 'add_edit_project_screen.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final int projectId;

  Future<void> _showLinkMaterialSheet(
    BuildContext context,
    CraftProvider provider,
  ) async {
    final available = provider.items.where((i) => i.quantity > 0).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No in-stock items available. Add or restock an item first.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _LinkMaterialSheet(
        projectId: projectId,
        availableItems: available,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final project = provider.projectById(projectId);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: const Center(child: Text('This project is no longer available.')),
      );
    }

    final links = provider.materialsForProject(projectId);
    final estCost = provider.estimatedCostForProject(projectId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Project details'),
        actions: [
          IconButton(
            tooltip: 'Edit project',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddEditProjectScreen(existingProject: project),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete project',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete "${project.title}"?',
                message:
                    'This deletes the project and its material links. Inventory stock will stay unchanged.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteProject(projectId);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLinkMaterialSheet(context, provider),
        icon: const Icon(Icons.add_link),
        label: const Text('Add material'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          project.title,
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ProjectStatusBadge(status: project.status),
                    ],
                  ),
                  if (project.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      project.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SegmentedButton<ProjectStatus>(
                    segments: const [
                      ButtonSegment(
                        value: ProjectStatus.planned,
                        label: Text('Planned'),
                      ),
                      ButtonSegment(
                        value: ProjectStatus.inProgress,
                        label: Text('Active'),
                      ),
                      ButtonSegment(
                        value: ProjectStatus.completed,
                        label: Text('Done'),
                      ),
                    ],
                    selected: {project.status},
                    onSelectionChanged: (sel) {
                      provider.updateProject(
                        project.copyWith(status: sel.first),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(Icons.payments_outlined,
                          size: 16, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(
                        'Materials value: ${Formatters.currency(estCost)}',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      if (project.dueDate != null) ...[
                        Icon(Icons.event_outlined,
                            size: 16, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          'Due ${Formatters.shortDate(project.dueDate!)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Linked materials (${links.length})',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (links.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No supplies linked yet. Tap "Add material" to pull items from your stash and automatically deduct stock.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < links.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 68),
                    Builder(builder: (_) {
                      final link = links[i];
                      final item = provider.itemById(link.craftItemId);
                      final cat = item != null
                          ? provider.categoryById(item.categoryId)
                          : null;
                      return ListTile(
                        leading: CategoryIconAvatar(
                          category: cat,
                          size: 42,
                          iconSize: 20,
                        ),
                        title: Text(
                          item?.name ?? 'Deleted item',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            '${Formatters.quantity(link.quantityUsed)} ${item?.unit ?? 'units'}',
                            if (link.notes.isNotEmpty) link.notes,
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Remove & return to stock',
                          onPressed: () async {
                            final ok = await showConfirmDialog(
                              context,
                              title: 'Return material to stock?',
                              message:
                                  'Remove ${Formatters.quantity(link.quantityUsed)} ${item?.unit ?? 'units'} of "${item?.name ?? 'item'}" from this project and add it back to inventory.',
                              confirmLabel: 'Return stock',
                              isDestructive: false,
                            );
                            if (!ok) return;
                            await provider.removeMaterialFromProject(
                              link.id!,
                              restoreStock: true,
                            );
                          },
                          icon: const Icon(Icons.undo),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinkMaterialSheet extends StatefulWidget {
  const _LinkMaterialSheet({
    required this.projectId,
    required this.availableItems,
  });

  final int projectId;
  final List<CraftItem> availableItems;

  @override
  State<_LinkMaterialSheet> createState() => _LinkMaterialSheetState();
}

class _LinkMaterialSheetState extends State<_LinkMaterialSheet> {
  late int _selectedItemId;
  final _qtyController = TextEditingController(text: '1');
  final _notesController = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedItemId = widget.availableItems.first.id!;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  CraftItem get _selectedItem => widget.availableItems
      .firstWhere((i) => i.id == _selectedItemId);

  Future<void> _submit() async {
    final qty = double.tryParse(_qtyController.text.trim());
    if (qty == null || qty <= 0) {
      setState(() => _error = 'Enter a valid quantity greater than 0.');
      return;
    }
    if (qty > _selectedItem.quantity) {
      setState(
        () => _error =
            'Only ${Formatters.quantity(_selectedItem.quantity)} ${_selectedItem.unit} available.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<CraftProvider>().addMaterialToProject(
            projectId: widget.projectId,
            craftItemId: _selectedItemId,
            quantityUsed: qty,
            notes: _notesController.text.trim(),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pull material from stash',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            initialValue: _selectedItemId,
            decoration: const InputDecoration(labelText: 'Craft item'),
            items: widget.availableItems
                .map(
                  (i) => DropdownMenuItem(
                    value: i.id,
                    child: Text(
                      '${i.name} (${Formatters.quantity(i.quantity)} ${i.unit})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedItemId = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _qtyController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Quantity to use (${_selectedItem.unit})',
              helperText:
                  'Available: ${Formatters.quantity(_selectedItem.quantity)} ${_selectedItem.unit}',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Usage note (optional)',
              hintText: 'e.g. Inner pocket panels',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.check),
              label: const Text('Link & deduct stock'),
            ),
          ),
        ],
      ),
    );
  }
}
