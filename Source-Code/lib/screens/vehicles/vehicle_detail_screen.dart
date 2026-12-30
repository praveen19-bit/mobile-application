import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/vehicle.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/confirm_dialog.dart';
import 'register_vehicle_screen.dart';

class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final int vehicleId;

  Future<void> _copy(BuildContext context, String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label copied.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final vehicle = provider.vehicleById(vehicleId);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (vehicle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Vehicle RC')),
        body: const Center(child: Text('Vehicle record not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(vehicle.regNumber),
        actions: [
          IconButton(
            tooltip: 'Edit vehicle',
            onPressed: () => CraftRoute.push<void>(
              context,
              RegisterVehicleScreen(existingVehicle: vehicle),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete vehicle',
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete "${vehicle.regNumber}"?',
                message: 'Remove this vehicle and its RC record permanently.',
              );
              if (!ok || !context.mounted) return;
              await provider.deleteVehicle(vehicleId);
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
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: vehicle.type.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        vehicle.type.icon,
                        color: vehicle.type.color,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle.displayName,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${vehicle.type.label} · ${vehicle.year} · ${vehicle.fuelType.label}',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<RcStatus>(
                  segments: const [
                    ButtonSegment(value: RcStatus.pending, label: Text('Pending')),
                    ButtonSegment(value: RcStatus.verified, label: Text('Verified')),
                    ButtonSegment(value: RcStatus.flagged, label: Text('Flagged')),
                  ],
                  selected: {vehicle.rcStatus},
                  onSelectionChanged: (sel) {
                    provider.updateVehicle(vehicle.copyWith(rcStatus: sel.first));
                  },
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
                Text(
                  'RC & IDENTIFICATION NUMBERS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _IdRow(
                  label: 'Registration plate',
                  value: vehicle.regNumber,
                  onCopy: () => _copy(context, 'Registration plate', vehicle.regNumber),
                ),
                _IdRow(
                  label: 'RC certificate #',
                  value: vehicle.rcNumber,
                  onCopy: () => _copy(context, 'RC number', vehicle.rcNumber),
                ),
                _IdRow(
                  label: 'Chassis / VIN',
                  value: vehicle.chassisNumber,
                  onCopy: () => _copy(context, 'Chassis number', vehicle.chassisNumber),
                ),
                _IdRow(
                  label: 'Engine number',
                  value: vehicle.engineNumber,
                  onCopy: () => _copy(context, 'Engine number', vehicle.engineNumber),
                ),
                const Divider(height: 20),
                _IdRow(
                  label: 'RC valid until',
                  value: vehicle.rcExpiryDate != null
                      ? Formatters.shortDate(vehicle.rcExpiryDate!)
                      : 'Not set',
                ),
                _IdRow(
                  label: 'Insurance valid until',
                  value: vehicle.insuranceExpiryDate != null
                      ? Formatters.shortDate(vehicle.insuranceExpiryDate!)
                      : 'Not set',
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
                Text(
                  'REGISTERED OWNER',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _IdRow(label: 'Owner name', value: vehicle.ownerName),
                _IdRow(
                  label: 'Phone',
                  value: vehicle.ownerPhone.isEmpty
                      ? 'Not provided'
                      : vehicle.ownerPhone,
                ),
                if (vehicle.notes.isNotEmpty) ...[
                  const Divider(height: 20),
                  Text(
                    vehicle.notes,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IdRow extends StatelessWidget {
  const _IdRow({
    required this.label,
    required this.value,
    this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback? onCopy;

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
          if (onCopy != null) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: onCopy,
              tooltip: 'Copy',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.copy, size: 15, color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
