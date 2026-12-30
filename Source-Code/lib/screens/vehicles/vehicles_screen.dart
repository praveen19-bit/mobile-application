import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/vehicle.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import 'register_vehicle_screen.dart';
import 'vehicle_detail_screen.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final _searchController = TextEditingController();
  VehicleType? _typeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final query = _searchController.text.trim().toLowerCase();
    final filtered = provider.vehicles.where((v) {
      if (_typeFilter != null && v.type != _typeFilter) return false;
      if (query.isNotEmpty) {
        return v.regNumber.toLowerCase().contains(query) ||
            v.rcNumber.toLowerCase().contains(query) ||
            v.make.toLowerCase().contains(query) ||
            v.model.toLowerCase().contains(query) ||
            v.ownerName.toLowerCase().contains(query) ||
            v.chassisNumber.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Registered vehicles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            CraftRoute.push<void>(context, const RegisterVehicleScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Register vehicle'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search plate, RC, VIN, make, or owner…',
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
                    label: Text('All (${provider.vehicles.length})'),
                    selected: _typeFilter == null,
                    onSelected: (_) => setState(() => _typeFilter = null),
                  ),
                ),
                ...VehicleType.values.map((t) {
                  final count =
                      provider.vehicles.where((v) => v.type == t).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(t.icon, size: 16, color: t.color),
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
                    icon: Icons.directions_car_outlined,
                    title: 'No matching vehicles',
                    message:
                        'Register two-wheelers, cars, and commercial vehicles with RC and VIN identification details.',
                    actionLabel: 'Register vehicle',
                    onAction: () => CraftRoute.push<void>(
                      context,
                      const RegisterVehicleScreen(),
                    ),
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final v = filtered[idx];
                      return CockpitCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: v.isRcExpired
                            ? scheme.error.withValues(alpha: 0.45)
                            : v.isRcExpiringSoon
                                ? scheme.primary.withValues(alpha: 0.45)
                                : null,
                        onTap: () => CraftRoute.push<void>(
                          context,
                          VehicleDetailScreen(vehicleId: v.id!),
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
                                    color: v.type.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    v.type.icon,
                                    color: v.type.color,
                                    size: 23,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${v.regNumber} · ${v.year} · ${v.fuelType.label}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                          color: scheme.onSurfaceVariant,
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
                                    color:
                                        v.rcStatus.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    v.rcStatus.label.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: v.rcStatus.color,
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
                                Expanded(
                                  child: Text(
                                    'RC: ${v.rcNumber}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  v.ownerName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            if (v.rcExpiryDate != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                v.isRcExpired
                                    ? 'RC expired ${Formatters.shortDate(v.rcExpiryDate!)}'
                                    : v.isRcExpiringSoon
                                        ? 'RC expiring soon · ${Formatters.shortDate(v.rcExpiryDate!)}'
                                        : 'RC valid until ${Formatters.shortDate(v.rcExpiryDate!)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: v.isRcExpired
                                      ? scheme.error
                                      : v.isRcExpiringSoon
                                          ? scheme.primary
                                          : scheme.secondary,
                                ),
                              ),
                            ],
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
