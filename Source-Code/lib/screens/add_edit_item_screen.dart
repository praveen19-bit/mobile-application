import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../models/craft_item.dart';
import '../providers/craft_provider.dart';

class AddEditItemScreen extends StatefulWidget {
  const AddEditItemScreen({super.key, this.existingItem});

  final CraftItem? existingItem;

  @override
  State<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends State<AddEditItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late final TextEditingController _unitController;
  late final TextEditingController _locationController;
  late final TextEditingController _sourceController;
  late final TextEditingController _valueController;
  late final TextEditingController _thresholdController;
  late final TextEditingController _notesController;

  int? _categoryId;
  CraftCondition _condition = CraftCondition.leftover;
  bool _saving = false;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _qtyController = TextEditingController(
      text: item != null ? Formatters.quantity(item.quantity) : '1',
    );
    _unitController = TextEditingController(text: item?.unit ?? 'pcs');
    _locationController = TextEditingController(text: item?.location ?? '');
    _sourceController = TextEditingController(text: item?.source ?? '');
    _valueController = TextEditingController(
      text: item != null && item.estimatedValue > 0
          ? Formatters.quantity(item.estimatedValue)
          : '',
    );
    _thresholdController = TextEditingController(
      text: item != null ? Formatters.quantity(item.minThreshold) : '1',
    );
    _notesController = TextEditingController(text: item?.notes ?? '');
    _categoryId = item?.categoryId;
    _condition = item?.condition ?? CraftCondition.leftover;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _unitController.dispose();
    _locationController.dispose();
    _sourceController.dispose();
    _valueController.dispose();
    _thresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<CraftProvider>();
    final categoryId = _categoryId ??
        (provider.categories.isEmpty ? null : provider.categories.first.id);
    if (categoryId == null) return;

    setState(() => _saving = true);
    try {
      final qty = double.tryParse(_qtyController.text.trim()) ?? 0;
      final value = double.tryParse(_valueController.text.trim()) ?? 0;
      final threshold = double.tryParse(_thresholdController.text.trim()) ?? 1;
      final now = DateTime.now();

      final draft = CraftItem(
        id: widget.existingItem?.id,
        name: _nameController.text.trim(),
        categoryId: categoryId,
        quantity: qty < 0 ? 0 : qty,
        unit: _unitController.text.trim().isEmpty
            ? 'pcs'
            : _unitController.text.trim(),
        condition: _condition,
        location: _locationController.text.trim(),
        source: _sourceController.text.trim(),
        estimatedValue: value < 0 ? 0 : value,
        minThreshold: threshold < 0 ? 0 : threshold,
        notes: _notesController.text.trim(),
        createdAt: widget.existingItem?.createdAt ?? now,
        updatedAt: now,
      );

      if (_isEditing) {
        await provider.updateItem(draft);
      } else {
        await provider.addItem(draft);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save item: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final categories = provider.categories;
    final selectedCatId = _categoryId ??
        (categories.isEmpty ? null : categories.first.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit craft item' : 'Add craft item'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Item name *',
                hintText: 'e.g. Cotton Quilting Scraps',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter an item name.' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: selectedCatId,
              decoration: const InputDecoration(labelText: 'Category *'),
              items: categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Row(
                        children: [
                          Icon(
                            CraftConstants.iconForKey(c.iconKey),
                            size: 18,
                            color: Color(c.colorValue),
                          ),
                          const SizedBox(width: 8),
                          Text(c.name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Quantity *'),
                    validator: (v) {
                      final parsed = double.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 0) {
                        return 'Enter 0 or more';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: const InputDecoration(
                      labelText: 'Unit *',
                      hintText: 'pcs, m, skeins…',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: CraftConstants.commonUnits.map((unit) {
                return ActionChip(
                  label: Text(unit),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _unitController.text = unit),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              'Condition',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CraftCondition.values.map((c) {
                return ChoiceChip(
                  label: Text(c.label),
                  selected: _condition == c,
                  onSelected: (_) => setState(() => _condition = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Storage location',
                hintText: 'e.g. Shelf A · Bin 2',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _sourceController,
              decoration: const InputDecoration(
                labelText: 'Source / origin',
                hintText: 'e.g. Thrift store, leftover from quilt',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _valueController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Unit value (\$)',
                      hintText: '0.00',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _thresholdController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Low-stock alert',
                      hintText: '1',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Color code, fiber content, condition remarks…',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isEditing ? 'Save changes' : 'Save to stash'),
            ),
          ],
        ),
      ),
    );
  }
}
