import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';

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

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserProfile> ensureProfile(AuthSession session) async {
    final existing = await _client
        .from('profiles')
        .select()
        .eq('id', session.userId)
        .maybeSingle();

    if (existing != null) {
      return UserProfile(
        userId: session.userId,
        displayName: (existing['display_name'] as String?) ?? session.displayName,
        bio: (existing['bio'] as String?) ?? '',
        email: session.email,
        phone: session.phone,
      );
    }

    await _client.from('profiles').upsert({
      'id': session.userId,
      'display_name': session.displayName,
      'bio': '',
    });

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
    await _client.from('profiles').upsert({
      'id': userId,
      'display_name': cleanName,
      'bio': cleanBio,
    });
    return UserProfile(
      userId: userId,
      displayName: cleanName,
      bio: cleanBio,
      email: email,
      phone: phone,
    );
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (AppConfig.isLiveSupabase) {
    return SupabaseProfileRepository(Supabase.instance.client);
  }
  return MockProfileRepository(ref.watch(appDatabaseProvider));
});

final currentUserProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return null;
  return ref.watch(profileRepositoryProvider).ensureProfile(session);
});
