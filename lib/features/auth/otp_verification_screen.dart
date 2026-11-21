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

  Future<void> _verifyOtp() async {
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

  Future<void> _checkEmailVerified() async {
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    try {
      final session =
          await ref.read(authRepositoryProvider).completeEmailLinkVerification();
      if (session == null) {
        setState(
          () => _error =
              'Email is not verified yet. Open the link in your inbox (also check spam) and tap again.',
        );
        return;
      }
      final target =
          await ref.read(postLoginHandoffProvider).completeLogin(session);
      if (mounted) context.go(target);
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Verification check failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _error = null;
      _info = null;
    });
    final usesLinks = ref.read(authRepositoryProvider).usesVerificationLinks;
    try {
      await ref.read(authRepositoryProvider).resendOtp(
            identifier: widget.args.identifier,
            channel: widget.args.channel,
            purpose: widget.args.purpose,
          );
      _startCooldown();
      setState(
        () => _info = usesLinks
            ? 'A new email link has been sent.'
            : 'A new OTP code has been sent.',
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(authRepositoryProvider);
    final isMock = repo.isMockMode;
    final usesLinks = repo.usesVerificationLinks;
    final theme = Theme.of(context);
    final channelLabel =
        widget.args.channel == OtpChannel.email ? 'Email' : 'SMS';

    final String appBarTitle;
    if (usesLinks) {
      appBarTitle = _isPasswordReset
          ? 'Password Reset Email Sent'
          : 'Verify Your Email';
    } else {
      appBarTitle = _isPasswordReset
          ? 'Verify & Reset Password'
          : 'Verify $channelLabel OTP';
    }

    return Scaffold(
      appBar: AppBar(title: Text(appBarTitle)),
      body: SafeArea(
        child: usesLinks
            ? _buildLinkVerificationBody(theme)
            : _buildOtpBody(theme, isMock: isMock, channelLabel: channelLabel),
      ),
    );
  }

  Widget _buildLinkVerificationBody(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: theme.colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _isPasswordReset
                      ? Icons.lock_reset
                      : Icons.mark_email_unread_outlined,
                  size: 36,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  _isPasswordReset
                      ? 'We sent a password reset link to:'
                      : 'We sent a verification link to:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.args.identifier,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _isPasswordReset
                      ? 'Open the link in your email to choose a new password, then return here to sign in.'
                      : 'Open your inbox, tap the Firebase verification link, then return here and tap below.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (_info != null) ...[
          const SizedBox(height: 12),
          Text(_info!, style: TextStyle(color: theme.colorScheme.primary)),
        ],
        const SizedBox(height: 18),
        if (_isPasswordReset)
          FilledButton(
            onPressed: () => context.go('/auth/login'),
            child: const Text('Back to Sign In'),
          )
        else
          FilledButton(
            onPressed: _loading ? null : _checkEmailVerified,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text("I've Verified — Continue"),
          ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: (_secondsRemaining > 0 || _loading) ? null : _resend,
          child: Text(
            _secondsRemaining > 0
                ? 'Resend Email in ${_secondsRemaining}s'
                : (_isPasswordReset
                    ? 'Resend Reset Link'
                    : 'Resend Verification Email'),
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
    );
  }

  Widget _buildOtpBody(
    ThemeData theme, {
    required bool isMock,
    required String channelLabel,
  }) {
    return ListView(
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
          onPressed: _loading ? null : _verifyOtp,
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
          onPressed: (_secondsRemaining > 0 || _loading) ? null : _resend,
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
    );
  }
}
