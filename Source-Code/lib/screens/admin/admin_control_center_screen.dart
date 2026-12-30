import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/craft_route.dart';
import '../../models/app_user.dart';
import '../../models/payment_transaction.dart';
import '../../models/vault_document.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/cockpit_section_header.dart';
import '../../widgets/role_gate.dart';
import '../../widgets/telemetry_metric.dart';
import '../analytics/analytics_reports_screen.dart';
import '../notifications/notifications_screen.dart';
import '../payments/payments_screen.dart';
import '../settings_screen.dart';
import '../support/support_hub_screen.dart';
import '../transfers/transfers_screen.dart';
import '../vault/document_vault_screen.dart';
import 'security_audit_screen.dart';
import 'user_management_screen.dart';

class AdminControlCenterScreen extends StatefulWidget {
  const AdminControlCenterScreen({super.key});

  @override
  State<AdminControlCenterScreen> createState() =>
      _AdminControlCenterScreenState();
}

class _AdminControlCenterScreenState extends State<AdminControlCenterScreen> {
  static const String _pricingPrefix = 'uct_price_';
  static const String _maintenanceKey = 'uct_maintenance_mode';

  bool _maintenanceMode = false;
  final Map<String, double> _pricing = {
    'two_wheeler': 1200,
    'car': 2500,
    'commercial': 4200,
    'inter_state_noc': 1800,
    'hypothecation': 1500,
    'duplicate_rc': 1600,
    'express_pickup': 499,
    'gst_percent': 18,
  };

  static const Map<String, String> _pricingLabels = {
    'two_wheeler': 'Two-Wheeler Transfer (₹)',
    'car': 'Car Transfer (₹)',
    'commercial': 'Commercial Vehicle Transfer (₹)',
    'inter_state_noc': 'Inter-State NOC Fee (₹)',
    'hypothecation': 'Hypothecation Removal (₹)',
    'duplicate_rc': 'Duplicate RC Service (₹)',
    'express_pickup': 'Doorstep Pickup & Courier (₹)',
    'gst_percent': 'Platform GST (%)',
  };

  @override
  void initState() {
    super.initState();
    _loadPlatformConfig();
  }

  Future<void> _loadPlatformConfig() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _maintenanceMode = prefs.getBool(_maintenanceKey) ?? false;
      for (final key in _pricing.keys.toList()) {
        final saved = prefs.getDouble('$_pricingPrefix$key');
        if (saved != null) _pricing[key] = saved;
      }
    });
  }

  Future<void> _toggleMaintenance(bool value) async {
    setState(() => _maintenanceMode = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_maintenanceKey, value);
  }

  Future<void> _editPrice(String key) async {
    final ctrl = TextEditingController(
      text: _pricing[key]!.toStringAsFixed(0),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_pricingLabels[key]!),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: key == 'gst_percent' ? 'Percentage (%)' : 'Amount (₹)',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.trim());
              if (val == null || val < 0) return;
              Navigator.of(ctx).pop(val);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null) return;
    setState(() => _pricing[key] = updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('$_pricingPrefix$key', updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated ${_pricingLabels[key]}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final craft = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;

    final userCount = auth.users.length;
    final agentCount =
        auth.users.where((u) => u.role == UserRole.agent).length;
    final appCount = craft.transferCases.length;
    final pendingDocs = craft.documents
        .where((d) => d.status != VaultDocStatus.verified)
        .length;

    return RoleGate(
      allowedRoles: const {UserRole.admin},
      child: Scaffold(
        appBar: AppBar(title: const Text('Admin control center')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
          children: [
            Row(
              children: [
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Users / Agents',
                    value: '$userCount / $agentCount',
                    icon: Icons.people_outline,
                    accent: scheme.secondary,
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const UserManagementScreen(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Applications',
                    value: '$appCount',
                    icon: Icons.swap_horiz_rounded,
                    accent: scheme.tertiary,
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const TransfersScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Pending docs',
                    value: '$pendingDocs',
                    icon: Icons.description_outlined,
                    accent: pendingDocs > 0 ? scheme.error : scheme.secondary,
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const DocumentVaultScreen(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Collected',
                    value: PaymentTransaction.formatInr(craft.totalCollectedInr),
                    icon: Icons.payments_outlined,
                    accent: scheme.primary,
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const PaymentsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const CockpitSectionHeader(title: 'Operations modules'),
            const SizedBox(height: 8),
            CockpitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _NavTile(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Users & agents',
                    subtitle: 'Assign Customer, Agent, or Admin roles; suspend accounts',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const UserManagementScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Transfer applications',
                    subtitle: 'Oversee cases, lifecycles & printable Form 29/30',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const TransfersScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.folder_copy_outlined,
                    title: 'Documents & OCR review',
                    subtitle: 'Audit RC, insurance, ID, address proof & flagged scans',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const DocumentVaultScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.payments_outlined,
                    title: 'Payments, receipts & refunds',
                    subtitle: 'Razorpay history, partial/full refunds & PDF receipts',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const PaymentsScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.bar_chart_rounded,
                    title: 'Analytics & downloadable reports',
                    subtitle: 'Application, completion, revenue & agent stats (PDF / CSV)',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const AnalyticsReportsScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.support_agent_outlined,
                    title: 'Support tickets & chat',
                    subtitle: 'Review escalations, attachments & FAQs',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const SupportHubScreen(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const CockpitSectionHeader(title: 'Service pricing & fees'),
            const SizedBox(height: 8),
            CockpitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < _pricingLabels.entries.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 16),
                    Builder(builder: (_) {
                      final entry = _pricingLabels.entries.elementAt(i);
                      final val = _pricing[entry.key] ?? 0;
                      final display = entry.key == 'gst_percent'
                          ? '${val.toStringAsFixed(val == val.roundToDouble() ? 0 : 1)}%'
                          : PaymentTransaction.formatInr(val);
                      return ListTile(
                        title: Text(
                          entry.value,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              display,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.edit_outlined, size: 16),
                          ],
                        ),
                        onTap: () => _editPrice(entry.key),
                      );
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            const CockpitSectionHeader(title: 'Platform settings'),
            const SizedBox(height: 8),
            CockpitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.construction_outlined,
                      color: _maintenanceMode ? scheme.error : null,
                    ),
                    title: const Text('Maintenance mode'),
                    subtitle: const Text('Pause new customer bookings temporarily'),
                    value: _maintenanceMode,
                    onChanged: _toggleMaintenance,
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.policy_outlined,
                    title: 'Security, permissions & audit logs',
                    subtitle: 'RBAC matrix, encryption guards & immutable log stream',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const SecurityAuditScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.notifications_outlined,
                    title: 'Alert channels & templates',
                    subtitle: 'Configure In-App, Push, SMS & Email delivery',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const NotificationsScreen(),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  _NavTile(
                    icon: Icons.settings_outlined,
                    title: 'System, categories & backup',
                    subtitle: 'Theme, categories, JSON export & reset data',
                    onTap: () => CraftRoute.push<void>(
                      context,
                      const SettingsScreen(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
