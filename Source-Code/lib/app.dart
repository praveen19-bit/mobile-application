import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/app_user.dart';
import 'providers/auth_provider.dart';
import 'providers/craft_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/agent/agent_shell.dart';
import 'screens/auth/auth_landing_screen.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/onboarding/welcome_onboarding_screen.dart';
import 'services/auth_repository.dart';
import 'services/craft_repository.dart';
import 'services/local_auth_repository.dart';
import 'services/repository_factory.dart';
import 'theme/app_theme.dart';

class UsedCraftTrackApp extends StatelessWidget {
  const UsedCraftTrackApp({
    super.key,
    this.repository,
    this.authRepository,
  });

  final CraftRepository? repository;
  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            repository: authRepository ?? LocalAuthRepository(),
          )..initialize(),
        ),
        ChangeNotifierProvider<CraftProvider>(
          create: (_) => CraftProvider(
            repository: repository ?? createCraftRepository(),
          )..initialize(),
        ),
      ],
      child: Consumer<CraftProvider>(
        builder: (context, craftProvider, _) {
          return MaterialApp(
            title: 'Used Craft Track',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: craftProvider.themeMode,
            home: const _RootRouter(),
          );
        },
      ),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final craft = context.watch<CraftProvider>();

    if (auth.isInitializing || craft.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (craft.errorMessage != null && craft.categories.isEmpty) {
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
                Text(craft.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: craft.initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!auth.onboardingCompleted) {
      return const AnimatedSwitcher(
        duration: Duration(milliseconds: 280),
        child: WelcomeOnboardingScreen(key: ValueKey('onboarding')),
      );
    }

    final user = auth.currentUser;
    if (user == null) {
      return const AnimatedSwitcher(
        duration: Duration(milliseconds: 280),
        child: AuthLandingScreen(key: ValueKey('auth')),
      );
    }

    if (auth.needsProfileSetup) {
      return const AnimatedSwitcher(
        duration: Duration(milliseconds: 280),
        child: ProfileSetupScreen(key: ValueKey('profile_setup')),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      child: switch (user.role) {
        UserRole.customer => const CustomerShell(key: ValueKey('role_customer')),
        UserRole.agent => const AgentShell(key: ValueKey('role_agent')),
        UserRole.admin => const AdminShell(key: ValueKey('role_admin')),
      },
    );
  }
}
