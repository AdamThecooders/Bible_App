import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';

/// Deterministic SHA-256 hex digest of a normalized email address, used for
/// privacy-preserving exact-email friend discovery without exposing PII.
String hashEmailForLookup(String email) {
  final normalized = email.trim().toLowerCase();
  return sha256.convert(utf8.encode(normalized)).toString();
}

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.displayName,
    this.bio = '',
    this.email,
    this.phone,
  });

  final String userId;
  final String displayName;
  final String bio;
  final String? email;
  final String? phone;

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

  UserProfile copyWith({
    String? displayName,
    String? bio,
  }) {
    return UserProfile(
      userId: userId,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      email: email,
      phone: phone,
    );
  }
}

abstract class ProfileRepository {
  Future<UserProfile> ensureProfile(AuthSession session);
  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    required String bio,
    String? email,
    String? phone,
  });
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._db);

  final AppDatabase _db;

  @override
  Future<UserProfile> ensureProfile(AuthSession session) async {
    final existing = await (_db.select(_db.mockProfiles)
          ..where((p) => p.userId.equals(session.userId)))
        .getSingleOrNull();
    if (existing != null) {
      return UserProfile(
        userId: existing.userId,
        displayName: existing.displayName,
        bio: existing.bio,
        email: existing.email ?? session.email,
        phone: existing.phone ?? session.phone,
      );
    }

    await _db.into(_db.mockProfiles).insert(
          MockProfilesCompanion.insert(
            userId: session.userId,
            displayName: session.displayName,
            bio: const Value(''),
            email: Value(session.email),
            phone: Value(session.phone),
            updatedAt: DateTime.now().toUtc(),
          ),
        );

    return UserProfile(
      userId: session.userId,
      displayName: session.displayName,
      email: session.email,
      phone: session.phone,
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    required String bio,
    String? email,
    String? phone,
  }) async {
    final cleanName = displayName.trim();
    final cleanBio = bio.trim();
    await _db.into(_db.mockProfiles).insertOnConflictUpdate(
          MockProfilesCompanion.insert(
            userId: userId,
            displayName: cleanName,
            bio: Value(cleanBio),
            email: Value(email),
            phone: Value(phone),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    return UserProfile(
      userId: userId,
      displayName: cleanName,
      bio: cleanBio,
      email: email,
      phone: phone,
    );
  }
}

/// Cloud Firestore profile repository matching `firestore.rules`:
/// - `users/{uid}` (owner-only private profile with email/phone PII)
/// - `public_profiles/{uid}` (authenticated-readable directory with NO PII)
class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _firestore.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _publicRef(String uid) =>
      _firestore.collection('public_profiles').doc(uid);

  DocumentReference<Map<String, dynamic>> _emailLookupRef(String email) =>
      _firestore.collection('email_lookups').doc(hashEmailForLookup(email));

  @override
  Future<UserProfile> ensureProfile(AuthSession session) async {
    final userRef = _userRef(session.userId);
    final pubRef = _publicRef(session.userId);

    final snapshots = await Future.wait([userRef.get(), pubRef.get()]);
    final userDoc = snapshots[0];
    final pubDoc = snapshots[1];
    final userData = userDoc.data();
    final pubData = pubDoc.data();

    final resolvedName = _sanitizeDisplayName(
      (userData?['displayName'] as String?) ??
          (pubData?['displayName'] as String?) ??
          session.displayName,
    );
    final resolvedNameLower = resolvedName.toLowerCase();
    final resolvedBio = _sanitizeBio(
      (userData?['bio'] as String?) ?? (pubData?['bio'] as String?) ?? '',
    );
    final resolvedEmail =
        _sanitizeEmail((userData?['email'] as String?) ?? session.email);
    final resolvedPhone =
        _sanitizePhone((userData?['phone'] as String?) ?? session.phone);

    DocumentSnapshot<Map<String, dynamic>>? emailLookupDoc;
    DocumentReference<Map<String, dynamic>>? emailLookupRef;
    if (resolvedEmail != null) {
      emailLookupRef = _emailLookupRef(resolvedEmail);
      emailLookupDoc = await emailLookupRef.get();
    }

    final needsPublicBackfill = pubDoc.exists &&
        (pubData?['displayNameLower'] as String?) != resolvedNameLower;
    final needsEmailLookupCreate =
        emailLookupRef != null && emailLookupDoc != null && !emailLookupDoc.exists;

    if (!userDoc.exists ||
        !pubDoc.exists ||
        needsPublicBackfill ||
        needsEmailLookupCreate) {
      final batch = _firestore.batch();
      if (!userDoc.exists) {
        batch.set(userRef, {
          'displayName': resolvedName,
          'bio': resolvedBio,
          'email': resolvedEmail,
          'phone': resolvedPhone,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      if (!pubDoc.exists) {
        batch.set(pubRef, {
          'uid': session.userId,
          'displayName': resolvedName,
          'displayNameLower': resolvedNameLower,
          'bio': resolvedBio,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (needsPublicBackfill) {
        batch.update(pubRef, {
          'displayName': resolvedName,
          'displayNameLower': resolvedNameLower,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      if (needsEmailLookupCreate) {
        batch.set(emailLookupRef, {
          'uid': session.userId,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }

    return UserProfile(
      userId: session.userId,
      displayName: resolvedName,
      bio: resolvedBio,
      email: resolvedEmail,
      phone: resolvedPhone,
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    required String bio,
    String? email,
    String? phone,
  }) async {
    final cleanName = _sanitizeDisplayName(displayName);
    final cleanNameLower = cleanName.toLowerCase();
    final cleanBio = _sanitizeBio(bio);
    final cleanEmail = _sanitizeEmail(email);
    final cleanPhone = _sanitizePhone(phone);

    final userRef = _userRef(userId);
    final pubRef = _publicRef(userId);
    final snapshots = await Future.wait([userRef.get(), pubRef.get()]);
    final userExists = snapshots[0].exists;
    final pubExists = snapshots[1].exists;

    DocumentReference<Map<String, dynamic>>? emailLookupRef;
    bool emailLookupExists = false;
    if (cleanEmail != null) {
      emailLookupRef = _emailLookupRef(cleanEmail);
      emailLookupExists = (await emailLookupRef.get()).exists;
    }

    final batch = _firestore.batch();
    if (userExists) {
      batch.update(userRef, {
        'displayName': cleanName,
        'bio': cleanBio,
        'email': cleanEmail,
        'phone': cleanPhone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(userRef, {
        'displayName': cleanName,
        'bio': cleanBio,
        'email': cleanEmail,
        'phone': cleanPhone,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    if (pubExists) {
      batch.update(pubRef, {
        'displayName': cleanName,
        'displayNameLower': cleanNameLower,
        'bio': cleanBio,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(pubRef, {
        'uid': userId,
        'displayName': cleanName,
        'displayNameLower': cleanNameLower,
        'bio': cleanBio,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    if (emailLookupRef != null && !emailLookupExists) {
      batch.set(emailLookupRef, {
        'uid': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    return UserProfile(
      userId: userId,
      displayName: cleanName,
      bio: cleanBio,
      email: cleanEmail,
      phone: cleanPhone,
    );
  }

  static String _sanitizeDisplayName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Reader';
    return trimmed.length <= 80 ? trimmed : trimmed.substring(0, 80);
  }

  static String _sanitizeBio(String raw) {
    final trimmed = raw.trim();
    return trimmed.length <= 300 ? trimmed : trimmed.substring(0, 300);
  }

  static String? _sanitizeEmail(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.length <= 254 ? trimmed : trimmed.substring(0, 254);
  }

  static String? _sanitizePhone(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.length <= 32 ? trimmed : trimmed.substring(0, 32);
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (ref.watch(isMockBackendProvider)) {
    return MockProfileRepository(ref.watch(appDatabaseProvider));
  }
  return FirebaseProfileRepository(FirebaseFirestore.instance);
});

final currentUserProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return null;
  return ref.watch(profileRepositoryProvider).ensureProfile(session);
});
