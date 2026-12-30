import 'package:material_ui/material_ui.dart';

enum NotificationCategory {
  documents('documents', 'Documents', Icons.description_outlined, Color(0xFFF59E0B)),
  payments('payments', 'Payments', Icons.payments_outlined, Color(0xFF34D399)),
  appointments('appointments', 'Appointments', Icons.event_available_outlined, Color(0xFF60A5FA)),
  statusChange('status_change', 'Status', Icons.swap_horiz_rounded, Color(0xFFA78BFA));

  const NotificationCategory(this.dbValue, this.label, this.icon, this.color);

  final String dbValue;
  final String label;
  final IconData icon;
  final Color color;

  static NotificationCategory fromDb(String value) {
    return NotificationCategory.values.firstWhere(
      (c) => c.dbValue == value,
      orElse: () => NotificationCategory.statusChange,
    );
  }
}

enum NotificationChannel {
  inApp('in_app', 'In-App', Icons.notifications_outlined),
  push('push', 'Push', Icons.phone_android_outlined),
  sms('sms', 'SMS', Icons.sms_outlined),
  email('email', 'Email', Icons.email_outlined);

  const NotificationChannel(this.dbValue, this.label, this.icon);

  final String dbValue;
  final String label;
  final IconData icon;

  static NotificationChannel fromDb(String value) {
    return NotificationChannel.values.firstWhere(
      (c) => c.dbValue == value,
      orElse: () => NotificationChannel.inApp,
    );
  }
}

class AppNotification {
  const AppNotification({
    this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.channels,
    this.referenceId = '',
    this.deliveryNote = 'Delivered in-app',
    this.isRead = false,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String body;
  final NotificationCategory category;
  final List<NotificationChannel> channels;
  final String referenceId;
  final String deliveryNote;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({
    int? id,
    String? title,
    String? body,
    NotificationCategory? category,
    List<NotificationChannel>? channels,
    String? referenceId,
    String? deliveryNote,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      channels: channels ?? this.channels,
      referenceId: referenceId ?? this.referenceId,
      deliveryNote: deliveryNote ?? this.deliveryNote,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'body': body,
        'category': category.dbValue,
        'channels': channels.map((c) => c.dbValue).join(','),
        'reference_id': referenceId,
        'delivery_note': deliveryNote,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory AppNotification.fromMap(Map<String, Object?> map) {
    final rawChannels = (map['channels'] as String? ?? 'in_app')
        .split(',')
        .where((s) => s.trim().isNotEmpty)
        .map(NotificationChannel.fromDb)
        .toList();
    return AppNotification(
      id: (map['id'] as num?)?.toInt(),
      title: map['title'] as String? ?? 'Notification',
      body: map['body'] as String? ?? '',
      category: NotificationCategory.fromDb(map['category'] as String? ?? 'status_change'),
      channels: rawChannels.isEmpty ? const [NotificationChannel.inApp] : rawChannels,
      referenceId: map['reference_id'] as String? ?? '',
      deliveryNote: map['delivery_note'] as String? ?? 'Delivered in-app',
      isRead: ((map['is_read'] as num?)?.toInt() ?? 0) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
