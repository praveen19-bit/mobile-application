import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cockpit_card.dart';

class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({super.key});

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final _phoneController = TextEditingController(text: '+15550101001');
  final _otpController = TextEditingController();

  OtpChallengeResult? _challenge;
  Timer? _timer;
  int _cooldownSeconds = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final auth = context.read<AuthProvider>();
    final result = await auth.sendPhoneOtp(phone: _phoneController.text.trim());
    if (result != null && mounted) {
      setState(() {
        _challenge = result;
        _otpController.clear();
      });
      _startCooldown();
    }
  }

  Future<void> _verifyOtp() async {
    final challenge = _challenge;
    if (challenge == null) return;
    final ok = await context.read<AuthProvider>().verifyPhoneOtp(
          challengeId: challenge.challengeId,
          code: _otpController.text.trim(),
        );
    if (ok && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Phone OTP sign in')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          CockpitCard(
            useGradient: true,
            radius: 22,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _challenge == null
                      ? 'ENTER PHONE NUMBER'
                      : 'VERIFY 6-DIGIT CODE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _challenge == null
                      ? 'We will generate a one-time 6-digit verification code that expires in 5 minutes.'
                      : 'Enter the code sent to ${_challenge!.destination}.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                if (_challenge == null) ...[
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number (E.164)',
                      hintText: '+15550101001',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Demo numbers: +15550101001 (Customer), +15550101002 (Agent), +15550101003 (Admin)',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ] else ...[
                  if (_challenge!.demoCode != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: scheme.secondary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.developer_mode,
                              size: 18, color: scheme.secondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'DEMO OTP PREVIEW: ${_challenge!.demoCode}',
                              style: TextStyle(
                                color: scheme.secondary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _otpController.text = _challenge!.demoCode!;
                            },
                            child: const Text('Fill'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      labelText: '6-digit OTP',
                      counterText: '',
                    ),
                  ),
                ],
                if (auth.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    auth.error!,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (_challenge == null)
                  FilledButton.icon(
                    onPressed: auth.isBusy ? null : _sendOtp,
                    icon: const Icon(Icons.sms_outlined),
                    label: const Text('Send OTP code'),
                  )
                else ...[
                  FilledButton.icon(
                    onPressed: auth.isBusy ? null : _verifyOtp,
                    icon: const Icon(Icons.verified_user_outlined),
                    label: const Text('Verify & sign in'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {
                          auth.clearError();
                          setState(() => _challenge = null);
                        },
                        child: const Text('Change number'),
                      ),
                      TextButton(
                        onPressed:
                            (_cooldownSeconds > 0 || auth.isBusy) ? null : _sendOtp,
                        child: Text(
                          _cooldownSeconds > 0
                              ? 'Resend in ${_cooldownSeconds}s'
                              : 'Resend code',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
