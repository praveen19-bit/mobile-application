import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/app_notification.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationCategory? _categoryFilter;
  bool _unreadOnly = false;

  void _openChannelPrefs() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer<CraftProvider>(
        builder: (ctx, provider, _) {
          final prefs = provider.notificationPreferences;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alert channels',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'In-App delivers immediately. Push, SMS & Email are queued until backend gateways (FCM / Twilio / SMTP) are connected.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('In-App Alerts'),
                  value: prefs.inAppEnabled,
                  onChanged: (v) => provider.updateNotificationPreferences(
                    prefs.copyWith(inAppEnabled: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.phone_android_outlined),
                  title: const Text('Push Notifications'),
                  value: prefs.pushEnabled,
                  onChanged: (v) => provider.updateNotificationPreferences(
                    prefs.copyWith(pushEnabled: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.sms_outlined),
                  title: const Text('SMS Alerts'),
                  value: prefs.smsEnabled,
                  onChanged: (v) => provider.updateNotificationPreferences(
                    prefs.copyWith(smsEnabled: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.email_outlined),
                  title: const Text('Email Alerts'),
                  value: prefs.emailEnabled,
                  onChanged: (v) => provider.updateNotificationPreferences(
                    prefs.copyWith(emailEnabled: v),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final list = provider.notifications.where((n) {
      if (_unreadOnly && n.isRead) return false;
      if (_categoryFilter != null && n.category != _categoryFilter) return false;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts & notifications'),
        actions: [
          if (provider.unreadNotificationCount > 0)
            IconButton(
              tooltip: 'Mark all read',
              onPressed: provider.markAllNotificationsRead,
              icon: const Icon(Icons.done_all),
            ),
          IconButton(
            tooltip: 'Channel settings',
            onPressed: _openChannelPrefs,
            icon: const Icon(Icons.tune_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _categoryFilter == null && !_unreadOnly,
                    onSelected: (_) => setState(() {
                      _categoryFilter = null;
                      _unreadOnly = false;
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('Unread (${provider.unreadNotificationCount})'),
                    selected: _unreadOnly,
                    onSelected: (v) => setState(() => _unreadOnly = v),
                  ),
                ),
                ...NotificationCategory.values.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.label),
                      selected: _categoryFilter == c,
                      onSelected: (sel) =>
                          setState(() => _categoryFilter = sel ? c : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.notifications_none,
                    title: 'All caught up',
                    message:
                        'Alerts for documents, payments, appointments, and transfer status changes appear here.',
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final n = list[idx];
                      return RepaintBoundary(
                        child: CockpitCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: !n.isRead
                              ? n.category.color.withValues(alpha: 0.45)
                              : null,
                          onTap: !n.isRead
                              ? () => provider.markNotificationRead(n.id!)
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: n.category.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  n.category.icon,
                                  color: n.category.color,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            n.title,
                                            style: TextStyle(
                                              fontWeight: n.isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w800,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        if (!n.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: n.category.color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      n.body,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: n.channels
                                          .map(
                                            (ch) => Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: scheme.surfaceContainerLow,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                ch.label,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${Formatters.relativeTime(n.createdAt)} · ${n.deliveryNote}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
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
