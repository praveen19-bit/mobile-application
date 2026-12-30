import '../models/app_notification.dart';

class NotificationPreferences {
  const NotificationPreferences({
    this.inAppEnabled = true,
    this.pushEnabled = true,
    this.smsEnabled = true,
    this.emailEnabled = true,
  });

  final bool inAppEnabled;
  final bool pushEnabled;
  final bool smsEnabled;
  final bool emailEnabled;

  List<NotificationChannel> get activeChannels => [
        if (inAppEnabled) NotificationChannel.inApp,
        if (pushEnabled) NotificationChannel.push,
        if (smsEnabled) NotificationChannel.sms,
        if (emailEnabled) NotificationChannel.email,
      ];

  NotificationPreferences copyWith({
    bool? inAppEnabled,
    bool? pushEnabled,
    bool? smsEnabled,
    bool? emailEnabled,
  }) {
    return NotificationPreferences(
      inAppEnabled: inAppEnabled ?? this.inAppEnabled,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
    );
  }
}

/// Pluggable multi-channel alert dispatcher.
///
/// Replace with FCM (Push), Twilio/MSG91 (SMS), and Resend/SMTP (Email)
/// backend endpoints for live external delivery in production.
abstract final class NotificationDispatcher {
  static AppNotification buildDispatch({
    required String title,
    required String body,
    required NotificationCategory category,
    required NotificationPreferences preferences,
    String referenceId = '',
  }) {
    final channels = preferences.activeChannels.isEmpty
        ? const [NotificationChannel.inApp]
        : preferences.activeChannels;
    final external = channels
        .where((c) => c != NotificationChannel.inApp)
        .map((c) => c.label)
        .toList();
    final deliveryNote = external.isEmpty
        ? 'Delivered in-app'
        : 'In-app delivered · ${external.join('/')} queued (connect backend)';

    return AppNotification(
      title: title,
      body: body,
      category: category,
      channels: channels,
      referenceId: referenceId,
      deliveryNote: deliveryNote,
      isRead: false,
      createdAt: DateTime.now(),
    );
  }
}
