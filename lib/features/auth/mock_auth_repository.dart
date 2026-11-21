import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'auth_models.dart';
import 'auth_repository.dart';
import 'secure_session_store.dart';

class _MockAccount {
  _MockAccount({
    required this.userId,
    required this.displayName,
    required this.password,
    this.email,
    this.phone,
    this.verified = false,
  });

  final String userId;
  String displayName;
  String password;
  final String? email;
  final String? phone;
  bool verified;

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'displayName': displayName,
        'password': password,
        'email': email,
        'phone': phone,
        'verified': verified,
      };

  factory _MockAccount.fromJson(Map<String, dynamic> json) => _MockAccount(
        userId: json['userId'] as String,
        displayName: json['displayName'] as String,
        password: json['password'] as String,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        verified: (json['verified'] as bool?) ?? false,
      );
}

/// Toggleable emulator/dev authentication repository accepting OTP `'123456'`
/// across both Email and SMS channels (Rule 3).
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    required this._prefs,
    required this._sessionStorage,
    this.simulatedLatency = const Duration(milliseconds: 350),
    this.resendCooldown = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String devOtpCode = '123456';
  static const _usersPrefKey = 'mock_auth_users_v1';
  static const _sessionStorageKey = 'auth_session_v1';
  static const _uuid = Uuid();

  final SharedPreferences _prefs;
  final SessionStorage _sessionStorage;
  final Duration simulatedLatency;
  final Duration resendCooldown;
  final DateTime Function() _clock;

  final StreamController<AuthSession?> _controller =
      StreamController<AuthSession?>.broadcast();
  final Map<String, DateTime> _lastOtpSentAt = {};

  AuthSession? _currentSession;
  bool _initialized = false;

  @override
  Stream<AuthSession?> get sessionChanges => _controller.stream;

  @override
  AuthSession? get currentSession => _currentSession;

  @override
  bool get isMockMode => true;

  @override
  bool get usesVerificationLinks => false;

  @override
  bool isChannelAvailable(OtpChannel channel) => true;

  @override
  String? channelUnavailableReason(OtpChannel channel) => null;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final raw = await _sessionStorage.read(_sessionStorageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
        _currentSession = AuthSession.fromJson(jsonMap);
        _controller.add(_currentSession);
      } catch (_) {
        await _sessionStorage.delete(_sessionStorageKey);
      }
    }
  }

  @override
  Future<void> register({
    required String displayName,
    required String password,
    String? email,
    String? phone,
    required OtpChannel channel,
  }) async {
    await _delay();
    final trimmedName = displayName.trim();
    final normEmail = _normalizeEmail(email);
    final normPhone = _normalizePhone(phone);

    if (trimmedName.isEmpty) {
      throw const AuthException('Display name is required.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    if (channel == OtpChannel.email && normEmail == null) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (channel == OtpChannel.sms && normPhone == null) {
      throw const AuthException('Please enter a valid mobile number.');
    }

    final accounts = _loadAccounts();
    final identifier =
        channel == OtpChannel.email ? normEmail! : normPhone!;
    final existingIndex = accounts.indexWhere(
      (a) => _matchesIdentifier(a, identifier),
    );

    if (existingIndex >= 0 && accounts[existingIndex].verified) {
      throw const AuthException(
        'An account with this email or mobile number already exists.',
      );
    }

    final account = _MockAccount(
      userId: existingIndex >= 0 ? accounts[existingIndex].userId : _uuid.v4(),
      displayName: trimmedName,
      password: password,
      email: normEmail,
      phone: normPhone,
      verified: false,
    );

    if (existingIndex >= 0) {
      accounts[existingIndex] = account;
    } else {
      accounts.add(account);
    }
    await _saveAccounts(accounts);
    _recordOtpSent(identifier, OtpPurpose.registration);
  }

  @override
  Future<AuthSession> verifyRegistrationOtp({
    required String identifier,
    required String code,
    required OtpChannel channel,
  }) async {
    await _delay();
    if (code.trim() != devOtpCode) {
      throw const AuthException('Invalid OTP code. Use 123456 in mock mode.');
    }

    final norm = _normalizeIdentifier(identifier, channel);
    final accounts = _loadAccounts();
    final idx = accounts.indexWhere((a) => _matchesIdentifier(a, norm));
    if (idx < 0) {
      throw const AuthException('Pending registration not found.');
    }

    accounts[idx].verified = true;
    await _saveAccounts(accounts);

    final session = _toSession(accounts[idx]);
    await _persistSession(session);
    return session;
  }

  @override
  Future<AuthSession?> completeEmailLinkVerification() async => _currentSession;

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    await _delay();
    final norm = identifier.trim().toLowerCase();
    final accounts = _loadAccounts();
    final idx = accounts.indexWhere(
      (a) =>
          (a.email != null && a.email!.toLowerCase() == norm) ||
          (a.phone != null &&
              _normalizePhone(a.phone) == _normalizePhone(identifier)),
    );
    if (idx < 0) {
      throw const AuthException('No account found for that email or phone.');
    }
    final account = accounts[idx];
    if (!account.verified) {
      throw const AuthException('Account is not verified yet.');
    }
    if (account.password != password) {
      throw const AuthException('Incorrect password.');
    }

    final session = _toSession(account);
    await _persistSession(session);
    return session;
  }

  @override
  Future<void> requestPasswordReset({
    required String identifier,
    required OtpChannel channel,
  }) async {
    await _delay();
    final norm = _normalizeIdentifier(identifier, channel);
    final accounts = _loadAccounts();
    final exists = accounts.any((a) => _matchesIdentifier(a, norm));
    if (!exists) {
      throw const AuthException('No registered account matched that contact.');
    }
    _recordOtpSent(norm, OtpPurpose.passwordReset);
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
    required OtpChannel channel,
  }) async {
    await _delay();
    if (code.trim() != devOtpCode) {
      throw const AuthException('Invalid OTP code. Use 123456 in mock mode.');
    }
    if (newPassword.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }

    final norm = _normalizeIdentifier(identifier, channel);
    final accounts = _loadAccounts();
    final idx = accounts.indexWhere((a) => _matchesIdentifier(a, norm));
    if (idx < 0) {
      throw const AuthException('Account not found.');
    }
    accounts[idx].password = newPassword;
    accounts[idx].verified = true;
    await _saveAccounts(accounts);
  }

  @override
  Future<void> resendOtp({
    required String identifier,
    required OtpChannel channel,
    required OtpPurpose purpose,
  }) async {
    await _delay();
    final norm = _normalizeIdentifier(identifier, channel);
    final key = '${purpose.name}:$norm';
    final last = _lastOtpSentAt[key];
    if (last != null) {
      final elapsed = _clock().difference(last);
      if (elapsed < resendCooldown) {
        final remaining = (resendCooldown - elapsed).inSeconds + 1;
        throw AuthException(
          'Please wait ${remaining}s before requesting another OTP.',
        );
      }
    }
    _lastOtpSentAt[key] = _clock();
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final session = _currentSession;
    if (session == null) return;

    final accounts = _loadAccounts();
    final idx = accounts.indexWhere((a) => a.userId == session.userId);
    if (idx >= 0) {
      accounts[idx].displayName = displayName.trim();
      await _saveAccounts(accounts);
    }

    await _persistSession(session.copyWith(displayName: displayName.trim()));
  }

  @override
  Future<void> signOut() async {
    _currentSession = null;
    await _sessionStorage.delete(_sessionStorageKey);
    _controller.add(null);
  }

  @override
  void dispose() {
    _controller.close();
  }

  Future<void> _delay() async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
  }

  void _recordOtpSent(String normIdentifier, OtpPurpose purpose) {
    _lastOtpSentAt['${purpose.name}:$normIdentifier'] = _clock();
  }

  Future<void> _persistSession(AuthSession session) async {
    _currentSession = session;
    await _sessionStorage.write(
      _sessionStorageKey,
      jsonEncode(session.toJson()),
    );
    _controller.add(session);
  }

  AuthSession _toSession(_MockAccount account) => AuthSession(
        userId: account.userId,
        displayName: account.displayName,
        email: account.email,
        phone: account.phone,
        isMock: true,
      );

  List<_MockAccount> _loadAccounts() {
    final raw = _prefs.getString(_usersPrefKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => _MockAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAccounts(List<_MockAccount> accounts) {
    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    return _prefs.setString(_usersPrefKey, encoded);
  }

  bool _matchesIdentifier(_MockAccount account, String norm) {
    if (account.email != null && account.email!.toLowerCase() == norm) {
      return true;
    }
    if (account.phone != null &&
        _normalizePhone(account.phone) == _normalizePhone(norm)) {
      return true;
    }
    return false;
  }

  String _normalizeIdentifier(String identifier, OtpChannel channel) {
    return channel == OtpChannel.email
        ? (_normalizeEmail(identifier) ?? identifier.trim().toLowerCase())
        : (_normalizePhone(identifier) ?? identifier.trim());
  }

  String? _normalizeEmail(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().toLowerCase();
    return trimmed.contains('@') ? trimmed : null;
  }

  String? _normalizePhone(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return cleaned.length >= 7 ? cleaned : null;
  }
}
