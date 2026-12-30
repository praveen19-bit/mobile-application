import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/rto_appointment.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import 'schedule_visit_screen.dart';

class RtoAppointmentsScreen extends StatefulWidget {
  const RtoAppointmentsScreen({super.key});

  @override
  State<RtoAppointmentsScreen> createState() => _RtoAppointmentsScreenState();
}

class _RtoAppointmentsScreenState extends State<RtoAppointmentsScreen> {
  String _filter = 'upcoming';

  Future<void> _cancelWithReason(RtoAppointment appt) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel RTO visit?'),
        content: TextField(
          controller: reasonController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Cancellation reason (optional)',
            hintText: 'e.g. Pending original NOC',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep visit'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(reasonController.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Cancel visit'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || !mounted) return;
    await context.read<CraftProvider>().cancelAppointment(
          appointment: appt,
          reason: reason,
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final list = switch (_filter) {
      'upcoming' => provider.appointments.where((a) => a.isActive).toList(),
      'completed' => provider.appointments
          .where((a) => a.status == AppointmentStatus.completed)
          .toList(),
      'cancelled' => provider.appointments
          .where((a) => a.status == AppointmentStatus.cancelled)
          .toList(),
      _ => provider.appointments,
    };
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('RTO visits & slots')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            CraftRoute.push<void>(context, const ScheduleVisitScreen()),
        icon: const Icon(Icons.event_available),
        label: const Text('Schedule visit'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in const [
                  ('upcoming', 'Upcoming'),
                  ('completed', 'Completed'),
                  ('cancelled', 'Cancelled'),
                  ('all', 'All'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filter == f.$1,
                      onSelected: (_) => setState(() => _filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.event_outlined,
                    title: 'No RTO visits scheduled',
                    message:
                        'Book calendar slots, enable reminders, and reschedule or cancel anytime.',
                    actionLabel: 'Schedule visit',
                    onAction: () => CraftRoute.push<void>(
                      context,
                      const ScheduleVisitScreen(),
                    ),
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final appt = list[idx];
                      return RepaintBoundary(
                        child: CockpitCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: appt.isActive
                              ? appt.status.color.withValues(alpha: 0.35)
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: appt.status.color
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      appt.timeSlot,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: appt.status.color,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          Formatters.shortDate(appt.visitDate),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Text(
                                          appt.rtoOffice,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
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
                                      color: appt.status.color
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      appt.status.label.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: appt.status.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${appt.applicationId} · ${appt.vehicleLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    appt.reminderEnabled
                                        ? Icons.notifications_active_outlined
                                        : Icons.notifications_off_outlined,
                                    size: 14,
                                    color: appt.reminderEnabled
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Reminder: ${appt.reminderLabel}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (appt.rescheduleCount > 0) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '· Rescheduled ${appt.rescheduleCount}x',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (appt.cancellationReason.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Cancelled: ${appt.cancellationReason}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.error,
                                  ),
                                ),
                              ],
                              if (appt.isActive) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.tonal(
                                        onPressed: () => CraftRoute.push<void>(
                                          context,
                                          ScheduleVisitScreen(
                                            rescheduling: appt,
                                          ),
                                        ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Reschedule'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () =>
                                            provider.updateAppointment(
                                          appt.copyWith(
                                            status: AppointmentStatus.completed,
                                          ),
                                        ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Done'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.outlined(
                                      tooltip: 'Cancel visit',
                                      onPressed: () => _cancelWithReason(appt),
                                      icon: Icon(
                                        Icons.close,
                                        color: scheme.error,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
