import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/role_gate.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().refreshUsers();
    });
  }

  Future<void> _changeRole(AppUser user, UserRole nextRole) async {
    final err = await context.read<AuthProvider>().updateUserRole(
          targetUserId: user.id,
          newRole: nextRole,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '${user.fullName} is now ${nextRole.label}.'),
      ),
    );
  }

  Future<void> _toggleActive(AppUser user) async {
    final err = await context.read<AuthProvider>().setUserActive(
          targetUserId: user.id,
          isActive: !user.isActive,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              (user.isActive
                  ? '${user.fullName} suspended.'
                  : '${user.fullName} reactivated.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final users = auth.users;

    return RoleGate(
      allowedRoles: const {UserRole.admin},
      child: Scaffold(
        appBar: AppBar(title: const Text('Users & roles')),
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (ctx, idx) {
            final user = users[idx];
            final isSelf = user.id == auth.currentUser?.id;

            return CockpitCard(
              padding: const EdgeInsets.all(14),
              borderColor: !user.isActive ? scheme.error.withValues(alpha: 0.45) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: user.role.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(user.role.icon, color: user.role.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${user.fullName}${isSelf ? ' (You)' : ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              user.email,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      RoleBadge(role: user.role),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<UserRole>(
                          initialValue: user.role,
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Assigned role',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: UserRole.values
                              .map(
                                (r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(r.label),
                                ),
                              )
                              .toList(),
                          onChanged: (next) {
                            if (next != null && next != user.role) {
                              _changeRole(user, next);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: isSelf ? null : () => _toggleActive(user),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        child: Text(user.isActive ? 'Suspend' : 'Activate'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
