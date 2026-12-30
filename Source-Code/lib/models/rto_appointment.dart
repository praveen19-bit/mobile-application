import 'package:material_ui/material_ui.dart';

enum AppointmentStatus {
  scheduled('scheduled', 'Scheduled', Color(0xFF60A5FA), Icons.event_available_outlined),
  rescheduled('rescheduled', 'Rescheduled', Color(0xFFF59E0B), Icons.event_repeat_outlined),
  completed('completed', 'Completed', Color(0xFF34D399), Icons.check_circle_outline),
  cancelled('cancelled', 'Cancelled', Color(0xFFF87171), Icons.event_busy_outlined);

  const AppointmentStatus(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static AppointmentStatus fromDb(String value) {
    return AppointmentStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => AppointmentStatus.scheduled,
    );
  }
}

class RtoAppointment {
  const RtoAppointment({
    this.id,
    this.transferCaseId,
    required this.applicationId,
    required this.vehicleLabel,
    required this.rtoOffice,
    required this.visitDate,
    required this.timeSlot,
    this.reminderEnabled = true,
    this.reminderMinutesBefore = 60,
    this.status = AppointmentStatus.scheduled,
    this.counterNote = '',
    this.cancellationReason = '',
    this.rescheduleCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  static const List<String> standardSlots = [
    '09:30 AM',
    '10:30 AM',
    '11:30 AM',
    '02:00 PM',
    '03:30 PM',
    '04:30 PM',
  ];

  static const List<(int, String)> reminderOptions = [
    (30, '30 min'),
    (60, '1 hour'),
    (180, '3 hours'),
    (1440, '1 day'),
  ];

  final int? id;
  final int? transferCaseId;
  final String applicationId;
  final String vehicleLabel;
  final String rtoOffice;
  final DateTime visitDate;
  final String timeSlot;
  final bool reminderEnabled;
  final int reminderMinutesBefore;
  final AppointmentStatus status;
  final String counterNote;
  final String cancellationReason;
  final int rescheduleCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isActive =>
      status == AppointmentStatus.scheduled ||
      status == AppointmentStatus.rescheduled;

  String get reminderLabel {
    if (!reminderEnabled) return 'Off';
    if (reminderMinutesBefore >= 1440) return '1 day before';
    if (reminderMinutesBefore >= 60) {
      return '${reminderMinutesBefore ~/ 60}h before';
    }
    return '${reminderMinutesBefore}m before';
  }

  RtoAppointment copyWith({
    int? id,
    int? transferCaseId,
    String? applicationId,
    String? vehicleLabel,
    String? rtoOffice,
    DateTime? visitDate,
    String? timeSlot,
    bool? reminderEnabled,
    int? reminderMinutesBefore,
    AppointmentStatus? status,
    String? counterNote,
    String? cancellationReason,
    int? rescheduleCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RtoAppointment(
      id: id ?? this.id,
      transferCaseId: transferCaseId ?? this.transferCaseId,
      applicationId: applicationId ?? this.applicationId,
      vehicleLabel: vehicleLabel ?? this.vehicleLabel,
      rtoOffice: rtoOffice ?? this.rtoOffice,
      visitDate: visitDate ?? this.visitDate,
      timeSlot: timeSlot ?? this.timeSlot,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      status: status ?? this.status,
      counterNote: counterNote ?? this.counterNote,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      rescheduleCount: rescheduleCount ?? this.rescheduleCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'transfer_case_id': transferCaseId,
        'application_id': applicationId,
        'vehicle_label': vehicleLabel,
        'rto_office': rtoOffice,
        'visit_date': visitDate.toIso8601String(),
        'time_slot': timeSlot,
        'reminder_enabled': reminderEnabled ? 1 : 0,
        'reminder_minutes_before': reminderMinutesBefore,
        'status': status.dbValue,
        'counter_note': counterNote,
        'cancellation_reason': cancellationReason,
        'reschedule_count': rescheduleCount,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory RtoAppointment.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return RtoAppointment(
      id: (map['id'] as num?)?.toInt(),
      transferCaseId: (map['transfer_case_id'] as num?)?.toInt(),
      applicationId: map['application_id'] as String? ?? '',
      vehicleLabel: map['vehicle_label'] as String? ?? '',
      rtoOffice: map['rto_office'] as String? ?? '',
      visitDate: DateTime.tryParse(map['visit_date'] as String? ?? '') ?? now,
      timeSlot: map['time_slot'] as String? ?? '10:30 AM',
      reminderEnabled: ((map['reminder_enabled'] as num?)?.toInt() ?? 1) == 1,
      reminderMinutesBefore:
          (map['reminder_minutes_before'] as num?)?.toInt() ?? 60,
      status: AppointmentStatus.fromDb(map['status'] as String? ?? 'scheduled'),
      counterNote: map['counter_note'] as String? ?? '',
      cancellationReason: map['cancellation_reason'] as String? ?? '',
      rescheduleCount: (map['reschedule_count'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
