import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'otp_verification_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();
  OtpChannel _channel = OtpChannel.email;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final repo = ref.read(authRepositoryProvider);
    final name = _nameController.text.trim();
    final contact = _contactController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty || contact.isEmpty || password.length < 6) {
      setState(
        () => _error =
            'Enter your display name, contact, and a 6+ character password.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await repo.register(
        displayName: name,
        password: password,
        email: _channel == OtpChannel.email ? contact : null,
        phone: _channel == OtpChannel.sms ? contact : null,
        channel: _channel,
      );
      if (!mounted) return;
      final activeSession = repo.currentSession;
      if (activeSession != null) {
        final target = await ref
            .read(postLoginHandoffProvider)
            .completeLogin(activeSession);
        if (mounted) context.go(target);
        return;
      }
      context.push(
        '/auth/otp',
        extra: OtpScreenArgs(
          identifier: contact,
          channel: _channel,
          purpose: OtpPurpose.registration,
        ),
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Registration failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(authRepositoryProvider);
    final channelOk = repo.isChannelAvailable(_channel);
    final unavailableReason = repo.channelUnavailableReason(_channel);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (repo.isMockMode)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Chip(
                  avatar: const Icon(Icons.developer_mode, size: 18),
                  label: const Text('Dev Mock Mode — OTP: 123456'),
                  backgroundColor: theme.colorScheme.secondaryContainer,
                ),
              ),
            Text('Verification Channel', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<OtpChannel>(
              segments: [
                ButtonSegment(
                  value: OtpChannel.email,
                  icon: const Icon(Icons.email_outlined),
                  label: Text(
                    repo.isMockMode ? 'Email OTP' : 'Email',
                  ),
                ),
                const ButtonSegment(
                  value: OtpChannel.sms,
                  icon: Icon(Icons.sms_outlined),
                  label: Text('SMS OTP'),
                ),
              ],
              selected: {_channel},
              onSelectionChanged: (set) => setState(() {
                _channel = set.first;
                _error = null;
              }),
            ),
            if (!channelOk && unavailableReason != null) ...[
              const SizedBox(height: 12),
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    unavailableReason,
                    style: TextStyle(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Display Name',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _contactController,
              keyboardType: _channel == OtpChannel.email
                  ? TextInputType.emailAddress
                  : TextInputType.phone,
              decoration: InputDecoration(
                labelText: _channel == OtpChannel.email
                    ? 'Email Address'
                    : 'Mobile Number',
                hintText: _channel == OtpChannel.email
                    ? 'reader@example.com'
                    : '+15551234567',
                prefixIcon: Icon(
                  _channel == OtpChannel.email ? Icons.email : Icons.phone,
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (min 6 characters)',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: (_loading || !channelOk) ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      repo.isMockMode
                          ? 'Send Verification OTP'
                          : 'Create Account',
                    ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.menu_book),
              label: const Text('Continue as Guest'),
              onPressed: () {
                ref.read(intendedRouteProvider.notifier).state = null;
                context.go('/bible');
              },
            ),
          ],
        ),
      ),
    );
  }
}
