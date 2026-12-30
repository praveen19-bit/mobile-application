import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/radial_gauge.dart';

class _IntroSlideData {
  const _IntroSlideData({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.highlights,
    this.isWelcome = false,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final List<(IconData, String)> highlights;
  final bool isWelcome;
}

class WelcomeOnboardingScreen extends StatefulWidget {
  const WelcomeOnboardingScreen({super.key});

  @override
  State<WelcomeOnboardingScreen> createState() =>
      _WelcomeOnboardingScreenState();
}

class _WelcomeOnboardingScreenState extends State<WelcomeOnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const List<_IntroSlideData> _slides = [
    _IntroSlideData(
      eyebrow: 'WELCOME',
      title: 'Your precision mobility & transfer cockpit',
      subtitle:
          'Manage vehicle transfer requests, inspect documentation, and monitor every handover from a single minimal dashboard.',
      icon: Icons.speed,
      accent: Color(0xFFF59E0B),
      highlights: [
        (Icons.verified_user_outlined, 'Role-secured access'),
        (Icons.bolt_outlined, 'Fast status telemetry'),
        (Icons.dark_mode_outlined, 'Cockpit dark & light UI'),
      ],
      isWelcome: true,
    ),
    _IntroSlideData(
      eyebrow: 'VEHICLE TRANSFER SERVICES',
      title: 'End-to-end ownership & vehicle transfers',
      subtitle:
          'Submit transfer bookings, track inspection steps, and coordinate paperwork without chasing phone calls or loose receipts.',
      icon: Icons.directions_car_outlined,
      accent: Color(0xFF60A5FA),
      highlights: [
        (Icons.description_outlined, 'RC & ownership document checklist'),
        (Icons.fact_check_outlined, 'Pre-handover inspection & condition notes'),
        (Icons.receipt_long_outlined, 'Digital transfer & movement ledger'),
      ],
    ),
    _IntroSlideData(
      eyebrow: 'AGENT DISPATCH & TRACKING',
      title: 'Real-time checkpoints from pickup to drop',
      subtitle:
          'Every request moves transparently from Pending to Approved to Fulfilled with an assigned transfer agent.',
      icon: Icons.local_shipping_outlined,
      accent: Color(0xFF34D399),
      highlights: [
        (Icons.schedule, 'Pending → Approved → Fulfilled tracking'),
        (Icons.support_agent_outlined, 'Dedicated agent assignment & updates'),
        (Icons.notifications_active_outlined, 'Instant low-stock & queue alerts'),
      ],
    ),
    _IntroSlideData(
      eyebrow: 'READY TO START',
      title: 'Built for Customers, Agents & Admins',
      subtitle:
          'Sign in securely with Email or Phone OTP, complete your quick profile setup, and jump right into your role cockpit.',
      icon: Icons.admin_panel_settings_outlined,
      accent: Color(0xFFF59E0B),
      highlights: [
        (Icons.person_outline, 'Customer: request & track transfers'),
        (Icons.handyman_outlined, 'Agent: inspect, approve & fulfill'),
        (Icons.security_outlined, 'Admin: full oversight & role controls'),
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      context.read<AuthProvider>().completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Used Craft Track',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: () =>
                          context.read<AuthProvider>().completeOnboarding(),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Carousel slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (ctx, index) {
                  final slide = _slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Visual cockpit stage
                        CockpitCard(
                          useGradient: true,
                          radius: 26,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 28,
                          ),
                          child: Column(
                            children: [
                              if (slide.isWelcome)
                                const RadialGauge(
                                  value: 0.88,
                                  label: 'Ready',
                                  valueText: '100%',
                                  size: 136,
                                  strokeWidth: 10,
                                  accentColor: Color(0xFFF59E0B),
                                )
                              else
                                Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    color: slide.accent.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: slide.accent.withValues(alpha: 0.35),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    slide.icon,
                                    size: 52,
                                    color: slide.accent,
                                  ),
                                ),
                              const SizedBox(height: 22),
                              Text(
                                slide.eyebrow,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  color: slide.accent,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                slide.subtitle,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Service highlights
                        ...slide.highlights.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CockpitCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: slide.accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      item.$1,
                                      size: 18,
                                      color: slide.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      item.$2,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom indicator & CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: active ? 26 : 6,
                        decoration: BoxDecoration(
                          color: active
                              ? scheme.primary
                              : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _next,
                    icon: Icon(isLast ? Icons.arrow_forward : Icons.chevron_right),
                    label: Text(
                      _currentPage == 0
                          ? 'Explore transfer services'
                          : isLast
                              ? 'Get started'
                              : 'Next',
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
