import '../../core/verse_link/verse_anchor.dart';

class SharedNoteItem {
  const SharedNoteItem({
    required this.title,
    required this.body,
    required this.category,
    required this.anchors,
  });

  final String title;
  final String body;
  final String category;
  final List<VerseAnchor> anchors;

  Map<String, dynamic> toJson() => {
        'title': title,
        'body': body,
        'category': category,
        'anchors': anchors.map((a) => a.toJson()).toList(),
      };

  factory SharedNoteItem.fromJson(Map<String, dynamic> json) {
    final rawAnchors = (json['anchors'] as List<dynamic>?) ?? const [];
    return SharedNoteItem(
      title: (json['title'] as String?) ?? 'Untitled Note',
      body: (json['body'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      anchors: rawAnchors
          .map((e) => VerseAnchor.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

String noteContentSignature({
  required String title,
  required String body,
  required String category,
}) =>
    '${title.trim()}\u0000${body.trim()}\u0000${category.trim()}';

class ShareCodeSummary {
  const ShareCodeSummary({
    required this.code,
    required this.ownerId,
    required this.title,
    required this.isPublic,
    required this.noteCount,
    required this.createdAt,
    this.noteIds = const [],
    this.legacyContentSignatures = const [],
  });

  final String code;
  final String ownerId;
  final String title;
  final bool isPublic;
  final int noteCount;
  final DateTime createdAt;

  /// Source note UUIDs included in this share code (enforces 1 share code per note).
  final List<String> noteIds;

  /// Content signatures used ONLY for legacy packs created before `noteIds` existed.
  final List<String> legacyContentSignatures;

  bool containsNote(String noteId, {String? contentSignature}) {
    if (noteIds.contains(noteId)) return true;
    if (noteIds.isEmpty &&
        contentSignature != null &&
        legacyContentSignatures.contains(contentSignature)) {
      return true;
    }
    return false;
  }

  ShareCodeSummary copyWith({bool? isPublic}) {
    return ShareCodeSummary(
      code: code,
      ownerId: ownerId,
      title: title,
      isPublic: isPublic ?? this.isPublic,
      noteCount: noteCount,
      createdAt: createdAt,
      noteIds: noteIds,
      legacyContentSignatures: legacyContentSignatures,
    );
  }
}

class SharedPackPreview {
  const SharedPackPreview({
    required this.code,
    required this.title,
    required this.isPublic,
    required this.items,
  });

  final String code;
  final String title;
  final bool isPublic;
  final List<SharedNoteItem> items;
}
