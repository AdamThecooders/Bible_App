import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import 'auth_models.dart';
import 'auth_repository.dart';

/// Live Supabase authentication repository supporting Email OTP (free tier).
/// Live carrier SMS OTP is disabled until a paid SMS gateway is configured.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final supa.SupabaseClient _client;
  StreamSubscription<supa.AuthState>? _authSub;
  final StreamController<AuthSession?> _controller =
      StreamController<AuthSession?>.broadcast();
  AuthSession? _currentSession;

  @override
  Stream<AuthSession?> get sessionChanges => _controller.stream;

  @override
  AuthSession? get currentSession => _currentSession;

  @override
  bool get isMockMode => false;

  @override
  bool isChannelAvailable(OtpChannel channel) => channel == OtpChannel.email;

  @override
  String? channelUnavailableReason(OtpChannel channel) {
    if (channel == OtpChannel.sms) {
      return 'Live SMS OTP requires a paid SMS provider and is deferred. Please use Email OTP (or run in Mock mode with code 123456).';
    }
    return null;
  }

  @override
  Future<void> initialize() async {
    _currentSession = _mapUser(_client.auth.currentUser);
    _authSub?.cancel();
    _authSub = _client.auth.onAuthStateChange.listen((data) {
      _currentSession = _mapUser(data.session?.user);
      _controller.add(_currentSession);
    });
  }

  @override
  Future<void> register({
    required String displayName,
    required String password,
    String? email,
    String? phone,
    required OtpChannel channel,
  }) async {
    if (!isChannelAvailable(channel)) {
      throw AuthException(channelUnavailableReason(channel)!);
    }
    final cleanEmail = email?.trim();
    if (cleanEmail == null || cleanEmail.isEmpty) {
      throw const AuthException('Email address is required.');
    }
    try {
      await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'display_name': displayName.trim()},
      );
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<AuthSession> verifyRegistrationOtp({
    required String identifier,
    required String code,
    required OtpChannel channel,
  }) async {
    if (!isChannelAvailable(channel)) {
      throw AuthException(channelUnavailableReason(channel)!);
    }
    try {
      final res = await _client.auth.verifyOTP(
        email: identifier.trim(),
        token: code.trim(),
        type: supa.OtpType.signup,
      );
      final session = _mapUser(res.user);
      if (session == null) {
        throw const AuthException('Verification succeeded without a session.');
      }
      _currentSession = session;
      _controller.add(session);
      return session;
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: identifier.trim(),
        password: password,
      );
      final session = _mapUser(res.user);
      if (session == null) {
        throw const AuthException('Login succeeded without a user session.');
      }
      _currentSession = session;
      _controller.add(session);
      return session;
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> requestPasswordReset({
    required String identifier,
    required OtpChannel channel,
  }) async {
    if (!isChannelAvailable(channel)) {
      throw AuthException(channelUnavailableReason(channel)!);
    }
    try {
      await _client.auth.resetPasswordForEmail(identifier.trim());
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
    required OtpChannel channel,
  }) async {
    if (!isChannelAvailable(channel)) {
      throw AuthException(channelUnavailableReason(channel)!);
    }
    try {
      await _client.auth.verifyOTP(
        email: identifier.trim(),
        token: code.trim(),
        type: supa.OtpType.recovery,
      );
      await _client.auth.updateUser(
        supa.UserAttributes(password: newPassword),
      );
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> resendOtp({
    required String identifier,
    required OtpChannel channel,
    required OtpPurpose purpose,
  }) async {
    if (!isChannelAvailable(channel)) {
      throw AuthException(channelUnavailableReason(channel)!);
    }
    try {
      if (purpose == OtpPurpose.passwordReset) {
        await _client.auth.resetPasswordForEmail(identifier.trim());
      } else {
        await _client.auth.resend(
          type: supa.OtpType.signup,
          email: identifier.trim(),
        );
      }
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    try {
      final res = await _client.auth.updateUser(
        supa.UserAttributes(data: {'display_name': displayName.trim()}),
      );
      _currentSession = _mapUser(res.user);
      _controller.add(_currentSession);
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    _currentSession = null;
    _controller.add(null);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _controller.close();
  }

  AuthSession? _mapUser(supa.User? user) {
    if (user == null) return null;
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final name = (meta['display_name'] as String?) ??
        user.email?.split('@').first ??
        'Reader';
    return AuthSession(
      userId: user.id,
      displayName: name,
      email: user.email,
      phone: user.phone,
      isMock: false,
    );
  }
}
