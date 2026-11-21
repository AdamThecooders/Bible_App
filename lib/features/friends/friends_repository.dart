import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_providers.dart';
import '../profile/profile_repository.dart';
import '../share_codes/share_code_models.dart';
import '../share_codes/share_code_repository.dart';
import 'friends_models.dart';

class FriendsException implements Exception {
  const FriendsException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class FriendsRepository {
  Stream<List<FriendEntry>> watchRelationships(String currentUid);

  Future<List<PublicProfile>> searchUsers({
    required String query,
    required String excludeUid,
  });

  Future<PublicProfile?> getPublicProfile(String uid);

  Future<void> sendFriendRequest({
    required String currentUid,
    required String targetUid,
  });

  Future<void> acceptFriendRequest({
    required String pairId,
    required String currentUid,
  });

  Future<void> removeOrDeclineFriendship({required String pairId});

  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
  });

  Future<void> unblockUser({
    required String pairId,
    required String currentUid,
  });
}

class MockFriendsRepository implements FriendsRepository {
  MockFriendsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<FriendEntry>> watchRelationships(String currentUid) {
    final query = _db.select(_db.mockFriendships)
      ..where(
        (f) => f.requesterId.equals(currentUid) | f.addresseeId.equals(currentUid),
      )
      ..orderBy([(f) => OrderingTerm.desc(f.updatedAt)]);

    return query.watch().asyncMap((rows) async {
      final otherIds = rows
          .map((r) => r.requesterId == currentUid ? r.addresseeId : r.requesterId)
          .toSet()
          .toList(growable: false);
      final profiles = await _loadProfiles(otherIds);

      return rows.map((row) {
        final otherId =
            row.requesterId == currentUid ? row.addresseeId : row.requesterId;
        final record = FriendshipRecord(
          pairId: row.pairId,
          participants: sortedParticipants(row.requesterId, row.addresseeId),
          requesterId: row.requesterId,
          addresseeId: row.addresseeId,
          status: FriendshipStatus.fromWire(row.status),
          blockedBy: row.blockedBy,
          createdAt: row.createdAt.toUtc(),
          updatedAt: row.updatedAt.toUtc(),
        );
        final profile = profiles[otherId] ??
            PublicProfile(uid: otherId, displayName: 'Reader');
        return FriendEntry(friendship: record, profile: profile);
      }).toList(growable: false);
    });
  }

  @override
  Future<List<PublicProfile>> searchUsers({
    required String query,
    required String excludeUid,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final rows = await _db.select(_db.mockProfiles).get();
    final isEmailSearch = q.contains('@');

    final matches = <PublicProfile>[];
    for (final row in rows) {
      if (row.userId == excludeUid) continue;
      final matched = isEmailSearch
          ? (row.email != null && row.email!.trim().toLowerCase() == q)
          : row.displayName.toLowerCase().contains(q);
      if (matched) {
        matches.add(
          PublicProfile(
            uid: row.userId,
            displayName: row.displayName,
            bio: row.bio,
          ),
        );
      }
    }
    matches.sort(
      (a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return matches;
  }

  @override
  Future<PublicProfile?> getPublicProfile(String uid) async {
    final row = await (_db.select(_db.mockProfiles)
          ..where((p) => p.userId.equals(uid)))
        .getSingleOrNull();
    if (row == null) return null;
    return PublicProfile(
      uid: row.userId,
      displayName: row.displayName,
      bio: row.bio,
    );
  }

  @override
  Future<void> sendFriendRequest({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) {
      throw const FriendsException('You cannot send a friend request to yourself.');
    }

    final pairId = friendshipPairId(currentUid, targetUid);
    final existing = await (_db.select(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .getSingleOrNull();

    if (existing != null) {
      final status = FriendshipStatus.fromWire(existing.status);
      if (status == FriendshipStatus.accepted) {
        throw const FriendsException('You are already friends with this reader.');
      }
      if (status == FriendshipStatus.blocked) {
        throw const FriendsException('Unable to send a friend request.');
      }
      if (existing.requesterId == currentUid) {
        throw const FriendsException('Friend request already sent.');
      }
      // Mutual incoming request -> accept immediately.
      await acceptFriendRequest(pairId: pairId, currentUid: currentUid);
      return;
    }

    final now = DateTime.now().toUtc();
    await _db.into(_db.mockFriendships).insert(
          MockFriendshipsCompanion.insert(
            pairId: pairId,
            requesterId: currentUid,
            addresseeId: targetUid,
            status: FriendshipStatus.pending.wireValue,
            blockedBy: const Value(null),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  @override
  Future<void> acceptFriendRequest({
    required String pairId,
    required String currentUid,
  }) async {
    final existing = await (_db.select(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .getSingleOrNull();
    if (existing == null) {
      throw const FriendsException('Friend request no longer exists.');
    }
    if (existing.status != FriendshipStatus.pending.wireValue ||
        existing.addresseeId != currentUid) {
      throw const FriendsException('You cannot accept this friend request.');
    }

    await (_db.update(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .write(
      MockFriendshipsCompanion(
        status: Value(FriendshipStatus.accepted.wireValue),
        blockedBy: const Value(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> removeOrDeclineFriendship({required String pairId}) async {
    await (_db.delete(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .go();
  }

  @override
  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) {
      throw const FriendsException('You cannot block yourself.');
    }
    final pairId = friendshipPairId(currentUid, targetUid);
    final existing = await (_db.select(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .getSingleOrNull();
    final now = DateTime.now().toUtc();

    if (existing == null) {
      await _db.into(_db.mockFriendships).insert(
            MockFriendshipsCompanion.insert(
              pairId: pairId,
              requesterId: currentUid,
              addresseeId: targetUid,
              status: FriendshipStatus.blocked.wireValue,
              blockedBy: Value(currentUid),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    if (existing.status == FriendshipStatus.blocked.wireValue &&
        existing.blockedBy != currentUid) {
      throw const FriendsException('Unable to update block state.');
    }

    await (_db.update(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .write(
      MockFriendshipsCompanion(
        status: Value(FriendshipStatus.blocked.wireValue),
        blockedBy: Value(currentUid),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> unblockUser({
    required String pairId,
    required String currentUid,
  }) async {
    final existing = await (_db.select(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .getSingleOrNull();
    if (existing == null) return;
    if (existing.status != FriendshipStatus.blocked.wireValue ||
        existing.blockedBy != currentUid) {
      throw const FriendsException('Only the user who blocked can unblock.');
    }
    await (_db.delete(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .go();
  }

  Future<Map<String, PublicProfile>> _loadProfiles(List<String> uids) async {
    if (uids.isEmpty) return const {};
    final rows = await (_db.select(_db.mockProfiles)
          ..where((p) => p.userId.isIn(uids)))
        .get();
    return {
      for (final r in rows)
        r.userId: PublicProfile(
          uid: r.userId,
          displayName: r.displayName,
          bio: r.bio,
        ),
    };
  }
}

/// Cloud Firestore Friends repository matching `firestore.rules`:
/// - `friendships/{pairId}` (deterministic `minUid_maxUid`)
/// - `public_profiles/{uid}` (non-PII directory)
/// - `email_lookups/{sha256Email}` (get-only exact email resolution)
class FirebaseFriendsRepository implements FriendsRepository {
  FirebaseFriendsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _friendships =>
      _firestore.collection('friendships');

  CollectionReference<Map<String, dynamic>> get _publicProfiles =>
      _firestore.collection('public_profiles');

  CollectionReference<Map<String, dynamic>> get _emailLookups =>
      _firestore.collection('email_lookups');

  @override
  Stream<List<FriendEntry>> watchRelationships(String currentUid) {
    return _friendships
        .where('participants', arrayContains: currentUid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .asyncMap((snap) async {
      final records = snap.docs
          .map((d) => FriendshipRecord.fromFirestore(d.id, d.data()))
          .toList(growable: false);
      final otherIds = records
          .map((r) => r.otherUserId(currentUid))
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList(growable: false);
      final profiles = await _fetchProfilesBatch(otherIds);

      return records.map((record) {
        final otherId = record.otherUserId(currentUid);
        final profile = profiles[otherId] ??
            PublicProfile(uid: otherId, displayName: 'Reader');
        return FriendEntry(friendship: record, profile: profile);
      }).toList(growable: false);
    });
  }

  @override
  Future<List<PublicProfile>> searchUsers({
    required String query,
    required String excludeUid,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      if (trimmed.contains('@')) {
        final hash = hashEmailForLookup(trimmed);
        final lookup = await _emailLookups.doc(hash).get();
        final uid = lookup.data()?['uid'] as String?;
        if (uid == null || uid.isEmpty || uid == excludeUid) {
          return const [];
        }
        final profile = await getPublicProfile(uid);
        return profile == null ? const [] : [profile];
      }

      final lower = trimmed.toLowerCase();
      final prefixSnap = await _publicProfiles
          .where('displayNameLower', isGreaterThanOrEqualTo: lower)
          .where('displayNameLower', isLessThanOrEqualTo: '$lower\uf8ff')
          .orderBy('displayNameLower')
          .limit(25)
          .get();

      final results = <String, PublicProfile>{};
      for (final doc in prefixSnap.docs) {
        if (doc.id == excludeUid) continue;
        results[doc.id] = PublicProfile.fromFirestore(doc.id, doc.data());
      }

      // Fallback substring filter for middle-name or pre-Phase-3 legacy docs.
      if (results.isEmpty) {
        final fallbackSnap = await _publicProfiles.limit(50).get();
        for (final doc in fallbackSnap.docs) {
          if (doc.id == excludeUid) continue;
          final profile = PublicProfile.fromFirestore(doc.id, doc.data());
          if (profile.displayName.toLowerCase().contains(lower)) {
            results[doc.id] = profile;
          }
        }
      }

      final list = results.values.toList(growable: false)
        ..sort(
          (a, b) =>
              a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
        );
      return list;
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not search readers (${e.code}).',
      );
    }
  }

  @override
  Future<PublicProfile?> getPublicProfile(String uid) async {
    try {
      final doc = await _publicProfiles.doc(uid).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return PublicProfile.fromFirestore(doc.id, data);
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not load profile (${e.code}).',
      );
    }
  }

  @override
  Future<void> sendFriendRequest({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) {
      throw const FriendsException('You cannot send a friend request to yourself.');
    }

    final pairId = friendshipPairId(currentUid, targetUid);
    final participants = sortedParticipants(currentUid, targetUid);
    final ref = _friendships.doc(pairId);

    try {
      final existing = await ref.get();
      if (existing.exists && existing.data() != null) {
        final record = FriendshipRecord.fromFirestore(existing.id, existing.data()!);
        if (record.status == FriendshipStatus.accepted) {
          throw const FriendsException('You are already friends with this reader.');
        }
        if (record.status == FriendshipStatus.blocked) {
          throw const FriendsException('Unable to send a friend request.');
        }
        if (record.requesterId == currentUid) {
          throw const FriendsException('Friend request already sent.');
        }
        await acceptFriendRequest(pairId: pairId, currentUid: currentUid);
        return;
      }

      await ref.set({
        'pairId': pairId,
        'participants': participants,
        'requesterId': currentUid,
        'addresseeId': targetUid,
        'status': FriendshipStatus.pending.wireValue,
        'blockedBy': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FriendsException {
      rethrow;
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not send friend request (${e.code}).',
      );
    }
  }

  @override
  Future<void> acceptFriendRequest({
    required String pairId,
    required String currentUid,
  }) async {
    try {
      await _friendships.doc(pairId).update({
        'status': FriendshipStatus.accepted.wireValue,
        'blockedBy': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not accept friend request (${e.code}).',
      );
    }
  }

  @override
  Future<void> removeOrDeclineFriendship({required String pairId}) async {
    try {
      await _friendships.doc(pairId).delete();
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not update friendship (${e.code}).',
      );
    }
  }

  @override
  Future<void> blockUser({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) {
      throw const FriendsException('You cannot block yourself.');
    }
    final pairId = friendshipPairId(currentUid, targetUid);
    final participants = sortedParticipants(currentUid, targetUid);
    final ref = _friendships.doc(pairId);

    try {
      final existing = await ref.get();
      if (!existing.exists) {
        await ref.set({
          'pairId': pairId,
          'participants': participants,
          'requesterId': currentUid,
          'addresseeId': targetUid,
          'status': FriendshipStatus.blocked.wireValue,
          'blockedBy': currentUid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await ref.update({
          'status': FriendshipStatus.blocked.wireValue,
          'blockedBy': currentUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not block user (${e.code}).',
      );
    }
  }

  @override
  Future<void> unblockUser({
    required String pairId,
    required String currentUid,
  }) async {
    try {
      await _friendships.doc(pairId).delete();
    } on FirebaseException catch (e) {
      throw FriendsException(
        e.message ?? 'Could not unblock user (${e.code}).',
      );
    }
  }

  Future<Map<String, PublicProfile>> _fetchProfilesBatch(
    List<String> uids,
  ) async {
    if (uids.isEmpty) return const {};
    final map = <String, PublicProfile>{};
    const chunkSize = 30;
    for (var i = 0; i < uids.length; i += chunkSize) {
      final chunk = uids.sublist(
        i,
        i + chunkSize > uids.length ? uids.length : i + chunkSize,
      );
      final snap = await _publicProfiles
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final doc in snap.docs) {
        map[doc.id] = PublicProfile.fromFirestore(doc.id, doc.data());
      }
    }
    return map;
  }
}

final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  if (ref.watch(isMockBackendProvider)) {
    return MockFriendsRepository(ref.watch(appDatabaseProvider));
  }
  return FirebaseFriendsRepository(FirebaseFirestore.instance);
});

final relationshipsStreamProvider = StreamProvider<List<FriendEntry>>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(friendsRepositoryProvider).watchRelationships(session.userId);
});

final acceptedFriendsProvider = Provider<List<FriendEntry>>((ref) {
  final all = ref.watch(relationshipsStreamProvider).valueOrNull ?? const [];
  return all
      .where((e) => e.friendship.status == FriendshipStatus.accepted)
      .toList(growable: false);
});

final incomingRequestsProvider = Provider<List<FriendEntry>>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  final all = ref.watch(relationshipsStreamProvider).valueOrNull ?? const [];
  return all
      .where((e) => e.friendship.isIncomingFor(session.userId))
      .toList(growable: false);
});

final outgoingRequestsProvider = Provider<List<FriendEntry>>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  final all = ref.watch(relationshipsStreamProvider).valueOrNull ?? const [];
  return all
      .where((e) => e.friendship.isOutgoingFor(session.userId))
      .toList(growable: false);
});

final friendProfileProvider =
    FutureProvider.family<PublicProfile?, String>((ref, uid) async {
  return ref.watch(friendsRepositoryProvider).getPublicProfile(uid);
});

/// Strictly loads ONLY Public share codes (`isPublic == true`) for a friend (Rule 5).
final friendPublicCodesProvider =
    FutureProvider.family<List<ShareCodeSummary>, String>((ref, uid) async {
  return ref.watch(shareCodeRepositoryProvider).listPublicCodesByOwner(uid);
});
