/// Structured Scripture passage anchor shared across Reader, Search, Notes, and Share Codes.
class VerseAnchor {
  const VerseAnchor({
    this.id,
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    this.verseEnd,
  });

  final String? id;
  final int bookId;
  final String bookName;
  final int chapter;

  /// Starting verse number (1-based). Use 0 for a chapter-wide anchor.
  final int verseStart;

  /// Optional inclusive ending verse number for multi-verse passages.
  final int? verseEnd;

  bool get isChapterOnly => verseStart <= 0;

  String get displayLabel {
    if (isChapterOnly) {
      return '$bookName $chapter';
    }
    if (verseEnd != null && verseEnd! > verseStart) {
      return '$bookName $chapter:$verseStart-$verseEnd';
    }
    return '$bookName $chapter:$verseStart';
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'bookId': bookId,
        'bookName': bookName,
        'chapter': chapter,
        'verseStart': verseStart,
        'verseEnd': verseEnd,
      };

  factory VerseAnchor.fromJson(Map<String, dynamic> json) {
    return VerseAnchor(
      id: json['id'] as String?,
      bookId: json['bookId'] as int,
      bookName: json['bookName'] as String,
      chapter: json['chapter'] as int,
      verseStart: json['verseStart'] as int,
      verseEnd: json['verseEnd'] as int?,
    );
  }

  VerseAnchor copyWith({
    String? id,
    int? bookId,
    String? bookName,
    int? chapter,
    int? verseStart,
    int? verseEnd,
  }) {
    return VerseAnchor(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      verseStart: verseStart ?? this.verseStart,
      verseEnd: verseEnd ?? this.verseEnd,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VerseAnchor &&
        other.bookId == bookId &&
        other.chapter == chapter &&
        other.verseStart == verseStart &&
        other.verseEnd == verseEnd;
  }

  @override
  int get hashCode => Object.hash(bookId, chapter, verseStart, verseEnd);

  /// Collapses a set of selected verse numbers in [book]/[chapter] into
  /// minimal contiguous [VerseAnchor] ranges (e.g. `{1,2,3,5}` -> `1-3` and `5`).
  static List<VerseAnchor> collapseVersesToAnchors({
    required BibleBook book,
    required int chapter,
    required Iterable<int> verseNumbers,
  }) {
    final sorted = verseNumbers.where((v) => v > 0).toSet().toList()..sort();
    if (sorted.isEmpty) return const [];

    final anchors = <VerseAnchor>[];
    var runStart = sorted.first;
    var runEnd = sorted.first;

    for (var i = 1; i < sorted.length; i++) {
      final v = sorted[i];
      if (v == runEnd + 1) {
        runEnd = v;
      } else {
        anchors.add(
          VerseAnchor(
            bookId: book.id,
            bookName: book.name,
            chapter: chapter,
            verseStart: runStart,
            verseEnd: runEnd > runStart ? runEnd : null,
          ),
        );
        runStart = v;
        runEnd = v;
      }
    }

    anchors.add(
      VerseAnchor(
        bookId: book.id,
        bookName: book.name,
        chapter: chapter,
        verseStart: runStart,
        verseEnd: runEnd > runStart ? runEnd : null,
      ),
    );
    return anchors;
  }

  /// Formats one or more anchors strictly as clickable reference links
  /// (e.g. `Proverbs 3:1`, `Proverbs 3:1-4`, or `Proverbs 3:1, Proverbs 3:5`).
  static String formatAsLinkText(List<VerseAnchor> anchors) {
    return anchors.map((a) => a.displayLabel).join(', ');
  }
}

/// Canonical Bible book metadata from the bundled KJV database.
class BibleBook {
  const BibleBook({
    required this.id,
    required this.name,
    required this.abbrev,
    required this.testament,
    required this.chapterCount,
    required this.verseCount,
  });

  final int id;
  final String name;
  final String abbrev;
  final String testament; // 'OT' or 'NT'
  final int chapterCount;
  final int verseCount;
}
