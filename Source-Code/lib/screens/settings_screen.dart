import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../models/app_user.dart';
import '../models/category_model.dart';
import '../providers/craft_provider.dart';
import '../widgets/category_icon_avatar.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/role_gate.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameController = TextEditingController();
    var iconKey = CraftConstants.categoryIcons.keys.first;
    var colorValue = CraftConstants.categoryColors.first;

    final created = await showDialog<CraftCategory>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Category name',
                    hintText: 'e.g. Leather & Hardware',
                  ),
                ),
                const SizedBox(height: 16),
                Text('Icon', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: CraftConstants.categoryIcons.entries.map((entry) {
                    final selected = entry.key == iconKey;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setDialogState(() => iconKey = entry.key),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected
                              ? Color(colorValue).withValues(alpha: 0.2)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? Color(colorValue)
                                : Theme.of(ctx).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Icon(entry.value, size: 20),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text('Color', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CraftConstants.categoryColors.map((color) {
                    final selected = color == colorValue;
                    return InkWell(
                      onTap: () => setDialogState(() => colorValue = color),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(color),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: Theme.of(ctx).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                Navigator.of(ctx).pop(
                  CraftCategory(
                    name: name,
                    iconKey: iconKey,
                    colorValue: colorValue,
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    if (created == null || !context.mounted) return;
    try {
      await context.read<CraftProvider>().addCategory(created);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add category: $e')),
        );
      }
    }
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final data = await context.read<CraftProvider>().exportJson();
    final jsonString = const JsonEncoder.withIndent('  ').convert(data);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Studio JSON backup'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonString,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonString));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON backup copied to clipboard.')),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy JSON'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return RoleGate(
      allowedRoles: const {UserRole.admin},
      child: Scaffold(
      appBar: AppBar(title: const Text('Settings & Categories')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Appearance',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {provider.themeMode},
                onSelectionChanged: (sel) => provider.setThemeMode(sel.first),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Categories (${provider.categories.length})',
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showAddCategoryDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < provider.categories.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 68),
                  Builder(builder: (_) {
                    final cat = provider.categories[i];
                    final count = provider.itemCountForCategory(cat.id!);
                    return ListTile(
                      leading: CategoryIconAvatar(category: cat, size: 40, iconSize: 20),
                      title: Text(
                        cat.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('$count item${count == 1 ? '' : 's'}'),
                      trailing: count == 0
                          ? IconButton(
                              tooltip: 'Delete category',
                              onPressed: () async {
                                final ok = await showConfirmDialog(
                                  context,
                                  title: 'Delete "${cat.name}"?',
                                  message: 'Remove this unused category.',
                                );
                                if (!ok) return;
                                await provider.deleteCategory(cat.id!);
                              },
                              icon: const Icon(Icons.delete_outline),
                            )
                          : null,
                    );
                  }),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Data & backup',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.data_object_outlined),
                  title: const Text('Export JSON snapshot'),
                  subtitle: const Text('View or copy all local inventory data'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showExportDialog(context),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.auto_fix_high_outlined),
                  title: const Text('Add sample studio items'),
                  subtitle: const Text('Populate demo supplies and projects'),
                  onTap: () async {
                    await provider.seedSampleData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sample studio data added.')),
                      );
                    }
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(Icons.delete_sweep_outlined, color: scheme.error),
                  title: Text(
                    'Reset studio data',
                    style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Delete all items, projects, and logs'),
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Reset all studio data?',
                      message:
                          'All craft items, projects, and activity logs will be permanently cleared. Default categories will remain.',
                      confirmLabel: 'Reset all',
                    );
                    if (!ok || !context.mounted) return;
                    await provider.clearAllData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Studio data cleared.')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Used Craft Track v1.0.0 · Automotive Cockpit UI · SQLite',
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
