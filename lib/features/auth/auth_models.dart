enum OtpChannel { email, sms }

enum OtpPurpose { registration, passwordReset }

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.displayName,
    this.email,
    this.phone,
    this.isMock = false,
  });

  final String userId;
  final String displayName;
  final String? email;
  final String? phone;
  final bool isMock;

  String get contactLabel => email ?? phone ?? userId;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'displayName': displayName,
        'email': email,
        'phone': phone,
        'isMock': isMock,
      };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      userId: json['userId'] as String,
      displayName: (json['displayName'] as String?) ?? 'Reader',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      isMock: (json['isMock'] as bool?) ?? false,
    );
  }

  AuthSession copyWith({
    String? userId,
    String? displayName,
    String? email,
    String? phone,
    bool? isMock,
  }) {
    return AuthSession(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isMock: isMock ?? this.isMock,
    );
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class EmailVerificationRequiredException extends AuthException {
  const EmailVerificationRequiredException({
    required this.email,
    String message =
        'Please verify your email via the link sent to your inbox before signing in.',
  }) : super(message);

  final String email;
}
