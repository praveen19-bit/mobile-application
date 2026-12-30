import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/app_user.dart';
import '../../models/security_audit_log.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/cockpit_section_header.dart';
import '../../widgets/role_gate.dart';

class SecurityAuditScreen extends StatefulWidget {
  const SecurityAuditScreen({super.key});

  @override
  State<SecurityAuditScreen> createState() => _SecurityAuditScreenState();
}

class _SecurityAuditScreenState extends State<SecurityAuditScreen> {
  AuditSeverity? _severityFilter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final logs = _severityFilter == null
        ? provider.auditLogs
        : provider.auditLogs.where((l) => l.severity == _severityFilter).toList();

    return RoleGate(
      allowedRoles: const {UserRole.admin},
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Security & audit logs'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Audit Logs', icon: Icon(Icons.policy_outlined, size: 18)),
                Tab(text: 'Permissions', icon: Icon(Icons.admin_panel_settings_outlined, size: 18)),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              // TAB 1: Audit Logs & Protection Status
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
                children: [
                  CockpitCard(
                    useGradient: true,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ACTIVE PROTECTIONS',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: scheme.secondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _GuardChip('Encrypt-then-MAC'),
                            _GuardChip('Salted SHA-256 Auth'),
                            _GuardChip('Input Sanitizer'),
                            _GuardChip('Rate Limiter'),
                            _GuardChip('File Allowlist'),
                            _GuardChip('RoleGate RBAC'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Production note: pair with Android Keystore / iOS Keychain (flutter_secure_storage) and server-side RBAC + TLS pinning.',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('All (${provider.auditLogs.length})'),
                            selected: _severityFilter == null,
                            onSelected: (_) =>
                                setState(() => _severityFilter = null),
                          ),
                        ),
                        ...AuditSeverity.values.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(s.label),
                              selected: _severityFilter == s,
                              onSelected: (sel) =>
                                  setState(() => _severityFilter = sel ? s : null),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (logs.isEmpty)
                    CockpitCard(
                      child: Text(
                        'No audit events match this severity filter.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  else
                    ...logs.map(
                      (log) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CockpitCard(
                          padding: const EdgeInsets.all(12),
                          borderColor: log.severity == AuditSeverity.critical
                              ? scheme.error.withValues(alpha: 0.45)
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                log.severity.icon,
                                color: log.severity.color,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            log.eventType.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: log.severity.color,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          Formatters.relativeTime(log.createdAt),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      log.detail,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Actor: ${log.actorName} (${log.actorRole})${log.target.isNotEmpty ? ' · Target: ${log.target}' : ''}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // TAB 2: Role Permissions Matrix
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                children: [
                  const CockpitSectionHeader(
                    title: 'Customer · Agent · Admin matrix',
                  ),
                  const SizedBox(height: 10),
                  CockpitCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < AppPermission.values.length; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 14),
                          Builder(builder: (_) {
                            final perm = AppPermission.values[i];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      perm.label,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  _PermDot(
                                    'C',
                                    RolePermissions.hasPermission(
                                      UserRole.customer,
                                      perm,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _PermDot(
                                    'AG',
                                    RolePermissions.hasPermission(
                                      UserRole.agent,
                                      perm,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _PermDot(
                                    'AD',
                                    RolePermissions.hasPermission(
                                      UserRole.admin,
                                      perm,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuardChip extends StatelessWidget {
  const _GuardChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.secondary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: scheme.secondary,
        ),
      ),
    );
  }
}

class _PermDot extends StatelessWidget {
  const _PermDot(this.code, this.allowed);
  final String code;
  final bool allowed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 28,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: allowed
            ? scheme.secondary.withValues(alpha: 0.18)
            : scheme.outlineVariant.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: allowed ? scheme.secondary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
