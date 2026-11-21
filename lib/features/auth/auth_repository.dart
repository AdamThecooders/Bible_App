import 'auth_models.dart';

/// Abstract authentication gateway supporting both Email OTP and SMS OTP
/// across Registration and Forgot Password flows (Rule 3).
abstract class AuthRepository {
  Stream<AuthSession?> get sessionChanges;
  AuthSession? get currentSession;

  bool get isMockMode;

  /// `true` when registration/reset verify via emailed Firebase links instead of
  /// in-app 6-digit OTP entry.
  bool get usesVerificationLinks;

  bool isChannelAvailable(OtpChannel channel);

  String? channelUnavailableReason(OtpChannel channel);

  Future<void> initialize();

  Future<void> register({
    required String displayName,
    required String password,
    String? email,
    String? phone,
    required OtpChannel channel,
  });

  Future<AuthSession> verifyRegistrationOtp({
    required String identifier,
    required String code,
    required OtpChannel channel,
  });

  /// Reloads the pending registration and returns an authenticated session
  /// once the user has clicked their email verification link.
  Future<AuthSession?> completeEmailLinkVerification();

  Future<AuthSession> login({
    required String identifier,
    required String password,
  });

  Future<void> requestPasswordReset({
    required String identifier,
    required OtpChannel channel,
  });

  Future<void> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
    required OtpChannel channel,
  });

  Future<void> resendOtp({
    required String identifier,
    required OtpChannel channel,
    required OtpPurpose purpose,
  });

  Future<void> updateDisplayName(String displayName);

  Future<void> signOut();

  void dispose();
}
