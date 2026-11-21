import 'package:bible_app/core/config/app_config.dart';
import 'package:bible_app/core/routing/auth_gate.dart';
import 'package:bible_app/features/auth/auth_models.dart';
import 'package:bible_app/features/auth/mock_auth_repository.dart';
import 'package:bible_app/features/auth/secure_session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppConfig defaults', () {
    test('defaults to firebase backend when BACKEND dart-define is omitted', () {
      expect(AppConfig.backend, 'firebase');
      expect(AppConfig.isLiveFirebase, isTrue);
      expect(AppConfig.isMockBackend, isFalse);
    });
  });

  group('AuthGate evaluation', () {
    test('returns offline when disconnected regardless of auth state', () {
      expect(
        evaluateAuthGate(isOnline: false, isAuthenticated: false),
        GateResult.offline,
      );
      expect(
        evaluateAuthGate(isOnline: false, isAuthenticated: true),
        GateResult.offline,
      );
    });

    test('returns needsLogin for online guests and allowed when authenticated', () {
      expect(
        evaluateAuthGate(isOnline: true, isAuthenticated: false),
        GateResult.needsLogin,
      );
      expect(
        evaluateAuthGate(isOnline: true, isAuthenticated: true),
        GateResult.allowed,
      );
    });
  });

  group('MockAuthRepository', () {
    late SharedPreferences prefs;
    late InMemorySessionStorage storage;
    late DateTime fakeNow;
    late MockAuthRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      storage = InMemorySessionStorage();
      fakeNow = DateTime.utc(2026, 11, 21, 12, 0, 0);
      repo = MockAuthRepository(
        prefs: prefs,
        sessionStorage: storage,
        simulatedLatency: Duration.zero,
        resendCooldown: const Duration(seconds: 60),
        clock: () => fakeNow,
      );
      await repo.initialize();
    });

    tearDown(() {
      repo.dispose();
    });

    test('registers with Email OTP 123456, rejects bad OTP, enforces cooldown, and restores session', () async {
      await repo.register(
        displayName: 'Grace Reader',
        password: 'password123',
        email: 'grace@example.com',
        channel: OtpChannel.email,
      );

      // Wrong OTP fails.
      await expectLater(
        repo.verifyRegistrationOtp(
          identifier: 'grace@example.com',
          code: '000000',
          channel: OtpChannel.email,
        ),
        throwsA(isA<AuthException>()),
      );

      // Resend blocked during 60s cooldown.
      await expectLater(
        repo.resendOtp(
          identifier: 'grace@example.com',
          channel: OtpChannel.email,
          purpose: OtpPurpose.registration,
        ),
        throwsA(isA<AuthException>()),
      );

      // Advance past cooldown -> resend succeeds.
      fakeNow = fakeNow.add(const Duration(seconds: 61));
      await repo.resendOtp(
        identifier: 'grace@example.com',
        channel: OtpChannel.email,
        purpose: OtpPurpose.registration,
      );

      final session = await repo.verifyRegistrationOtp(
        identifier: 'grace@example.com',
        code: '123456',
        channel: OtpChannel.email,
      );
      expect(session.displayName, 'Grace Reader');
      expect(session.email, 'grace@example.com');
      expect(repo.currentSession?.userId, session.userId);

      // New repository instance restores persisted session.
      final restoredRepo = MockAuthRepository(
        prefs: prefs,
        sessionStorage: storage,
        simulatedLatency: Duration.zero,
      );
      await restoredRepo.initialize();
      expect(restoredRepo.currentSession?.userId, session.userId);
      restoredRepo.dispose();

      // Sign out and log back in.
      await repo.signOut();
      expect(repo.currentSession, isNull);
      final loggedIn = await repo.login(
        identifier: 'grace@example.com',
        password: 'password123',
      );
      expect(loggedIn.userId, session.userId);
    });

    test('supports Forgot Password recovery on SMS channel in mock mode', () async {
      await repo.register(
        displayName: 'Paul',
        password: 'oldpassword',
        phone: '+15551234567',
        channel: OtpChannel.sms,
      );
      await repo.verifyRegistrationOtp(
        identifier: '+15551234567',
        code: '123456',
        channel: OtpChannel.sms,
      );
      await repo.signOut();

      await repo.requestPasswordReset(
        identifier: '+15551234567',
        channel: OtpChannel.sms,
      );
      await repo.resetPassword(
        identifier: '+15551234567',
        code: '123456',
        newPassword: 'newpassword99',
        channel: OtpChannel.sms,
      );

      await expectLater(
        repo.login(identifier: '+15551234567', password: 'oldpassword'),
        throwsA(isA<AuthException>()),
      );
      final session = await repo.login(
        identifier: '+15551234567',
        password: 'newpassword99',
      );
      expect(session.displayName, 'Paul');
    });
  });
}
