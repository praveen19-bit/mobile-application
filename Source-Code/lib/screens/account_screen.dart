import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/utils/craft_route.dart';
import '../providers/auth_provider.dart';
import '../providers/craft_provider.dart';
import '../widgets/cockpit_card.dart';
import '../widgets/cockpit_section_header.dart';
import '../widgets/role_gate.dart';
import 'activity_screen.dart';
import 'admin/user_management_screen.dart';
import 'analytics/analytics_reports_screen.dart';
import 'auth/profile_setup_screen.dart';
import 'notifications/notifications_screen.dart';
import 'parties/parties_screen.dart';
import 'payments/payments_screen.dart';
import 'rto/rto_appointments_screen.dart';
import 'settings_screen.dart';
import 'support/support_hub_screen.dart';
import 'transfers/required_docs_screen.dart';
import 'transfers/transfers_screen.dart';
import 'vault/document_vault_screen.dart';
import 'vehicles/vehicles_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final craft = context.watch<CraftProvider>();
    final user = auth.currentUser;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not signed in')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
        children: [
          CockpitCard(
            useGradient: true,
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: user.role.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: user.role.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(user.role.icon, color: user.role.color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          RoleBadge(role: user.role),
                          if (user.city.isNotEmpty)
                            Text(
                              user.city,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            )
                          else if (user.phone.isNotEmpty)
                            Text(
                              user.phone,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CockpitCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit profile & address'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const ProfileSetupScreen(isEditing: true),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Transfer cases'),
                  subtitle: const Text('Vehicle, buyer, seller, RTO & App ID'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const TransfersScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.directions_car_outlined),
                  title: const Text('Registered vehicles & RC'),
                  subtitle: const Text('Two-wheelers, cars & commercial fleet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const VehiclesScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.bar_chart_rounded),
                  title: const Text('Analytics & reports'),
                  subtitle: const Text('Applications, revenue, agents (PDF / CSV)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const AnalyticsReportsScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Support, chat & FAQs'),
                  subtitle: const Text('Customer-agent chat, tickets & attachments'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const SupportHubScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Alerts & channels'),
                  subtitle: const Text('In-App, Push, SMS & Email notifications'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const NotificationsScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Payments & receipts (Razorpay)'),
                  subtitle: const Text('Service fees, PDF receipts, refunds & history'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const PaymentsScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('RTO visits & calendar slots'),
                  subtitle: const Text('Schedule, reminders, reschedule & cancel'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const RtoAppointmentsScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.checklist_rounded),
                  title: const Text('Required documents checklist'),
                  subtitle: const Text('By vehicle, transfer type, state & RTO'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const RequiredDocsScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.folder_copy_outlined),
                  title: const Text('Document vault'),
                  subtitle: const Text('RC, insurance, ID, address & transfer docs'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const DocumentVaultScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Buyers & Sellers (KYC)'),
                  subtitle: const Text('Contacts, addresses & identity documents'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CraftRoute.push<void>(
                    context,
                    const PartiesScreen(),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: const Text('Vehicle transfer services intro'),
                  subtitle: const Text('Replay welcome walkthrough'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: auth.replayOnboarding,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const CockpitSectionHeader(title: 'Appearance'),
          const SizedBox(height: 8),
          CockpitCard(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('Auto'),
                  icon: Icon(Icons.brightness_auto_outlined),
                ),
              ],
              selected: {craft.themeMode},
              onSelectionChanged: (sel) => craft.setThemeMode(sel.first),
            ),
          ),
          if (user.role.canManageInventory || user.role.canManageUsers) ...[
            const SizedBox(height: 20),
            const CockpitSectionHeader(title: 'Workspace tools'),
            const SizedBox(height: 8),
            CockpitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (user.role.canManageInventory)
                    ListTile(
                      leading: const Icon(Icons.timeline_outlined),
                      title: const Text('Activity ledger'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => CraftRoute.push<void>(
                        context,
                        const ActivityScreen(),
                      ),
                    ),
                  if (user.role.canManageUsers) ...[
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.manage_accounts_outlined),
                      title: const Text('Users & role assignments'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => CraftRoute.push<void>(
                        context,
                        const UserManagementScreen(),
                      ),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Categories & studio settings'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => CraftRoute.push<void>(
                        context,
                        const SettingsScreen(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: auth.signOut,
            icon: Icon(Icons.logout, color: scheme.error),
            label: Text(
              'Sign out',
              style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
