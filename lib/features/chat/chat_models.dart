import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/verse_link/verse_anchor.dart';
import '../friends/friends_models.dart';

/// Deterministic 1-on-1 DM conversation ID preventing duplicate threads.
String dmConversationId(String uidA, String uidB) {
  return 'dm_${friendshipPairId(uidA, uidB)}';
}

enum ConversationType {
  dm('dm'),
  group('group');

  const ConversationType(this.wireValue);
  final String wireValue;

  static ConversationType fromWire(String? value) {
    return value == 'group' ? ConversationType.group : ConversationType.dm;
  }
}

enum ChatMessageType {
  text('text'),
  verse('verse'),
  shareCode('share_code'),
  system('system');

  const ChatMessageType(this.wireValue);
  final String wireValue;

  static ChatMessageType fromWire(String? value) {
    return switch (value) {
      'verse' => ChatMessageType.verse,
      'share_code' => ChatMessageType.shareCode,
      'system' => ChatMessageType.system,
      _ => ChatMessageType.text,
    };
  }
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.type,
    this.dmPairId,
    required this.title,
    required this.createdBy,
    required this.memberIds,
    required this.memberNames,
    required this.lastMessageText,
    this.lastMessageSenderId,
    required this.lastMessageType,
    required this.lastMessageAt,
    required this.lastReadAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final ConversationType type;
  final String? dmPairId;
  final String title;
  final String createdBy;
  final List<String> memberIds;
  final Map<String, String> memberNames;
  final String lastMessageText;
  final String? lastMessageSenderId;
  final ChatMessageType lastMessageType;
  final DateTime lastMessageAt;
  final Map<String, DateTime> lastReadAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isGroup => type == ConversationType.group;
  bool get isDm => type == ConversationType.dm;

  String? otherDmUserId(String myUid) {
    if (!isDm) return null;
    for (final uid in memberIds) {
      if (uid != myUid) return uid;
    }
    return null;
  }

  String displayTitleFor(String myUid) {
    if (isGroup) {
      return title.trim().isNotEmpty ? title.trim() : 'Bible Study Group';
    }
    final otherUid = otherDmUserId(myUid);
    if (otherUid != null) {
      final name = memberNames[otherUid]?.trim();
      if (name != null && name.isNotEmpty) return name;
    }
    return 'Direct Message';
  }

  bool hasUnreadFor(String myUid) {
    if (lastMessageText.isEmpty) return false;
    if (lastMessageSenderId == null || lastMessageSenderId == myUid) {
      return false;
    }
    final myRead = lastReadAt[myUid];
    if (myRead == null) return true;
    return lastMessageAt.isAfter(myRead);
  }

  /// True when at least one other member has read up to [message.createdAt].
  bool isMessageSeenByOther(ChatMessage message, String myUid) {
    if (message.senderId != myUid || message.isPending) return false;
    for (final uid in memberIds) {
      if (uid == myUid) continue;
      final readAt = lastReadAt[uid];
      if (readAt != null && !readAt.isBefore(message.createdAt)) {
        return true;
      }
    }
    return false;
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'type': type.wireValue,
        'dmPairId': dmPairId,
        'title': title,
        'createdBy': createdBy,
        'memberIds': memberIds,
        'memberNames': memberNames,
        'lastMessageText': lastMessageText,
        'lastMessageSenderId': lastMessageSenderId,
        'lastMessageType': lastMessageType.wireValue,
        'lastMessageAt': Timestamp.fromDate(lastMessageAt.toUtc()),
        'lastReadAt': {
          for (final entry in lastReadAt.entries)
            entry.key: Timestamp.fromDate(entry.value.toUtc()),
        },
        'createdAt': Timestamp.fromDate(createdAt.toUtc()),
        'updatedAt': Timestamp.fromDate(updatedAt.toUtc()),
      };

  factory ChatConversation.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final rawMembers = (data['memberIds'] as List<dynamic>?) ?? const [];
    final rawNames = (data['memberNames'] as Map<dynamic, dynamic>?) ?? const {};
    final rawReads = (data['lastReadAt'] as Map<dynamic, dynamic>?) ?? const {};

    final memberNames = <String, String>{};
    for (final entry in rawNames.entries) {
      if (entry.key is String && entry.value is String) {
        memberNames[entry.key as String] = entry.value as String;
      }
    }

    final lastReadAt = <String, DateTime>{};
    for (final entry in rawReads.entries) {
      if (entry.key is String) {
        final parsed = _tryParseTimestamp(entry.value);
        if (parsed != null) {
          lastReadAt[entry.key as String] = parsed;
        }
      }
    }

    return ChatConversation(
      id: (data['id'] as String?) ?? docId,
      type: ConversationType.fromWire(data['type'] as String?),
      dmPairId: data['dmPairId'] as String?,
      title: (data['title'] as String?) ?? '',
      createdBy: (data['createdBy'] as String?) ?? '',
      memberIds: rawMembers.whereType<String>().toList(growable: false),
      memberNames: memberNames,
      lastMessageText: (data['lastMessageText'] as String?) ?? '',
      lastMessageSenderId: data['lastMessageSenderId'] as String?,
      lastMessageType:
          ChatMessageType.fromWire(data['lastMessageType'] as String?),
      lastMessageAt: _parseTimestamp(data['lastMessageAt']),
      lastReadAt: lastReadAt,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.text,
    this.verseAnchor,
    this.shareCode,
    this.shareCodeTitle,
    this.shareCodeNoteCount,
    required this.createdAt,
    this.isPending = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final ChatMessageType type;
  final String text;
  final VerseAnchor? verseAnchor;
  final String? shareCode;
  final String? shareCodeTitle;
  final int? shareCodeNoteCount;
  final DateTime createdAt;
  final bool isPending;

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'type': type.wireValue,
        'text': text,
        'verseAnchor': verseAnchor?.toJson(),
        'shareCode': shareCode,
        'shareCodeTitle': shareCodeTitle,
        'shareCodeNoteCount': shareCodeNoteCount,
        'createdAt': Timestamp.fromDate(createdAt.toUtc()),
      };

  factory ChatMessage.fromFirestore(
    String conversationId,
    String docId,
    Map<String, dynamic> data, {
    bool isPending = false,
  }) {
    final rawAnchor = data['verseAnchor'];
    VerseAnchor? anchor;
    if (rawAnchor is Map) {
      anchor = VerseAnchor.fromJson(Map<String, dynamic>.from(rawAnchor));
    }

    return ChatMessage(
      id: (data['id'] as String?) ?? docId,
      conversationId: conversationId,
      senderId: (data['senderId'] as String?) ?? '',
      senderName: (data['senderName'] as String?) ?? 'Reader',
      type: ChatMessageType.fromWire(data['type'] as String?),
      text: (data['text'] as String?) ?? '',
      verseAnchor: anchor,
      shareCode: data['shareCode'] as String?,
      shareCodeTitle: data['shareCodeTitle'] as String?,
      shareCodeNoteCount: (data['shareCodeNoteCount'] as num?)?.toInt(),
      createdAt: _parseTimestamp(data['createdAt']),
      isPending: isPending,
    );
  }
}

DateTime _parseTimestamp(Object? value) {
  return _tryParseTimestamp(value) ?? DateTime.now().toUtc();
}

DateTime? _tryParseTimestamp(Object? value) {
  if (value is Timestamp) return value.toDate().toUtc();
  if (value is String) return DateTime.tryParse(value)?.toUtc();
  return null;
}
