import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/rto_appointment.dart';
import '../../models/transfer_case.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';

class ScheduleVisitScreen extends StatefulWidget {
  const ScheduleVisitScreen({
    super.key,
    this.rescheduling,
    this.initialCase,
  });

  final RtoAppointment? rescheduling;
  final TransferCase? initialCase;

  @override
  State<ScheduleVisitScreen> createState() => _ScheduleVisitScreenState();
}

class _ScheduleVisitScreenState extends State<ScheduleVisitScreen> {
  late DateTime _selectedDate;
  late String _selectedSlot;
  late bool _reminderEnabled;
  late int _reminderMinutes;
  late final TextEditingController _rtoController;
  late final TextEditingController _counterController;
  int? _caseId;
  bool _saving = false;

  bool get _isRescheduling => widget.rescheduling != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.rescheduling;
    final initialCase = widget.initialCase;

    _selectedDate = existing?.visitDate ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    _selectedSlot = existing?.timeSlot ?? RtoAppointment.standardSlots[1];
    _reminderEnabled = existing?.reminderEnabled ?? true;
    _reminderMinutes = existing?.reminderMinutesBefore ?? 60;
    _rtoController = TextEditingController(
      text: existing?.rtoOffice ??
          initialCase?.rtoOffice ??
          'TN-37 Coimbatore North',
    );
    _counterController = TextEditingController(
      text: existing?.counterNote ?? '',
    );
    _caseId = existing?.transferCaseId ?? initialCase?.id;
  }

  @override
  void dispose() {
    _rtoController.dispose();
    _counterController.dispose();
    super.dispose();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    final rto = _rtoController.text.trim();
    if (rto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the RTO office.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final provider = context.read<CraftProvider>();
      if (_isRescheduling) {
        await provider.rescheduleAppointment(
          appointment: widget.rescheduling!,
          newDate: _selectedDate,
          newSlot: _selectedSlot,
          reminderEnabled: _reminderEnabled,
          reminderMinutesBefore: _reminderMinutes,
        );
      } else {
        final tc = _caseId != null ? provider.transferById(_caseId!) : null;
        final now = DateTime.now();
        await provider.addAppointment(
          RtoAppointment(
            transferCaseId: tc?.id,
            applicationId: tc?.applicationId ?? 'WALK-IN',
            vehicleLabel: tc?.vehicleLabel ?? 'General RTO Visit',
            rtoOffice: rto,
            visitDate: _selectedDate,
            timeSlot: _selectedSlot,
            reminderEnabled: _reminderEnabled,
            reminderMinutesBefore: _reminderMinutes,
            status: AppointmentStatus.scheduled,
            counterNote: _counterController.text.trim(),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final rtoText = _rtoController.text.trim().toLowerCase();

    final bookedSlots = provider.appointments
        .where(
          (a) =>
              a.isActive &&
              a.id != widget.rescheduling?.id &&
              _sameDay(a.visitDate, _selectedDate) &&
              a.rtoOffice.trim().toLowerCase() == rtoText,
        )
        .map((a) => a.timeSlot)
        .toSet();

    final today = DateTime.now();
    final quickDays = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isRescheduling ? 'Reschedule visit' : 'Schedule RTO visit'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (!_isRescheduling && provider.transferCases.isNotEmpty) ...[
            CockpitCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LINK TRANSFER CASE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: _caseId,
                    decoration: const InputDecoration(
                      labelText: 'Application ID (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('General / walk-in visit'),
                      ),
                      ...provider.transferCases.map(
                        (tc) => DropdownMenuItem<int?>(
                          value: tc.id,
                          child: Text(
                            '${tc.applicationId} · ${tc.vehicleLabel}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _caseId = v;
                        if (v != null) {
                          final tc = provider.transferById(v);
                          if (tc != null) _rtoController.text = tc.rtoOffice;
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DATE & CALENDAR SLOTS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _rtoController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'RTO office *',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      Formatters.shortDate(_selectedDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: const Text('Calendar'),
                    ),
                  ],
                ),
                SizedBox(
                  height: 58,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: quickDays.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (ctx, i) {
                      final d = quickDays[i];
                      final selected = _sameDay(d, _selectedDate);
                      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selectedDate = d),
                        child: Container(
                          width: 54,
                          decoration: BoxDecoration(
                            color: selected
                                ? scheme.primary
                                : scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                days[d.weekday - 1],
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                '${d.day}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: RtoAppointment.standardSlots.map((slot) {
                    final booked = bookedSlots.contains(slot);
                    final selected = _selectedSlot == slot && !booked;
                    return ChoiceChip(
                      label: Text(booked ? '$slot (Booked)' : slot),
                      selected: selected,
                      onSelected: booked
                          ? null
                          : (_) => setState(() => _selectedSlot = slot),
                    );
                  }).toList(),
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Appointment reminder',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _reminderEnabled
                        ? 'Notify before slot (in-app / local schedule)'
                        : 'Reminders muted',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  value: _reminderEnabled,
                  onChanged: (v) => setState(() => _reminderEnabled = v),
                ),
                if (_reminderEnabled) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: RtoAppointment.reminderOptions.map((opt) {
                      return ChoiceChip(
                        label: Text(opt.$2),
                        selected: _reminderMinutes == opt.$1,
                        onSelected: (_) =>
                            setState(() => _reminderMinutes = opt.$1),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _counterController,
                  decoration: const InputDecoration(
                    labelText: 'Counter / desk note (optional)',
                    hintText: 'e.g. Counter 3 · Bring original RC & ID',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: Icon(_isRescheduling ? Icons.event_repeat : Icons.check),
            label: Text(
              _isRescheduling ? 'Confirm reschedule' : 'Book RTO slot',
            ),
          ),
        ],
      ),
    );
  }
}
