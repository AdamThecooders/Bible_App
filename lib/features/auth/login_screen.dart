import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'otp_verification_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    if (identifier.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your email/phone and password.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final session = await ref.read(authRepositoryProvider).login(
            identifier: identifier,
            password: password,
          );
      final target =
          await ref.read(postLoginHandoffProvider).completeLogin(session);
      if (mounted) context.go(target);
    } on EmailVerificationRequiredException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      context.push(
        '/auth/otp',
        extra: OtpScreenArgs(
          identifier: e.email,
          channel: OtpChannel.email,
          purpose: OtpPurpose.registration,
        ),
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _continueAsGuest() {
    ref.read(intendedRouteProvider.notifier).state = null;
    context.go('/bible');
  }

  @override
  Widget build(BuildContext context) {
    final isMock = ref.watch(authRepositoryProvider).isMockMode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Continue as Guest',
          onPressed: _continueAsGuest,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (isMock)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Chip(
                  avatar: const Icon(Icons.developer_mode, size: 18),
                  label: const Text('Dev Mock Mode — OTP: 123456'),
                  backgroundColor: theme.colorScheme.secondaryContainer,
                ),
              ),
            Text(
              'Sign in to sync notes & share study codes',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Reading the KJV Bible and taking personal notes always work without an account.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _identifierController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: isMock ? 'Email or Mobile Number' : 'Email Address',
                prefixIcon: const Icon(Icons.person_outline),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Sign In'),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => context.push('/auth/forgot-password'),
                  child: const Text('Forgot Password?'),
                ),
                TextButton(
                  onPressed:
                      _loading ? null : () => context.push('/auth/register'),
                  child: const Text('Create Account'),
                ),
              ],
            ),
            const Divider(height: 28),
            OutlinedButton.icon(
              icon: const Icon(Icons.menu_book),
              label: const Text('Continue as Guest'),
              onPressed: _loading ? null : _continueAsGuest,
            ),
          ],
        ),
      ),
    );
  }
}
