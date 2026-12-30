import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/craft_provider.dart';
import 'services/craft_repository.dart';
import 'services/repository_factory.dart';
import 'theme/app_theme.dart';
import 'widgets/cockpit_nav_bar.dart';
import 'screens/activity_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/inventory_screen.dart';
import 'screens/projects_screen.dart';

class UsedCraftTrackApp extends StatelessWidget {
  const UsedCraftTrackApp({super.key, this.repository});

  final CraftRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CraftProvider>(
      create: (_) => CraftProvider(
        repository: repository ?? createCraftRepository(),
      )..initialize(),
      child: Consumer<CraftProvider>(
        builder: (context, provider, _) {
          return MaterialApp(
            title: 'Used Craft Track',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: provider.themeMode,
            home: const _AppShell(),
          );
        },
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _tabController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  static const List<CockpitNavItem> _navItems = [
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
      label: 'Projects',
      icon: Icons.handyman_outlined,
      selectedIcon: Icons.handyman,
    ),
    CockpitNavItem(
      label: 'Activity',
      icon: Icons.timeline_outlined,
      selectedIcon: Icons.timeline,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
    _fadeAnim = CurvedAnimation(
      parent: _tabController,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(_fadeAnim);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    _tabController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.errorMessage != null && provider.categories.isEmpty) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Failed to load studio database',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(provider.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: provider.initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screens = <Widget>[
      DashboardScreen(
        onOpenInventory: () => _selectTab(1),
        onOpenProjects: () => _selectTab(2),
        onOpenActivity: () => _selectTab(3),
      ),
      const InventoryScreen(),
      const ProjectsScreen(),
      const ActivityScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: IndexedStack(index: _selectedIndex, children: screens),
        ),
      ),
      bottomNavigationBar: CockpitNavBar(
        items: _navItems,
        selectedIndex: _selectedIndex,
        onSelected: _selectTab,
      ),
    );
  }
}
