import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/craft_item.dart';
import '../../models/craft_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/category_icon_avatar.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/condition_badge.dart';
import '../../widgets/empty_state.dart';

class CustomerBrowseScreen extends StatefulWidget {
  const CustomerBrowseScreen({super.key});

  @override
  State<CustomerBrowseScreen> createState() => _CustomerBrowseScreenState();
}

class _CustomerBrowseScreenState extends State<CustomerBrowseScreen> {
  final _searchController = TextEditingController();
  int? _categoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showRequestSheet(CraftItem item) async {
    final qtyController = TextEditingController(text: '1');
    final noteController = TextEditingController();
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Request ${item.name}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Available: ${Formatters.quantity(item.quantity)} ${item.unit}',
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: qtyController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Quantity needed (${item.unit})',
                    errorText: error,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Purpose / note (optional)',
                    hintText: 'e.g. For weekend craft class',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () async {
                    final qty = double.tryParse(qtyController.text.trim());
                    if (qty == null || qty <= 0) {
                      setSheetState(() => error = 'Enter a quantity above 0.');
                      return;
                    }
                    if (qty > item.quantity) {
                      setSheetState(
                        () => error =
                            'Only ${Formatters.quantity(item.quantity)} ${item.unit} available.',
                      );
                      return;
                    }
                    final user = context.read<AuthProvider>().currentUser;
                    if (user == null) return;
                    final now = DateTime.now();
                    await context.read<CraftProvider>().submitRequest(
                          CraftRequest(
                            craftItemId: item.id!,
                            itemName: item.name,
                            unit: item.unit,
                            quantityRequested: qty,
                            customerId: user.id,
                            customerName: user.fullName,
                            note: noteController.text.trim(),
                            createdAt: now,
                            updatedAt: now,
                          ),
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Request submitted for ${item.name}.'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('Submit request'),
                ),
              ],
            ),
          );
        },
      ),
    );

    qtyController.dispose();
    noteController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final query = _searchController.text.trim().toLowerCase();
    final items = provider.items.where((item) {
      if (item.quantity <= 0) return false;
      if (_categoryId != null && item.categoryId != _categoryId) return false;
      if (query.isNotEmpty) {
        return item.name.toLowerCase().contains(query) ||
            item.notes.toLowerCase().contains(query);
      }
      return true;
    }).toList();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Browse supplies')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search available craft materials…',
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
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _categoryId == null,
                    onSelected: (_) => setState(() => _categoryId = null),
                  ),
                ),
                ...provider.categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.name),
                      selected: _categoryId == c.id,
                      onSelected: (sel) =>
                          setState(() => _categoryId = sel ? c.id : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'No matching supplies',
                    message: 'Try a different search term or category.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final item = items[idx];
                      final cat = provider.categoryById(item.categoryId);
                      return CockpitCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CategoryIconAvatar(category: cat, size: 46, iconSize: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      ConditionBadge(condition: item.condition),
                                      Text(
                                        '${Formatters.quantity(item.quantity)} ${item.unit}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () => _showRequestSheet(item),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              child: const Text('Request'),
                            ),
                          ],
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
