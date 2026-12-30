import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../widgets/cockpit_nav_bar.dart';
import '../../widgets/role_gate.dart';
import '../account_screen.dart';
import 'customer_browse_screen.dart';
import 'customer_requests_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _selectedIndex = 0;

  static const _items = [
    CockpitNavItem(
      label: 'Browse',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront,
    ),
    CockpitNavItem(
      label: 'Requests',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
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
      allowedRoles: const {UserRole.customer},
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _selectedIndex,
          children: const [
            CustomerBrowseScreen(),
            CustomerRequestsScreen(),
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
