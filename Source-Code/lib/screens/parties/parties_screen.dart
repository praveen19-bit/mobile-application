import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../models/party_profile.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import 'add_edit_party_screen.dart';
import 'party_detail_screen.dart';

class PartiesScreen extends StatefulWidget {
  const PartiesScreen({super.key});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> {
  final _searchController = TextEditingController();
  PartyType? _typeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final query = _searchController.text.trim().toLowerCase();
    final filtered = provider.parties.where((p) {
      if (_typeFilter != null && p.partyType != _typeFilter) return false;
      if (query.isNotEmpty) {
        return p.fullName.toLowerCase().contains(query) ||
            p.phone.toLowerCase().contains(query) ||
            p.email.toLowerCase().contains(query) ||
            p.city.toLowerCase().contains(query);
      }
      return true;
    }).toList();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Buyers & Sellers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            CraftRoute.push<void>(context, const AddEditPartyScreen()),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add profile'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search name, phone, email, or city…',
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
                    label: Text('All (${provider.parties.length})'),
                    selected: _typeFilter == null,
                    onSelected: (_) => setState(() => _typeFilter = null),
                  ),
                ),
                ...PartyType.values.map((t) {
                  final count =
                      provider.parties.where((p) => p.partyType == t).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${t.label} ($count)'),
                      selected: _typeFilter == t,
                      onSelected: (sel) =>
                          setState(() => _typeFilter = sel ? t : null),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline,
                    title: 'No matching profiles',
                    message:
                        'Store buyer & seller contacts, addresses, and identity documents for vehicle transfers.',
                    actionLabel: 'Add profile',
                    onAction: () => CraftRoute.push<void>(
                      context,
                      const AddEditPartyScreen(),
                    ),
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final p = filtered[idx];
                      return RepaintBoundary(
                        child: CockpitCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => CraftRoute.push<void>(
                            context,
                            PartyDetailScreen(partyId: p.id!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color:
                                          p.partyType.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(
                                      p.partyType.icon,
                                      color: p.partyType.color,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${p.phone}${p.city.isNotEmpty ? ' · ${p.city}' : ''}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.idDocStatus.color
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      p.idDocStatus.label.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: p.idDocStatus.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    p.partyType.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.partyType.color,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${p.idDocType.label}: ${p.maskedDocNumber}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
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
