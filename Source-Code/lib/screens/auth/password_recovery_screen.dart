import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cockpit_card.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  OtpChallengeResult? _challenge;
  String? _localError;
  bool _completed = false;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    setState(() => _localError = null);
    final result = await context
        .read<AuthProvider>()
        .requestPasswordReset(email: _emailController.text.trim());
    if (result != null && mounted) {
      setState(() => _challenge = result);
    }
  }

  Future<void> _confirmReset() async {
    final challenge = _challenge;
    if (challenge == null) return;
    final pass = _newPassController.text;
    final confirm = _confirmPassController.text;
    if (pass.length < 8) {
      setState(() => _localError = 'Password must be at least 8 characters.');
      return;
    }
    if (pass != confirm) {
      setState(() => _localError = 'Passwords do not match.');
      return;
    }
    setState(() => _localError = null);

    final ok = await context.read<AuthProvider>().confirmPasswordReset(
          challengeId: challenge.challengeId,
          code: _codeController.text.trim(),
          newPassword: pass,
        );
    if (ok && mounted) {
      setState(() => _completed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final errorText = _localError ?? auth.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Password recovery')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          CockpitCard(
            useGradient: true,
            radius: 22,
            padding: const EdgeInsets.all(20),
            child: _completed
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.check_circle, size: 48, color: scheme.secondary),
                      const SizedBox(height: 12),
                      Text(
                        'Password updated',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'You can now sign in with your new password.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back to sign in'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _challenge == null
                            ? 'STEP 1 · REQUEST RESET CODE'
                            : 'STEP 2 · SET NEW PASSWORD',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_challenge == null) ...[
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Account email',
                            hintText: 'customer@crafttrack.local',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                      ] else ...[
                        if (_challenge!.demoCode != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.secondary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.developer_mode,
                                    size: 18, color: scheme.secondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'DEMO RESET CODE: ${_challenge!.demoCode}',
                                    style: TextStyle(
                                      color: scheme.secondary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _codeController.text = _challenge!.demoCode!,
                                  child: const Text('Fill'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: '6-digit recovery code',
                            counterText: '',
                            prefixIcon: Icon(Icons.pin_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _newPassController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'New password (min 8 chars)',
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmPassController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Confirm new password',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                        ),
                      ],
                      if (errorText != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorText,
                          style: TextStyle(
                            color: scheme.error,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: auth.isBusy
                            ? null
                            : (_challenge == null ? _requestReset : _confirmReset),
                        icon: Icon(_challenge == null
                            ? Icons.mark_email_read_outlined
                            : Icons.check),
                        label: Text(
                          _challenge == null
                              ? 'Send recovery code'
                              : 'Update password',
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
