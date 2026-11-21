import 'package:cloud_firestore/cloud_firestore.dart';

import '../profile/profile_repository.dart';

/// Deterministic pair document ID for a 1-on-1 friendship (`minUid_maxUid`).
String friendshipPairId(String uidA, String uidB) {
  final sorted = sortedParticipants(uidA, uidB);
  return '${sorted[0]}_${sorted[1]}';
}

/// Returns the two UIDs sorted lexicographically ascending.
List<String> sortedParticipants(String uidA, String uidB) {
  return uidA.compareTo(uidB) <= 0 ? [uidA, uidB] : [uidB, uidA];
}

/// Non-PII public profile visible to authenticated users in Module 8 & Module 9.
class PublicProfile {
  const PublicProfile({
    required this.uid,
    required this.displayName,
    this.bio = '',
  });

  final String uid;
  final String displayName;
  final String bio;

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

  factory PublicProfile.fromFirestore(String docId, Map<String, dynamic> data) {
    return PublicProfile(
      uid: (data['uid'] as String?) ?? docId,
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? (data['displayName'] as String).trim()
          : 'Reader',
      bio: (data['bio'] as String?) ?? '',
    );
  }

  factory PublicProfile.fromUserProfile(UserProfile profile) {
    return PublicProfile(
      uid: profile.userId,
      displayName: profile.displayName,
      bio: profile.bio,
    );
  }
}

enum FriendshipStatus {
  pending('pending'),
  accepted('accepted'),
  blocked('blocked');

  const FriendshipStatus(this.wireValue);
  final String wireValue;

  static FriendshipStatus fromWire(String? value) {
    return switch (value) {
      'accepted' => FriendshipStatus.accepted,
      'blocked' => FriendshipStatus.blocked,
      _ => FriendshipStatus.pending,
    };
  }
}

class FriendshipRecord {
  const FriendshipRecord({
    required this.pairId,
    required this.participants,
    required this.requesterId,
    required this.addresseeId,
    required this.status,
    this.blockedBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String pairId;
  final List<String> participants;
  final String requesterId;
  final String addresseeId;
  final FriendshipStatus status;
  final String? blockedBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  String otherUserId(String myUid) {
    return requesterId == myUid ? addresseeId : requesterId;
  }

  bool isIncomingFor(String myUid) =>
      status == FriendshipStatus.pending && addresseeId == myUid;

  bool isOutgoingFor(String myUid) =>
      status == FriendshipStatus.pending && requesterId == myUid;

  bool isBlockedByMe(String myUid) =>
      status == FriendshipStatus.blocked && blockedBy == myUid;

  bool isBlockedByOther(String myUid) =>
      status == FriendshipStatus.blocked &&
      blockedBy != null &&
      blockedBy != myUid;

  Map<String, dynamic> toFirestore() => {
        'pairId': pairId,
        'participants': participants,
        'requesterId': requesterId,
        'addresseeId': addresseeId,
        'status': status.wireValue,
        'blockedBy': blockedBy,
        'createdAt': Timestamp.fromDate(createdAt.toUtc()),
        'updatedAt': Timestamp.fromDate(updatedAt.toUtc()),
      };

  factory FriendshipRecord.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final rawParticipants = (data['participants'] as List<dynamic>?) ?? const [];
    final participants = rawParticipants.whereType<String>().toList(growable: false);
    final requesterId = (data['requesterId'] as String?) ??
        (participants.isNotEmpty ? participants.first : '');
    final addresseeId = (data['addresseeId'] as String?) ??
        (participants.length > 1 ? participants[1] : '');

    return FriendshipRecord(
      pairId: (data['pairId'] as String?) ?? docId,
      participants: participants.length == 2
          ? participants
          : sortedParticipants(requesterId, addresseeId),
      requesterId: requesterId,
      addresseeId: addresseeId,
      status: FriendshipStatus.fromWire(data['status'] as String?),
      blockedBy: data['blockedBy'] as String?,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  static DateTime _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.parse(value).toUtc();
    return DateTime.now().toUtc();
  }
}

class FriendEntry {
  const FriendEntry({
    required this.friendship,
    required this.profile,
  });

  final FriendshipRecord friendship;
  final PublicProfile profile;
}
