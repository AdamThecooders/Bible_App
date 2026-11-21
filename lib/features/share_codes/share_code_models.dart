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

class ShareCodeSummary {
  const ShareCodeSummary({
    required this.code,
    required this.ownerId,
    required this.title,
    required this.isPublic,
    required this.noteCount,
    required this.createdAt,
  });

  final String code;
  final String ownerId;
  final String title;
  final bool isPublic;
  final int noteCount;
  final DateTime createdAt;

  ShareCodeSummary copyWith({bool? isPublic}) {
    return ShareCodeSummary(
      code: code,
      ownerId: ownerId,
      title: title,
      isPublic: isPublic ?? this.isPublic,
      noteCount: noteCount,
      createdAt: createdAt,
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
