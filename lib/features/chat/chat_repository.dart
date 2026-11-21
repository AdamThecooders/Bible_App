import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../auth/auth_providers.dart';
import '../friends/friends_models.dart';
import '../share_codes/share_code_models.dart';
import 'chat_models.dart';

class ChatException implements Exception {
  const ChatException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class ChatRepository {
  Stream<List<ChatConversation>> watchConversations(String currentUid);

  Stream<ChatConversation?> watchConversation(String conversationId);

  Stream<List<ChatMessage>> watchMessages(
    String conversationId, {
    int limit = 100,
  });

  Future<ChatConversation> openOrCreateDm({
    required PublicProfile currentUser,
    required PublicProfile friend,
  });

  Future<ChatConversation> createGroupChat({
    required String title,
    required PublicProfile creator,
    required List<PublicProfile> invitedFriends,
  });

  Future<void> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
  });

  Future<void> sendVerseMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required VerseAnchor anchor,
    String caption = '',
  });

  Future<void> sendShareCodeMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required ShareCodeSummary code,
    String caption = '',
  });

  Future<void> addGroupMembers({
    required String conversationId,
    required String actorId,
    required String actorName,
    required List<PublicProfile> newMembers,
  });

  Future<void> renameGroup({
    required String conversationId,
    required String newTitle,
  });

  Future<void> leaveGroup({
    required String conversationId,
    required String userId,
    required String actorName,
  });

  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  });
}

String _clamp(String value, int maxLen) =>
    value.length <= maxLen ? value : value.substring(0, maxLen);

String _safeName(String raw) {
  final t = raw.trim();
  return t.isEmpty ? 'Reader' : _clamp(t, 80);
}

class MockChatRepository implements ChatRepository {
  MockChatRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  @override
  Stream<List<ChatConversation>> watchConversations(String currentUid) {
    final query = _db.select(_db.mockConversations)
      ..orderBy([(c) => OrderingTerm.desc(c.updatedAt)]);
    return query.watch().map((rows) {
      return rows
          .map(_mapConversation)
          .where((c) => c.memberIds.contains(currentUid))
          .toList(growable: false);
    });
  }

  @override
  Stream<ChatConversation?> watchConversation(String conversationId) {
    return (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapConversation(row));
  }

  @override
  Stream<List<ChatMessage>> watchMessages(
    String conversationId, {
    int limit = 100,
  }) {
    final query = _db.select(_db.mockMessages)
      ..where((m) => m.conversationId.equals(conversationId))
      ..orderBy([(m) => OrderingTerm.desc(m.createdAt)])
      ..limit(limit);
    return query.watch().map(
          (rows) => rows.map(_mapMessage).toList(growable: false),
        );
  }

  @override
  Future<ChatConversation> openOrCreateDm({
    required PublicProfile currentUser,
    required PublicProfile friend,
  }) async {
    if (currentUser.uid == friend.uid) {
      throw const ChatException('You cannot start a direct message with yourself.');
    }
    final pairId = friendshipPairId(currentUser.uid, friend.uid);
    final friendship = await (_db.select(_db.mockFriendships)
          ..where((f) => f.pairId.equals(pairId)))
        .getSingleOrNull();
    if (friendship == null ||
        friendship.status != FriendshipStatus.accepted.wireValue) {
      throw const ChatException('You can only message accepted friends.');
    }

    final convId = dmConversationId(currentUser.uid, friend.uid);
    final existing = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(convId)))
        .getSingleOrNull();
    if (existing != null) {
      return _mapConversation(existing);
    }

    final members = sortedParticipants(currentUser.uid, friend.uid);
    final names = {
      currentUser.uid: _safeName(currentUser.displayName),
      friend.uid: _safeName(friend.displayName),
    };
    final now = DateTime.now().toUtc();
    final readAt = {currentUser.uid: now.toIso8601String()};

    await _db.into(_db.mockConversations).insert(
          MockConversationsCompanion.insert(
            id: convId,
            type: ConversationType.dm.wireValue,
            dmPairId: Value(pairId),
            title: const Value(''),
            createdBy: currentUser.uid,
            memberIdsJson: jsonEncode(members),
            memberNamesJson: jsonEncode(names),
            lastMessageText: const Value(''),
            lastMessageSenderId: const Value(null),
            lastMessageType: Value(ChatMessageType.system.wireValue),
            lastMessageAt: now,
            lastReadAtJson: Value(jsonEncode(readAt)),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final created = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(convId)))
        .getSingle();
    return _mapConversation(created);
  }

  @override
  Future<ChatConversation> createGroupChat({
    required String title,
    required PublicProfile creator,
    required List<PublicProfile> invitedFriends,
  }) async {
    final cleanTitle = _clamp(title.trim(), 80);
    if (cleanTitle.isEmpty) {
      throw const ChatException('Enter a group chat name.');
    }

    final uniqueMembers = <String, PublicProfile>{
      creator.uid: creator,
      for (final f in invitedFriends) f.uid: f,
    };
    if (uniqueMembers.length < 2) {
      throw const ChatException('Select at least one friend for the group.');
    }
    if (uniqueMembers.length > 50) {
      throw const ChatException('Groups can have up to 50 members.');
    }

    final convId = 'gc_${_uuid.v4()}';
    final now = DateTime.now().toUtc();
    final memberIds = uniqueMembers.keys.toList(growable: false);
    final memberNames = {
      for (final entry in uniqueMembers.entries)
        entry.key: _safeName(entry.value.displayName),
    };
    final systemText =
        '${_safeName(creator.displayName)} created "$cleanTitle".';

    await _db.into(_db.mockConversations).insert(
          MockConversationsCompanion.insert(
            id: convId,
            type: ConversationType.group.wireValue,
            dmPairId: const Value(null),
            title: Value(cleanTitle),
            createdBy: creator.uid,
            memberIdsJson: jsonEncode(memberIds),
            memberNamesJson: jsonEncode(memberNames),
            lastMessageText: Value(_clamp(systemText, 500)),
            lastMessageSenderId: Value(creator.uid),
            lastMessageType: Value(ChatMessageType.system.wireValue),
            lastMessageAt: now,
            lastReadAtJson: Value(
              jsonEncode({creator.uid: now.toIso8601String()}),
            ),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await _db.into(_db.mockMessages).insert(
          MockMessagesCompanion.insert(
            id: _uuid.v4(),
            conversationId: convId,
            senderId: creator.uid,
            senderName: _safeName(creator.displayName),
            type: ChatMessageType.system.wireValue,
            bodyText: Value(systemText),
            createdAt: now,
          ),
        );

    final created = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(convId)))
        .getSingle();
    return _mapConversation(created);
  }

  @override
  Future<void> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final trimmed = _clamp(text.trim(), 4000);
    if (trimmed.isEmpty) return;

    await _assertCanPost(conversationId, senderId);
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _db.into(_db.mockMessages).insert(
            MockMessagesCompanion.insert(
              id: _uuid.v4(),
              conversationId: conversationId,
              senderId: senderId,
              senderName: _safeName(senderName),
              type: ChatMessageType.text.wireValue,
              bodyText: Value(trimmed),
              createdAt: now,
            ),
          );
      await _updateConversationPreview(
        conversationId: conversationId,
        senderId: senderId,
        type: ChatMessageType.text,
        previewText: _clamp(trimmed, 500),
        now: now,
      );
    });
  }

  @override
  Future<void> sendVerseMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required VerseAnchor anchor,
    String caption = '',
  }) async {
    await _assertCanPost(conversationId, senderId);
    final cleanCaption = _clamp(caption.trim(), 4000);
    final now = DateTime.now().toUtc();
    final preview = cleanCaption.isEmpty
        ? 'Scripture: ${anchor.displayLabel}'
        : '${anchor.displayLabel} — $cleanCaption';

    await _db.transaction(() async {
      await _db.into(_db.mockMessages).insert(
            MockMessagesCompanion.insert(
              id: _uuid.v4(),
              conversationId: conversationId,
              senderId: senderId,
              senderName: _safeName(senderName),
              type: ChatMessageType.verse.wireValue,
              bodyText: Value(cleanCaption),
              verseAnchorJson: Value(jsonEncode(anchor.toJson())),
              createdAt: now,
            ),
          );
      await _updateConversationPreview(
        conversationId: conversationId,
        senderId: senderId,
        type: ChatMessageType.verse,
        previewText: _clamp(preview, 500),
        now: now,
      );
    });
  }

  @override
  Future<void> sendShareCodeMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required ShareCodeSummary code,
    String caption = '',
  }) async {
    await _assertCanPost(conversationId, senderId);
    final cleanCaption = _clamp(caption.trim(), 4000);
    final now = DateTime.now().toUtc();
    final preview = 'Shared Notes: ${code.title} (${code.code})';

    await _db.transaction(() async {
      await _db.into(_db.mockMessages).insert(
            MockMessagesCompanion.insert(
              id: _uuid.v4(),
              conversationId: conversationId,
              senderId: senderId,
              senderName: _safeName(senderName),
              type: ChatMessageType.shareCode.wireValue,
              bodyText: Value(cleanCaption),
              shareCode: Value(code.code),
              shareCodeTitle: Value(_clamp(code.title, 120)),
              shareCodeNoteCount: Value(code.noteCount),
              createdAt: now,
            ),
          );
      await _updateConversationPreview(
        conversationId: conversationId,
        senderId: senderId,
        type: ChatMessageType.shareCode,
        previewText: _clamp(preview, 500),
        now: now,
      );
    });
  }

  @override
  Future<void> addGroupMembers({
    required String conversationId,
    required String actorId,
    required String actorName,
    required List<PublicProfile> newMembers,
  }) async {
    if (newMembers.isEmpty) return;
    final row = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .getSingleOrNull();
    if (row == null) throw const ChatException('Group conversation not found.');
    final conv = _mapConversation(row);
    if (!conv.isGroup) throw const ChatException('Cannot add members to a DM.');
    if (!conv.memberIds.contains(actorId)) {
      throw const ChatException('You are not a member of this group.');
    }

    final updatedIds = [...conv.memberIds];
    final updatedNames = Map<String, String>.from(conv.memberNames);
    final addedNames = <String>[];
    for (final m in newMembers) {
      if (!updatedIds.contains(m.uid)) {
        updatedIds.add(m.uid);
        updatedNames[m.uid] = _safeName(m.displayName);
        addedNames.add(_safeName(m.displayName));
      }
    }
    if (addedNames.isEmpty) return;
    if (updatedIds.length > 50) {
      throw const ChatException('Groups can have up to 50 members.');
    }

    final now = DateTime.now().toUtc();
    final systemText = '${_safeName(actorName)} added ${addedNames.join(', ')}.';

    await _db.transaction(() async {
      await _db.into(_db.mockMessages).insert(
            MockMessagesCompanion.insert(
              id: _uuid.v4(),
              conversationId: conversationId,
              senderId: actorId,
              senderName: _safeName(actorName),
              type: ChatMessageType.system.wireValue,
              bodyText: Value(systemText),
              createdAt: now,
            ),
          );
      final reads = Map<String, DateTime>.from(conv.lastReadAt)
        ..[actorId] = now;
      await (_db.update(_db.mockConversations)
            ..where((c) => c.id.equals(conversationId)))
          .write(
        MockConversationsCompanion(
          memberIdsJson: Value(jsonEncode(updatedIds)),
          memberNamesJson: Value(jsonEncode(updatedNames)),
          lastMessageText: Value(_clamp(systemText, 500)),
          lastMessageSenderId: Value(actorId),
          lastMessageType: Value(ChatMessageType.system.wireValue),
          lastMessageAt: Value(now),
          lastReadAtJson: Value(
            jsonEncode({
              for (final e in reads.entries) e.key: e.value.toIso8601String(),
            }),
          ),
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> renameGroup({
    required String conversationId,
    required String newTitle,
  }) async {
    final clean = _clamp(newTitle.trim(), 80);
    if (clean.isEmpty) {
      throw const ChatException('Group name cannot be empty.');
    }
    await (_db.update(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .write(
      MockConversationsCompanion(
        title: Value(clean),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> leaveGroup({
    required String conversationId,
    required String userId,
    required String actorName,
  }) async {
    final row = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .getSingleOrNull();
    if (row == null) return;
    final conv = _mapConversation(row);
    if (!conv.isGroup || !conv.memberIds.contains(userId)) return;

    final now = DateTime.now().toUtc();
    final systemText = '${_safeName(actorName)} left the group.';
    final remaining =
        conv.memberIds.where((id) => id != userId).toList(growable: false);

    await _db.transaction(() async {
      await _db.into(_db.mockMessages).insert(
            MockMessagesCompanion.insert(
              id: _uuid.v4(),
              conversationId: conversationId,
              senderId: userId,
              senderName: _safeName(actorName),
              type: ChatMessageType.system.wireValue,
              bodyText: Value(systemText),
              createdAt: now,
            ),
          );
      await (_db.update(_db.mockConversations)
            ..where((c) => c.id.equals(conversationId)))
          .write(
        MockConversationsCompanion(
          memberIdsJson: Value(jsonEncode(remaining)),
          lastMessageText: Value(_clamp(systemText, 500)),
          lastMessageSenderId: Value(userId),
          lastMessageType: Value(ChatMessageType.system.wireValue),
          lastMessageAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    final row = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .getSingleOrNull();
    if (row == null) return;
    final conv = _mapConversation(row);
    final reads = Map<String, DateTime>.from(conv.lastReadAt)
      ..[userId] = DateTime.now().toUtc();
    await (_db.update(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .write(
      MockConversationsCompanion(
        lastReadAtJson: Value(
          jsonEncode({
            for (final e in reads.entries) e.key: e.value.toIso8601String(),
          }),
        ),
      ),
    );
  }

  Future<void> _assertCanPost(String conversationId, String senderId) async {
    final row = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .getSingleOrNull();
    if (row == null) throw const ChatException('Conversation not found.');
    final conv = _mapConversation(row);
    if (!conv.memberIds.contains(senderId)) {
      throw const ChatException('You are no longer a member of this chat.');
    }
    if (conv.isDm && conv.dmPairId != null) {
      final friendship = await (_db.select(_db.mockFriendships)
            ..where((f) => f.pairId.equals(conv.dmPairId!)))
          .getSingleOrNull();
      if (friendship == null ||
          friendship.status != FriendshipStatus.accepted.wireValue) {
        throw const ChatException(
          'Direct messages require an accepted friendship.',
        );
      }
    }
  }

  Future<void> _updateConversationPreview({
    required String conversationId,
    required String senderId,
    required ChatMessageType type,
    required String previewText,
    required DateTime now,
  }) async {
    final row = await (_db.select(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .getSingle();
    final conv = _mapConversation(row);
    final reads = Map<String, DateTime>.from(conv.lastReadAt)
      ..[senderId] = now;

    await (_db.update(_db.mockConversations)
          ..where((c) => c.id.equals(conversationId)))
        .write(
      MockConversationsCompanion(
        lastMessageText: Value(previewText),
        lastMessageSenderId: Value(senderId),
        lastMessageType: Value(type.wireValue),
        lastMessageAt: Value(now),
        lastReadAtJson: Value(
          jsonEncode({
            for (final e in reads.entries) e.key: e.value.toIso8601String(),
          }),
        ),
        updatedAt: Value(now),
      ),
    );
  }

  ChatConversation _mapConversation(MockConversation row) {
    final members = (jsonDecode(row.memberIdsJson) as List<dynamic>)
        .whereType<String>()
        .toList(growable: false);
    final rawNames = jsonDecode(row.memberNamesJson) as Map<String, dynamic>;
    final names = {
      for (final e in rawNames.entries) e.key: e.value.toString(),
    };
    final rawReads = jsonDecode(row.lastReadAtJson) as Map<String, dynamic>;
    final reads = <String, DateTime>{};
    for (final e in rawReads.entries) {
      final dt = DateTime.tryParse(e.value.toString())?.toUtc();
      if (dt != null) reads[e.key] = dt;
    }

    return ChatConversation(
      id: row.id,
      type: ConversationType.fromWire(row.type),
      dmPairId: row.dmPairId,
      title: row.title,
      createdBy: row.createdBy,
      memberIds: members,
      memberNames: names,
      lastMessageText: row.lastMessageText,
      lastMessageSenderId: row.lastMessageSenderId,
      lastMessageType: ChatMessageType.fromWire(row.lastMessageType),
      lastMessageAt: row.lastMessageAt.toUtc(),
      lastReadAt: reads,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  ChatMessage _mapMessage(MockMessage row) {
    VerseAnchor? anchor;
    if (row.verseAnchorJson != null && row.verseAnchorJson!.isNotEmpty) {
      anchor = VerseAnchor.fromJson(
        jsonDecode(row.verseAnchorJson!) as Map<String, dynamic>,
      );
    }
    return ChatMessage(
      id: row.id,
      conversationId: row.conversationId,
      senderId: row.senderId,
      senderName: row.senderName,
      type: ChatMessageType.fromWire(row.type),
      text: row.bodyText,
      verseAnchor: anchor,
      shareCode: row.shareCode,
      shareCodeTitle: row.shareCodeTitle,
      shareCodeNoteCount: row.shareCodeNoteCount,
      createdAt: row.createdAt.toUtc(),
    );
  }
}

/// Cloud Firestore Real-Time Chat repository (`conversations` & `messages`).
class FirebaseChatRepository implements ChatRepository {
  FirebaseChatRepository(this._firestore);

  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection('conversations');

  CollectionReference<Map<String, dynamic>> _messages(String conversationId) =>
      _conversations.doc(conversationId).collection('messages');

  @override
  Stream<List<ChatConversation>> watchConversations(String currentUid) {
    return _conversations
        .where('memberIds', arrayContains: currentUid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatConversation.fromFirestore(d.id, d.data()))
              .toList(growable: false),
        );
  }

  @override
  Stream<ChatConversation?> watchConversation(String conversationId) {
    return _conversations.doc(conversationId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return ChatConversation.fromFirestore(doc.id, data);
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(
    String conversationId, {
    int limit = 100,
  }) {
    return _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs
              .map(
                (d) => ChatMessage.fromFirestore(
                  conversationId,
                  d.id,
                  d.data(),
                  isPending: d.metadata.hasPendingWrites,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<ChatConversation> openOrCreateDm({
    required PublicProfile currentUser,
    required PublicProfile friend,
  }) async {
    if (currentUser.uid == friend.uid) {
      throw const ChatException('You cannot start a direct message with yourself.');
    }

    final pairId = friendshipPairId(currentUser.uid, friend.uid);
    final convId = dmConversationId(currentUser.uid, friend.uid);
    final ref = _conversations.doc(convId);

    try {
      final existing = await ref.get();
      if (existing.exists && existing.data() != null) {
        return ChatConversation.fromFirestore(existing.id, existing.data()!);
      }

      final members = sortedParticipants(currentUser.uid, friend.uid);
      final names = {
        currentUser.uid: _safeName(currentUser.displayName),
        friend.uid: _safeName(friend.displayName),
      };
      final now = DateTime.now().toUtc();

      await ref.set({
        'id': convId,
        'type': ConversationType.dm.wireValue,
        'dmPairId': pairId,
        'title': '',
        'createdBy': currentUser.uid,
        'memberIds': members,
        'memberNames': names,
        'lastMessageText': '',
        'lastMessageSenderId': null,
        'lastMessageType': ChatMessageType.system.wireValue,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastReadAt': {currentUser.uid: FieldValue.serverTimestamp()},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return ChatConversation(
        id: convId,
        type: ConversationType.dm,
        dmPairId: pairId,
        title: '',
        createdBy: currentUser.uid,
        memberIds: members,
        memberNames: names,
        lastMessageText: '',
        lastMessageSenderId: null,
        lastMessageType: ChatMessageType.system,
        lastMessageAt: now,
        lastReadAt: {currentUser.uid: now},
        createdAt: now,
        updatedAt: now,
      );
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not open direct message (${e.code}).',
      );
    }
  }

  @override
  Future<ChatConversation> createGroupChat({
    required String title,
    required PublicProfile creator,
    required List<PublicProfile> invitedFriends,
  }) async {
    final cleanTitle = _clamp(title.trim(), 80);
    if (cleanTitle.isEmpty) {
      throw const ChatException('Enter a group chat name.');
    }

    final uniqueMembers = <String, PublicProfile>{
      creator.uid: creator,
      for (final f in invitedFriends) f.uid: f,
    };
    if (uniqueMembers.length < 2) {
      throw const ChatException('Select at least one friend for the group.');
    }
    if (uniqueMembers.length > 50) {
      throw const ChatException('Groups can have up to 50 members.');
    }

    final convId = 'gc_${_uuid.v4()}';
    final memberIds = uniqueMembers.keys.toList(growable: false);
    final memberNames = {
      for (final e in uniqueMembers.entries)
        e.key: _safeName(e.value.displayName),
    };
    final systemText =
        '${_safeName(creator.displayName)} created "$cleanTitle".';
    final now = DateTime.now().toUtc();

    try {
      // Create parent conversation first so messages allow-create rule sees it.
      await _conversations.doc(convId).set({
        'id': convId,
        'type': ConversationType.group.wireValue,
        'dmPairId': null,
        'title': cleanTitle,
        'createdBy': creator.uid,
        'memberIds': memberIds,
        'memberNames': memberNames,
        'lastMessageText': _clamp(systemText, 500),
        'lastMessageSenderId': creator.uid,
        'lastMessageType': ChatMessageType.system.wireValue,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastReadAt': {creator.uid: FieldValue.serverTimestamp()},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final msgId = _uuid.v4();
      await _messages(convId).doc(msgId).set({
        'id': msgId,
        'senderId': creator.uid,
        'senderName': _safeName(creator.displayName),
        'type': ChatMessageType.system.wireValue,
        'text': systemText,
        'verseAnchor': null,
        'shareCode': null,
        'shareCodeTitle': null,
        'shareCodeNoteCount': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return ChatConversation(
        id: convId,
        type: ConversationType.group,
        dmPairId: null,
        title: cleanTitle,
        createdBy: creator.uid,
        memberIds: memberIds,
        memberNames: memberNames,
        lastMessageText: _clamp(systemText, 500),
        lastMessageSenderId: creator.uid,
        lastMessageType: ChatMessageType.system,
        lastMessageAt: now,
        lastReadAt: {creator.uid: now},
        createdAt: now,
        updatedAt: now,
      );
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not create group chat (${e.code}).',
      );
    }
  }

  @override
  Future<void> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final trimmed = _clamp(text.trim(), 4000);
    if (trimmed.isEmpty) return;

    await _commitMessage(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      type: ChatMessageType.text,
      text: trimmed,
      previewText: _clamp(trimmed, 500),
    );
  }

  @override
  Future<void> sendVerseMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required VerseAnchor anchor,
    String caption = '',
  }) async {
    final cleanCaption = _clamp(caption.trim(), 4000);
    final preview = cleanCaption.isEmpty
        ? 'Scripture: ${anchor.displayLabel}'
        : '${anchor.displayLabel} — $cleanCaption';

    await _commitMessage(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      type: ChatMessageType.verse,
      text: cleanCaption,
      verseAnchor: anchor,
      previewText: _clamp(preview, 500),
    );
  }

  @override
  Future<void> sendShareCodeMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required ShareCodeSummary code,
    String caption = '',
  }) async {
    final cleanCaption = _clamp(caption.trim(), 4000);
    final preview = 'Shared Notes: ${code.title} (${code.code})';

    await _commitMessage(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      type: ChatMessageType.shareCode,
      text: cleanCaption,
      shareCode: code.code,
      shareCodeTitle: _clamp(code.title, 120),
      shareCodeNoteCount: code.noteCount,
      previewText: _clamp(preview, 500),
    );
  }

  @override
  Future<void> addGroupMembers({
    required String conversationId,
    required String actorId,
    required String actorName,
    required List<PublicProfile> newMembers,
  }) async {
    if (newMembers.isEmpty) return;
    try {
      final ref = _conversations.doc(conversationId);
      final snap = await ref.get();
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw const ChatException('Group chat not found.');
      }
      final conv = ChatConversation.fromFirestore(snap.id, data);
      final updatedIds = [...conv.memberIds];
      final updatedNames = Map<String, String>.from(conv.memberNames);
      final addedNames = <String>[];
      for (final m in newMembers) {
        if (!updatedIds.contains(m.uid)) {
          updatedIds.add(m.uid);
          updatedNames[m.uid] = _safeName(m.displayName);
          addedNames.add(_safeName(m.displayName));
        }
      }
      if (addedNames.isEmpty) return;
      if (updatedIds.length > 50) {
        throw const ChatException('Groups can have up to 50 members.');
      }

      final systemText =
          '${_safeName(actorName)} added ${addedNames.join(', ')}.';
      final msgId = _uuid.v4();
      final batch = _firestore.batch();
      batch.set(_messages(conversationId).doc(msgId), {
        'id': msgId,
        'senderId': actorId,
        'senderName': _safeName(actorName),
        'type': ChatMessageType.system.wireValue,
        'text': systemText,
        'verseAnchor': null,
        'shareCode': null,
        'shareCodeTitle': null,
        'shareCodeNoteCount': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(ref, {
        'memberIds': updatedIds,
        'memberNames': updatedNames,
        'lastMessageText': _clamp(systemText, 500),
        'lastMessageSenderId': actorId,
        'lastMessageType': ChatMessageType.system.wireValue,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastReadAt.$actorId': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on ChatException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not add members (${e.code}).',
      );
    }
  }

  @override
  Future<void> renameGroup({
    required String conversationId,
    required String newTitle,
  }) async {
    final clean = _clamp(newTitle.trim(), 80);
    if (clean.isEmpty) {
      throw const ChatException('Group name cannot be empty.');
    }
    try {
      await _conversations.doc(conversationId).update({
        'title': clean,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not rename group (${e.code}).',
      );
    }
  }

  @override
  Future<void> leaveGroup({
    required String conversationId,
    required String userId,
    required String actorName,
  }) async {
    try {
      final ref = _conversations.doc(conversationId);
      final snap = await ref.get();
      final data = snap.data();
      if (!snap.exists || data == null) return;
      final conv = ChatConversation.fromFirestore(snap.id, data);
      if (!conv.memberIds.contains(userId)) return;

      final systemText = '${_safeName(actorName)} left the group.';
      final msgId = _uuid.v4();
      // Send system notice while still a member, then remove self from memberIds.
      await _messages(conversationId).doc(msgId).set({
        'id': msgId,
        'senderId': userId,
        'senderName': _safeName(actorName),
        'type': ChatMessageType.system.wireValue,
        'text': systemText,
        'verseAnchor': null,
        'shareCode': null,
        'shareCodeTitle': null,
        'shareCodeNoteCount': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final remaining =
          conv.memberIds.where((id) => id != userId).toList(growable: false);
      await ref.update({
        'memberIds': remaining,
        'lastMessageText': _clamp(systemText, 500),
        'lastMessageSenderId': userId,
        'lastMessageType': ChatMessageType.system.wireValue,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not leave group (${e.code}).',
      );
    }
  }

  @override
  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _conversations.doc(conversationId).update({
        'lastReadAt.$userId': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Non-fatal read receipt update failure (e.g. offline transition).
    }
  }

  Future<void> _commitMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required ChatMessageType type,
    required String text,
    required String previewText,
    VerseAnchor? verseAnchor,
    String? shareCode,
    String? shareCodeTitle,
    int? shareCodeNoteCount,
  }) async {
    try {
      final msgId = _uuid.v4();
      final batch = _firestore.batch();
      batch.set(_messages(conversationId).doc(msgId), {
        'id': msgId,
        'senderId': senderId,
        'senderName': _safeName(senderName),
        'type': type.wireValue,
        'text': text,
        'verseAnchor': verseAnchor?.toJson(),
        'shareCode': shareCode,
        'shareCodeTitle': shareCodeTitle,
        'shareCodeNoteCount': shareCodeNoteCount,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(_conversations.doc(conversationId), {
        'lastMessageText': previewText,
        'lastMessageSenderId': senderId,
        'lastMessageType': type.wireValue,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastReadAt.$senderId': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Could not send message (${e.code}).',
      );
    }
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (ref.watch(isMockBackendProvider)) {
    return MockChatRepository(ref.watch(appDatabaseProvider));
  }
  return FirebaseChatRepository(FirebaseFirestore.instance);
});

final conversationsStreamProvider = StreamProvider<List<ChatConversation>>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchConversations(session.userId);
});

final conversationStreamProvider =
    StreamProvider.family<ChatConversation?, String>((ref, conversationId) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return Stream.value(null);
  return ref.watch(chatRepositoryProvider).watchConversation(conversationId);
});

final messagesStreamProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, conversationId) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
});

final unreadChatsCountProvider = Provider<int>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return 0;
  final conversations =
      ref.watch(conversationsStreamProvider).valueOrNull ?? const [];
  return conversations.where((c) => c.hasUnreadFor(session.userId)).length;
});
