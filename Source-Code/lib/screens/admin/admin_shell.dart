import 'package:material_ui/material_ui.dart';

import '../../core/utils/craft_route.dart';
import '../../models/app_user.dart';
import '../../widgets/cockpit_nav_bar.dart';
import '../../widgets/role_gate.dart';
import '../account_screen.dart';
import '../activity_screen.dart';
import '../agent/requests_queue_screen.dart';
import '../dashboard_screen.dart';
import '../inventory_screen.dart';
import '../projects_screen.dart';
import 'admin_control_center_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  static const _items = [
    CockpitNavItem(
      label: 'Cockpit',
      icon: Icons.speed_outlined,
      selectedIcon: Icons.speed,
    ),
    CockpitNavItem(
      label: 'Inventory',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
    ),
    CockpitNavItem(
      label: 'Requests',
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment,
    ),
    CockpitNavItem(
      label: 'Admin',
      icon: Icons.admin_panel_settings_outlined,
      selectedIcon: Icons.admin_panel_settings,
    ),
    CockpitNavItem(
      label: 'Account',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return RoleGate(
      allowedRoles: const {UserRole.admin},
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            DashboardScreen(
              onOpenInventory: () => setState(() => _selectedIndex = 1),
              onOpenProjects: () =>
                  CraftRoute.push<void>(context, const ProjectsScreen()),
              onOpenActivity: () =>
                  CraftRoute.push<void>(context, const ActivityScreen()),
            ),
            const InventoryScreen(),
            const RequestsQueueScreen(),
            const AdminControlCenterScreen(),
            const AccountScreen(),
          ],
        ),
        bottomNavigationBar: CockpitNavBar(
          items: _items,
          selectedIndex: _selectedIndex,
          onSelected: (i) => setState(() => _selectedIndex = i),
        ),
      ),
    );
  }
}
