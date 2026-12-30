import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../models/craft_project.dart';
import '../providers/craft_provider.dart';

class AddEditProjectScreen extends StatefulWidget {
  const AddEditProjectScreen({super.key, this.existingProject});

  final CraftProject? existingProject;

  @override
  State<AddEditProjectScreen> createState() => _AddEditProjectScreenState();
}

class _AddEditProjectScreenState extends State<AddEditProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late ProjectStatus _status;
  DateTime? _dueDate;
  bool _saving = false;

  bool get _isEditing => widget.existingProject != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProject;
    _titleController = TextEditingController(text: p?.title ?? '');
    _descController = TextEditingController(text: p?.description ?? '');
    _status = p?.status ?? ProjectStatus.planned;
    _dueDate = p?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<CraftProvider>();
      final now = DateTime.now();
      final project = CraftProject(
        id: widget.existingProject?.id,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        status: _status,
        dueDate: _dueDate,
        createdAt: widget.existingProject?.createdAt ?? now,
        updatedAt: now,
      );
      if (_isEditing) {
        await provider.updateProject(project);
      } else {
        await provider.addProject(project);
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit project' : 'New project'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Project title *',
                hintText: 'e.g. Upcycled Denim Tote',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter a project title.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'What are you making or repurposing?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            Text('Status', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProjectStatus.values.map((status) {
                return ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() => _status = status),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Target date (optional)'),
                subtitle: Text(
                  _dueDate != null
                      ? Formatters.shortDate(_dueDate!)
                      : 'No target date set',
                ),
                trailing: _dueDate != null
                    ? IconButton(
                        tooltip: 'Clear date',
                        onPressed: () => setState(() => _dueDate = null),
                        icon: const Icon(Icons.close),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _pickDueDate,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_isEditing ? 'Save changes' : 'Create project'),
            ),
          ],
        ),
      ),
    );
  }
}
