import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'auth_models.dart';
import 'auth_repository.dart';

/// Live Firebase Authentication repository for the Spark Free Plan.
///
/// Uses Email + Password + Email Verification Link + Password Reset Link
/// (custom 6-digit Email OTP and live SMS OTP require paid Blaze billing).
/// Toggle `--dart-define=BACKEND=mock` for offline/dev OTP `'123456'`.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final fb.FirebaseAuth _auth;
  StreamSubscription<fb.User?>? _authSub;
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
  bool get usesVerificationLinks => true;

  @override
  bool isChannelAvailable(OtpChannel channel) => channel == OtpChannel.email;

  @override
  String? channelUnavailableReason(OtpChannel channel) {
    if (channel == OtpChannel.sms) {
      return 'Live SMS OTP requires Firebase Blaze billing and is unavailable on the Spark free plan. Please use Email verification (or run in Mock mode with --dart-define=BACKEND=mock and code 123456).';
    }
    return null;
  }

  @override
  Future<void> initialize() async {
    // Synchronous cached read only — never make startup network calls (Rules 1 & 2).
    _currentSession = _mapUser(_auth.currentUser);
    await _authSub?.cancel();
    _authSub = _auth.userChanges().listen((user) {
      _currentSession = _mapUser(user);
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
    final cleanName = displayName.trim();
    final cleanEmail = email?.trim() ?? '';
    if (cleanName.isEmpty) {
      throw const AuthException('Display name is required.');
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = cred.user;
      if (user != null) {
        await user.updateDisplayName(cleanName);
        if (!user.emailVerified) {
          await user.sendEmailVerification();
        }
      }
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    }
  }

  @override
  Future<AuthSession> verifyRegistrationOtp({
    required String identifier,
    required String code,
    required OtpChannel channel,
  }) async {
    final session = await completeEmailLinkVerification();
    if (session == null) {
      throw const AuthException(
        'Email is not verified yet. Tap the verification link in your inbox and try again.',
      );
    }
    return session;
  }

  @override
  Future<AuthSession?> completeEmailLinkVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'No pending session found. Sign in with your email and password first.',
      );
    }
    try {
      await user.reload();
      final refreshed = _auth.currentUser;
      final session = _mapUser(refreshed);
      if (session == null) return null;
      _currentSession = session;
      _controller.add(session);
      return session;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    }
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    final cleanEmail = identifier.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const AuthException('Please enter your email address.');
    }
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      var user = cred.user;
      if (user == null) {
        throw const AuthException('Sign-in succeeded without a user session.');
      }
      if (!user.emailVerified) {
        await user.reload();
        user = _auth.currentUser;
        if (user == null || !user.emailVerified) {
          throw EmailVerificationRequiredException(
            email: user?.email ?? cleanEmail,
          );
        }
      }
      final session = _mapUser(user);
      if (session == null) {
        throw const AuthException('Unable to open verified user session.');
      }
      _currentSession = session;
      _controller.add(session);
      return session;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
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
    final cleanEmail = identifier.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const AuthException('Please enter your registered email address.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
    required OtpChannel channel,
  }) async {
    throw const AuthException(
      'Open the password reset link sent to your email to choose a new password, then sign in.',
    );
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
        await _auth.sendPasswordResetEmail(email: identifier.trim());
      } else {
        final user = _auth.currentUser;
        if (user == null) {
          throw const AuthException(
            'Sign in with your email and password to resend the verification link.',
          );
        }
        await user.sendEmailVerification();
      }
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.updateDisplayName(displayName.trim());
      await user.reload();
      _currentSession = _mapUser(_auth.currentUser);
      _controller.add(_currentSession);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _currentSession = null;
    _controller.add(null);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _controller.close();
  }

  AuthSession? _mapUser(fb.User? user) {
    if (user == null || !user.emailVerified) return null;
    final rawName = user.displayName?.trim();
    final name = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (user.email?.split('@').first ?? 'Reader');
    return AuthSession(
      userId: user.uid,
      displayName: name,
      email: user.email,
      phone: user.phoneNumber,
      isMock: false,
    );
  }

  String _friendlyAuthError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in or resetting your password.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }
}
