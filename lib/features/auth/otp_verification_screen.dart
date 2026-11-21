import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';
import 'auth_models.dart';
import 'auth_providers.dart';

class OtpScreenArgs {
  const OtpScreenArgs({
    required this.identifier,
    required this.channel,
    required this.purpose,
  });

  final String identifier;
  final OtpChannel channel;
  final OtpPurpose purpose;
}

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key, required this.args});

  final OtpScreenArgs args;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  Timer? _countdownTimer;
  int _secondsRemaining = 60;
  bool _loading = false;
  String? _error;
  String? _info;

  bool get _isPasswordReset =>
      widget.args.purpose == OtpPurpose.passwordReset;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = 60);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        t.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit verification code.');
      return;
    }

    if (_isPasswordReset) {
      final pw = _newPasswordController.text;
      if (pw.length < 6) {
        setState(() => _error = 'New password must be at least 6 characters.');
        return;
      }
      if (pw != _confirmPasswordController.text) {
        setState(() => _error = 'Passwords do not match.');
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    final repo = ref.read(authRepositoryProvider);
    try {
      if (_isPasswordReset) {
        await repo.resetPassword(
          identifier: widget.args.identifier,
          code: code,
          newPassword: _newPasswordController.text,
          channel: widget.args.channel,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated. You can now sign in.'),
          ),
        );
        context.go('/auth/login');
      } else {
        final session = await repo.verifyRegistrationOtp(
          identifier: widget.args.identifier,
          code: code,
          channel: widget.args.channel,
        );
        final target =
            await ref.read(postLoginHandoffProvider).completeLogin(session);
        if (mounted) context.go(target);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Verification failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepositoryProvider).resendOtp(
            identifier: widget.args.identifier,
            channel: widget.args.channel,
            purpose: widget.args.purpose,
          );
      _startCooldown();
      setState(() => _info = 'A new OTP code has been sent.');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMock = ref.watch(authRepositoryProvider).isMockMode;
    final theme = Theme.of(context);
    final channelLabel =
        widget.args.channel == OtpChannel.email ? 'Email' : 'SMS';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isPasswordReset ? 'Verify & Reset Password' : 'Verify $channelLabel OTP',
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
                  label: const Text('Dev Mock Mode — Enter 123456'),
                  backgroundColor: theme.colorScheme.secondaryContainer,
                ),
              ),
            Text(
              'Enter the 6-digit code sent via $channelLabel to:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              widget.args.identifier,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: '6-Digit OTP Code',
                hintText: '123456',
                prefixIcon: Icon(Icons.pin_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            if (_isPasswordReset) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password (min 6 characters)',
                  prefixIcon: Icon(Icons.lock_reset),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (_info != null) ...[
              const SizedBox(height: 10),
              Text(_info!, style: TextStyle(color: theme.colorScheme.primary)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _loading ? null : _verify,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _isPasswordReset ? 'Reset Password' : 'Verify & Continue',
                    ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed:
                  (_secondsRemaining > 0 || _loading) ? null : _resend,
              child: Text(
                _secondsRemaining > 0
                    ? 'Resend OTP in ${_secondsRemaining}s'
                    : 'Resend OTP',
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
