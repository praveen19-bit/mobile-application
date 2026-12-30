import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/app_notification.dart';
import 'package:used_craft_track/services/notification_service.dart';

void main() {
  test('builds multi-channel dispatch honoring preferences', () {
    const prefs = NotificationPreferences(
      inAppEnabled: true,
      pushEnabled: true,
      smsEnabled: false,
      emailEnabled: true,
    );
    final notif = NotificationDispatcher.buildDispatch(
      title: 'Payment Received',
      body: 'Receipt RCPT-2026-10001 ready.',
      category: NotificationCategory.payments,
      preferences: prefs,
      referenceId: 'RCPT-2026-10001',
    );
    expect(notif.channels, contains(NotificationChannel.inApp));
    expect(notif.channels, contains(NotificationChannel.push));
    expect(notif.channels, contains(NotificationChannel.email));
    expect(notif.channels, isNot(contains(NotificationChannel.sms)));
    expect(notif.isRead, isFalse);
    expect(notif.deliveryNote, contains('Push/Email'));
  });
}
