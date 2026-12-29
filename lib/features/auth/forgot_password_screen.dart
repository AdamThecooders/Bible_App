import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';
import '../../core/theme/responsive.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'otp_verification_screen.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialIdentifier});

  final String? initialIdentifier;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final TextEditingController _contactController;
  OtpChannel _channel = OtpChannel.email;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _contactController =
        TextEditingController(text: widget.initialIdentifier ?? '');
  }

  @override
  void dispose() {
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final identifier = _contactController.text.trim();
    if (identifier.isEmpty) {
      setState(() => _error = 'Enter your registered email or mobile number.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(
            identifier: identifier,
            channel: _channel,
          );
      if (!mounted) return;
      context.push(
        '/auth/otp',
        extra: OtpScreenArgs(
          identifier: identifier,
          channel: _channel,
          purpose: OtpPurpose.passwordReset,
        ),
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Request failed: $e');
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
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: AdaptiveContent(
          maxWidth: 520,
          child: ListView(
            padding: EdgeInsets.all(context.pagePadding),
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
            Text(
              repo.usesVerificationLinks
                  ? 'Choose how to receive your recovery link.'
                  : 'Choose how to receive your 6-digit recovery OTP.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            SegmentedButton<OtpChannel>(
              segments: [
                ButtonSegment(
                  value: OtpChannel.email,
                  icon: const Icon(Icons.email_outlined),
                  label: Text(
                    repo.usesVerificationLinks ? 'Email Link' : 'Email OTP',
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
              controller: _contactController,
              keyboardType: _channel == OtpChannel.email
                  ? TextInputType.emailAddress
                  : TextInputType.phone,
              decoration: InputDecoration(
                labelText: _channel == OtpChannel.email ? 'Email' : 'Phone',
                prefixIcon: Icon(
                  _channel == OtpChannel.email ? Icons.email : Icons.phone,
                ),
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
                      repo.usesVerificationLinks
                          ? 'Send Password Reset Link'
                          : 'Send Recovery OTP',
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
      ),
    );
  }
}
