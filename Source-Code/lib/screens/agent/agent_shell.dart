import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../widgets/cockpit_nav_bar.dart';
import '../../widgets/role_gate.dart';
import '../account_screen.dart';
import '../inventory_screen.dart';
import 'agent_workbench_screen.dart';
import 'requests_queue_screen.dart';

class AgentShell extends StatefulWidget {
  const AgentShell({super.key});

  @override
  State<AgentShell> createState() => _AgentShellState();
}

class _AgentShellState extends State<AgentShell> {
  int _selectedIndex = 0;

  static const _items = [
    CockpitNavItem(
      label: 'Workbench',
      icon: Icons.assignment_ind_outlined,
      selectedIcon: Icons.assignment_ind,
    ),
    CockpitNavItem(
      label: 'Requests',
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment,
    ),
    CockpitNavItem(
      label: 'Inventory',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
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
      allowedRoles: const {UserRole.agent},
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _selectedIndex,
          children: const [
            AgentWorkbenchScreen(),
            RequestsQueueScreen(),
            InventoryScreen(),
            AccountScreen(),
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
