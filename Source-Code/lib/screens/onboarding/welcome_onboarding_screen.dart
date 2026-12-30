import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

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
      accent: Color(0xFF0F5EC4),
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
      accent: Color(0xFF0F5EC4),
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
    final isLast = _currentPage == _slides.length - 1;
    final slide = _slides[_currentPage];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF051636),
              Color(0xFF083276),
              Color(0xFF0F5EC4),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 14, 4),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Used Craft Track',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.2,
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
                            color: Colors.white.withValues(alpha: 0.78),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Editorial headline + visual card carousel
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (ctx, index) {
                    final s = _slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 32,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    s.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      height: 1.08,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    s.subtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.76),
                                      fontSize: 13.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              // Matte Obsidian Smart Transfer Pass visual
                              Container(
                                width: double.infinity,
                                height: 196,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF1F242D),
                                      Color(0xFF0A0C10),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF020B1C)
                                          .withValues(alpha: 0.55),
                                      blurRadius: 36,
                                      offset: const Offset(0, 20),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(7),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFFE5E7EB),
                                                Color(0xFF9CA3AF),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          s.icon,
                                          color: Colors.white
                                              .withValues(alpha: 0.72),
                                          size: 26,
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.eyebrow,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.58),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          s.highlights.first.$2,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              // Subtle glass feature pills
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: s.highlights.map((item) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Text(
                                      item.$2,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom dot indicator + signature white pill CTA & circular arrow button
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: 5,
                          width: active ? 22 : 5,
                          decoration: BoxDecoration(
                            color: active
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: FilledButton(
                              onPressed: _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF0D0F14),
                                shape: const StadiumBorder(),
                                elevation: 0,
                              ),
                              child: Text(
                                isLast ? 'Get Started' : 'Learn More',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 54,
                          height: 54,
                          child: IconButton(
                            onPressed: _next,
                            tooltip: slide.eyebrow,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0D0F14),
                              shape: const CircleBorder(),
                            ),
                            icon: const Icon(Icons.arrow_forward, size: 22),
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
      ),
    );
  }
}
