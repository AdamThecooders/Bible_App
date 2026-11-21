import '../database/kjv_database.dart';
import 'verse_anchor.dart';

/// Represents an in-progress `@...` verse mention ending at [end].
class ActiveMention {
  const ActiveMention({
    required this.start,
    required this.end,
    required this.query,
  });

  /// Index of the `@` character in the text.
  final int start;

  /// Current cursor offset (exclusive end of the mention).
  final int end;

  /// Text typed after `@` up to [end].
  final String query;
}

/// A single autocomplete suggestion for an `@` mention.
class VerseMentionSuggestion {
  const VerseMentionSuggestion({
    required this.anchor,
    this.previewText,
    this.isExactReference = false,
  });

  final VerseAnchor anchor;
  final String? previewText;
  final bool isExactReference;

  String get label => anchor.displayLabel;
}

/// Result of automatically converting a completed `@` mention into an inline link.
class AutoCommitResult {
  const AutoCommitResult({
    required this.newText,
    required this.newCursorOffset,
    required this.anchor,
  });

  final String newText;
  final int newCursorOffset;
  final VerseAnchor anchor;
}

/// A matched inline Scripture link span inside note body text.
class InlineVerseMatch {
  const InlineVerseMatch({
    required this.start,
    required this.end,
    required this.anchor,
    required this.matchedText,
  });

  final int start;
  final int end;
  final VerseAnchor anchor;
  final String matchedText;
}

/// Offline parser, fuzzy book/chapter/verse suggester, auto-committer, and
/// inline link matcher for `@` Scripture mentions in Smart Notes.
class VerseMentionParser {
  VerseMentionParser._();

  /// Flexible mention pattern: allows missing spaces, arbitrary casing, and
  /// numbered books (`exodu3:14`, `Exodus 3:14`, `1peter`, `1pet2:9`, `ps23:1-3`).
  static final RegExp _queryPattern = RegExp(
    r'^\s*([1-3]?\s*[a-zA-Z][a-zA-Z\s\.]*?)(?:\s*(\d+)(?:\s*:\s*(\d*)(?:\s*[-–—]\s*(\d*))?)?)?\s*$',
  );

  static final RegExp _leadingNumberOnly = RegExp(r'^\s*([1-3])\s*$');

  /// Canonical book + chapter[:verse[-verseEnd]] matcher for highlighting
  /// inline verse links in note bodies.
  static final RegExp _inlineCanonicalPattern = RegExp(
    r'\b((?:[1-3]\s+)?[A-Z][a-z]+(?:\s+of\s+[A-Z][a-z]+)?)\s+(\d{1,3})(?::(\d{1,3})(?:[-–—](\d{1,3}))?)?\b',
  );

  static const Map<String, int> _aliases = {
    'gen': 1, 'ge': 1, 'gn': 1, 'genesis': 1,
    'exod': 2, 'exo': 2, 'ex': 2, 'exodus': 2,
    'lev': 3, 'le': 3, 'lv': 3, 'leviticus': 3,
    'num': 4, 'nu': 4, 'nm': 4, 'nb': 4, 'numbers': 4,
    'deut': 5, 'deu': 5, 'dt': 5, 'deuteronomy': 5,
    'josh': 6, 'jos': 6, 'joshua': 6,
    'judg': 7, 'jdg': 7, 'jg': 7, 'judges': 7,
    'ruth': 8, 'rth': 8, 'ru': 8,
    '1sam': 9, '1sa': 9, '1sm': 9, '1samuel': 9, 'isamuel': 9,
    '2sam': 10, '2sa': 10, '2sm': 10, '2samuel': 10, 'iisamuel': 10,
    '1kgs': 11, '1ki': 11, '1kg': 11, '1kings': 11, 'ikings': 11,
    '2kgs': 12, '2ki': 12, '2kg': 12, '2kings': 12, 'iikings': 12,
    '1chr': 13, '1ch': 13, '1chron': 13, '1chronicles': 13, 'ichronicles': 13,
    '2chr': 14, '2ch': 14, '2chron': 14, '2chronicles': 14, 'iichronicles': 14,
    'ezra': 15, 'ezr': 15,
    'neh': 16, 'ne': 16, 'nehemiah': 16,
    'esth': 17, 'est': 17, 'esther': 17,
    'job': 18, 'jb': 18,
    'ps': 19, 'psa': 19, 'psm': 19, 'pss': 19, 'psalm': 19, 'psalms': 19,
    'prov': 20, 'pro': 20, 'prv': 20, 'pr': 20, 'proverbs': 20,
    'eccl': 21, 'ecc': 21, 'eccles': 21, 'ecclesiastes': 21,
    'song': 22, 'sos': 22, 'so': 22, 'songofsolomon': 22, 'songofsongs': 22,
    'isa': 23, 'is': 23, 'isaiah': 23,
    'jer': 24, 'je': 24, 'jr': 24, 'jeremiah': 24,
    'lam': 25, 'la': 25, 'lamentations': 25,
    'ezek': 26, 'eze': 26, 'ezk': 26, 'ezekiel': 26,
    'dan': 27, 'da': 27, 'dn': 27, 'daniel': 27,
    'hos': 28, 'ho': 28, 'hosea': 28,
    'joel': 29, 'jl': 29,
    'amos': 30, 'am': 30,
    'obad': 31, 'ob': 31, 'obadiah': 31,
    'jonah': 32, 'jon': 32, 'jnh': 32,
    'mic': 33, 'mi': 33, 'micah': 33,
    'nah': 34, 'na': 34, 'nahum': 34,
    'hab': 35, 'habakkuk': 35,
    'zeph': 36, 'zep': 36, 'zp': 36, 'zephaniah': 36,
    'hag': 37, 'hg': 37, 'haggai': 37,
    'zech': 38, 'zec': 38, 'zc': 38, 'zechariah': 38,
    'mal': 39, 'ml': 39, 'malachi': 39,
    'matt': 40, 'mat': 40, 'mt': 40, 'matthew': 40,
    'mark': 41, 'mrk': 41, 'mk': 41, 'mr': 41,
    'luke': 42, 'luk': 42, 'lk': 42,
    'john': 43, 'joh': 43, 'jhn': 43, 'jn': 43,
    'acts': 44, 'act': 44, 'ac': 44,
    'rom': 45, 'ro': 45, 'rm': 45, 'romans': 45,
    '1cor': 46, '1co': 46, '1corinthians': 46, 'icorinthians': 46,
    '2cor': 47, '2co': 47, '2corinthians': 47, 'iicorinthians': 47,
    'gal': 48, 'ga': 48, 'galatians': 48,
    'eph': 49, 'ep': 49, 'ephesians': 49,
    'phil': 50, 'php': 50, 'pp': 50, 'philippians': 50,
    'col': 51, 'co': 51, 'colossians': 51,
    '1thess': 52, '1thes': 52, '1th': 52, '1thessalonians': 52, 'ithessalonians': 52,
    '2thess': 53, '2thes': 53, '2th': 53, '2thessalonians': 53, 'iithessalonians': 53,
    '1tim': 54, '1ti': 54, '1tm': 54, '1timothy': 54, 'itimothy': 54,
    '2tim': 55, '2ti': 55, '2tm': 55, '2timothy': 55, 'iitimothy': 55,
    'titus': 56, 'tit': 56, 'ti': 56,
    'phlm': 57, 'phm': 57, 'pm': 57, 'philemon': 57,
    'heb': 58, 'he': 58, 'hebrews': 58,
    'jas': 59, 'jam': 59, 'jm': 59, 'james': 59,
    '1pet': 60, '1pe': 60, '1pt': 60, '1peter': 60, 'ipeter': 60,
    '2pet': 61, '2pe': 61, '2pt': 61, '2peter': 61, 'iipeter': 61,
    '1john': 62, '1jhn': 62, '1jn': 62, '1jo': 62, 'ijohn': 62,
    '2john': 63, '2jhn': 63, '2jn': 63, '2jo': 63, 'iijohn': 63,
    '3john': 64, '3jhn': 64, '3jn': 64, '3jo': 64, 'iiijohn': 64,
    'jude': 65, 'jud': 65, 'jd': 65,
    'rev': 66, 're': 66, 'rv': 66, 'revelation': 66, 'revelations': 66,
  };

  /// Detects an active `@` mention at [cursorOffset].
  /// Triggers once at least one letter or digit has been typed after `@`.
  static ActiveMention? detectActiveMention(String text, int cursorOffset) {
    if (cursorOffset <= 0 || cursorOffset > text.length) return null;

    var atIndex = -1;
    final scanStart = (cursorOffset - 36).clamp(0, cursorOffset);
    for (var i = cursorOffset - 1; i >= scanStart; i--) {
      final ch = text[i];
      if (ch == '\n' || ch == '\r') break;
      if (ch == '@') {
        atIndex = i;
        break;
      }
    }
    if (atIndex < 0) return null;

    // Avoid triggering inside email addresses (e.g., reader@example.com).
    if (atIndex > 0) {
      final prev = text[atIndex - 1];
      if (RegExp(r'[A-Za-z0-9._%+-]').hasMatch(prev)) {
        return null;
      }
    }

    final query = text.substring(atIndex + 1, cursorOffset);
    // Require at least one letter or number after `@`.
    if (query.isEmpty || !RegExp(r'^[A-Za-z0-9]').hasMatch(query)) {
      return null;
    }

    return ActiveMention(start: atIndex, end: cursorOffset, query: query);
  }

  /// Generates offline book / chapter / verse suggestions for [query].
  static List<VerseMentionSuggestion> suggest({
    required String query,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
    int maxResults = 6,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty || books.isEmpty) return const [];

    // Case 1: Leading book number only (`@1`, `@2`, `@3`).
    final numOnly = _leadingNumberOnly.firstMatch(trimmed);
    if (numOnly != null) {
      final digit = numOnly.group(1)!;
      final matches = books
          .where((b) => b.name.startsWith('$digit '))
          .take(maxResults)
          .toList(growable: false);
      return matches
          .map(
            (b) => VerseMentionSuggestion(
              anchor: VerseAnchor(
                bookId: b.id,
                bookName: b.name,
                chapter: 1,
                verseStart: 1,
              ),
              previewText: _previewFor(kjvDb, b.id, 1, 1),
            ),
          )
          .toList(growable: false);
    }

    final match = _queryPattern.firstMatch(trimmed);
    if (match == null) return const [];

    final rawBook = match.group(1) ?? '';
    final chapterStr = match.group(2);
    final verseStr = match.group(3);
    final verseEndStr = match.group(4);
    final hasColon = trimmed.contains(':');

    final matchedBooks = _matchBooks(rawBook, books);
    if (matchedBooks.isEmpty) return const [];

    final suggestions = <VerseMentionSuggestion>[];

    // Case 2: Book + chapter (and optional `:verse` / `-verseEnd`).
    if (chapterStr != null && chapterStr.isNotEmpty) {
      final chapter = int.tryParse(chapterStr);
      if (chapter == null || chapter < 1) return const [];

      for (final book in matchedBooks) {
        if (chapter > book.chapterCount) continue;
        final verseCount = kjvDb?.getChapterVerseCount(book.id, chapter);

        if (hasColon) {
          if (verseStr != null && verseStr.isNotEmpty) {
            final verseStart = int.tryParse(verseStr);
            if (verseStart == null || verseStart < 1) continue;
            if (verseCount != null && verseStart > verseCount) continue;

            final parsedEnd =
                (verseEndStr != null && verseEndStr.isNotEmpty)
                    ? int.tryParse(verseEndStr)
                    : null;
            final validEnd = (parsedEnd != null &&
                    parsedEnd >= verseStart &&
                    (verseCount == null || parsedEnd <= verseCount))
                ? parsedEnd
                : null;

            suggestions.add(
              VerseMentionSuggestion(
                anchor: VerseAnchor(
                  bookId: book.id,
                  bookName: book.name,
                  chapter: chapter,
                  verseStart: verseStart,
                  verseEnd: validEnd,
                ),
                previewText: _previewFor(kjvDb, book.id, chapter, verseStart),
                isExactReference: true,
              ),
            );
          } else {
            // User typed `@exodu3:` -> suggest opening verses in that chapter.
            final limit = verseCount != null
                ? verseCount.clamp(1, maxResults)
                : maxResults;
            for (var v = 1; v <= limit && suggestions.length < maxResults; v++) {
              suggestions.add(
                VerseMentionSuggestion(
                  anchor: VerseAnchor(
                    bookId: book.id,
                    bookName: book.name,
                    chapter: chapter,
                    verseStart: v,
                  ),
                  previewText: _previewFor(kjvDb, book.id, chapter, v),
                ),
              );
            }
            break;
          }
        } else {
          // User typed `@exodu3` (no colon yet) -> suggest chapter & verse 1.
          suggestions.add(
            VerseMentionSuggestion(
              anchor: VerseAnchor(
                bookId: book.id,
                bookName: book.name,
                chapter: chapter,
                verseStart: 1,
              ),
              previewText: _previewFor(kjvDb, book.id, chapter, 1),
            ),
          );
          suggestions.add(
            VerseMentionSuggestion(
              anchor: VerseAnchor(
                bookId: book.id,
                bookName: book.name,
                chapter: chapter,
                verseStart: 0,
              ),
              previewText: 'Whole chapter ($chapter)',
            ),
          );
        }

        if (suggestions.length >= maxResults) break;
      }
      return suggestions.take(maxResults).toList(growable: false);
    }

    // Case 3: Book prefix only (`@e`, `@exo`, `@1p`, `@1peter`).
    for (final book in matchedBooks.take(maxResults)) {
      suggestions.add(
        VerseMentionSuggestion(
          anchor: VerseAnchor(
            bookId: book.id,
            bookName: book.name,
            chapter: 1,
            verseStart: 1,
          ),
          previewText: _previewFor(kjvDb, book.id, 1, 1),
        ),
      );
    }
    return suggestions;
  }

  /// Resolves a complete `@` mention when the user presses space, newline,
  /// punctuation, or continues typing another word ("when i press something else").
  static AutoCommitResult? tryAutoCommit({
    required String text,
    required int cursorOffset,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    if (cursorOffset < 2 || cursorOffset > text.length) return null;

    final lastChar = text[cursorOffset - 1];
    final isNewline = lastChar == '\n' || lastChar == '\r';
    final isSpace = lastChar == ' ';
    final isPunctuation =
        const {'.', ',', ';', '!', '?', ')'}.contains(lastChar);

    // Subcase A: User typed delimiter right after a mention (`@exodu3:14 ` or `@1peter\n`).
    if (isNewline || isSpace || isPunctuation) {
      final beforeDelimiter = detectActiveMention(text, cursorOffset - 1);
      if (beforeDelimiter != null) {
        final rawQuery = beforeDelimiter.query.trim();
        final hasColon = rawQuery.contains(':');
        final suggestions = suggest(
          query: rawQuery,
          books: books,
          kjvDb: kjvDb,
          maxResults: 1,
        );
        if (suggestions.isNotEmpty) {
          final top = suggestions.first;
          // Space commits immediately when chapter:verse is complete (`@exodu3:14 `).
          // Newline or punctuation commits any valid reference (`@1peter\n`, `@1peter,`).
          if (hasColon && top.isExactReference) {
            return _commitMention(
              text: text,
              mentionStart: beforeDelimiter.start,
              mentionEnd: beforeDelimiter.end,
              anchor: top.anchor,
              trailingOffset: cursorOffset,
            );
          }
          if ((isNewline || isPunctuation) &&
              !_leadingNumberOnly.hasMatch(rawQuery)) {
            return _commitMention(
              text: text,
              mentionStart: beforeDelimiter.start,
              mentionEnd: beforeDelimiter.end,
              anchor: top.anchor,
              trailingOffset: cursorOffset,
            );
          }
        }
      }
    }

    // Subcase B: User typed `@1peter ` and then pressed a non-digit letter
    // (e.g., `@1peter s` as in "@1peter says...") -> auto-commit `@1peter`!
    if (RegExp(r'[A-Za-z]').hasMatch(lastChar) &&
        cursorOffset >= 3 &&
        text[cursorOffset - 2] == ' ') {
      final beforeSpace = detectActiveMention(text, cursorOffset - 2);
      if (beforeSpace != null) {
        final rawQuery = beforeSpace.query.trim();
        // Don't prematurely commit `"@1 p"` (which is still typing `"1 peter"`).
        // Commit only when the token before the space already resolves to a
        // full/unique book or alias (e.g., `1peter`, `exodus`, `john`).
        if (!_leadingNumberOnly.hasMatch(rawQuery) &&
            _isExactBookOrAlias(rawQuery, books)) {
          final suggestions = suggest(
            query: rawQuery,
            books: books,
            kjvDb: kjvDb,
            maxResults: 1,
          );
          if (suggestions.isNotEmpty) {
            return _commitMention(
              text: text,
              mentionStart: beforeSpace.start,
              mentionEnd: beforeSpace.end,
              anchor: suggestions.first.anchor,
              trailingOffset: cursorOffset,
            );
          }
        }
      }
    }

    return null;
  }

  /// Resolves any remaining valid `@mention` tokens in [text] (e.g. on Save).
  static ({String text, List<VerseAnchor> anchors}) resolveAllMentions({
    required String text,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    final pattern = RegExp(
      r'(^|[\s(\["\x27-])@([1-3]?\s*[A-Za-z][A-Za-z\s\.]{0,24}?(?:\s*\d{1,3}(?:\s*:\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3})?)?)?)(?=$|[\s.,;!?\)\]"'
      "'"
      r'])',
    );

    final foundAnchors = <VerseAnchor>[];
    final updated = text.replaceAllMapped(pattern, (m) {
      final prefix = m.group(1) ?? '';
      final query = (m.group(2) ?? '').trim();
      if (query.isEmpty) return m.group(0)!;
      final suggestions = suggest(
        query: query,
        books: books,
        kjvDb: kjvDb,
        maxResults: 1,
      );
      if (suggestions.isEmpty) return m.group(0)!;
      final anchor = suggestions.first.anchor;
      if (!foundAnchors.contains(anchor)) {
        foundAnchors.add(anchor);
      }
      return '$prefix${anchor.displayLabel}';
    });

    return (text: updated, anchors: foundAnchors);
  }

  /// Finds all canonical inline Scripture link spans in [text] so they can be
  /// colored distinctly and tapped to jump directly to Module 1.
  static List<InlineVerseMatch> findInlineVerseLinks({
    required String text,
    required List<VerseAnchor> attachedAnchors,
    required List<BibleBook> books,
  }) {
    if (text.isEmpty) return const [];
    final matches = <InlineVerseMatch>[];

    // 1. Match explicit attached anchor displayLabels (exact canonical labels).
    final sortedAnchors = List<VerseAnchor>.from(attachedAnchors)
      ..sort((a, b) => b.displayLabel.length.compareTo(a.displayLabel.length));

    for (final anchor in sortedAnchors) {
      final label = anchor.displayLabel;
      if (label.isEmpty) continue;
      final pattern = RegExp(
        '(?<![A-Za-z0-9])${RegExp.escape(label)}(?![A-Za-z0-9:])',
      );
      for (final m in pattern.allMatches(text)) {
        _addIfNonOverlapping(
          matches,
          InlineVerseMatch(
            start: m.start,
            end: m.end,
            anchor: anchor,
            matchedText: m.group(0)!,
          ),
        );
      }
    }

    // 2. Also match any canonical `Book Chapter:Verse` present in body text.
    if (books.isNotEmpty) {
      for (final m in _inlineCanonicalPattern.allMatches(text)) {
        final rawBook = m.group(1)!;
        final chapter = int.tryParse(m.group(2) ?? '');
        if (chapter == null || chapter < 1) continue;

        final book = _exactBookMatch(rawBook, books);
        if (book == null || chapter > book.chapterCount) continue;

        final verseStart = int.tryParse(m.group(3) ?? '');
        final verseEnd = int.tryParse(m.group(4) ?? '');

        final anchor = VerseAnchor(
          bookId: book.id,
          bookName: book.name,
          chapter: chapter,
          verseStart: verseStart ?? 0,
          verseEnd:
              (verseStart != null && verseEnd != null && verseEnd >= verseStart)
                  ? verseEnd
                  : null,
        );

        _addIfNonOverlapping(
          matches,
          InlineVerseMatch(
            start: m.start,
            end: m.end,
            anchor: anchor,
            matchedText: m.group(0)!,
          ),
        );
      }
    }

    matches.sort((a, b) => a.start.compareTo(b.start));
    return matches;
  }

  static void _addIfNonOverlapping(
    List<InlineVerseMatch> existing,
    InlineVerseMatch candidate,
  ) {
    for (final e in existing) {
      if (candidate.start < e.end && candidate.end > e.start) {
        return;
      }
    }
    existing.add(candidate);
  }

  static AutoCommitResult _commitMention({
    required String text,
    required int mentionStart,
    required int mentionEnd,
    required VerseAnchor anchor,
    required int trailingOffset,
  }) {
    final replacement = anchor.displayLabel;
    final between = text.substring(mentionEnd, trailingOffset);
    final newText =
        text.substring(0, mentionStart) +
        replacement +
        between +
        text.substring(trailingOffset);
    final newCursor = mentionStart + replacement.length + between.length;
    return AutoCommitResult(
      newText: newText,
      newCursorOffset: newCursor,
      anchor: anchor,
    );
  }

  static List<BibleBook> _matchBooks(String rawBook, List<BibleBook> books) {
    final norm = _normalizeToken(rawBook);
    if (norm.isEmpty) return const [];

    final ranked = <BibleBook>[];
    final seenIds = <int>{};

    void addBook(BibleBook b) {
      if (seenIds.add(b.id)) ranked.add(b);
    }

    // 1. Exact alias or exact normalized book name match.
    final exactAliasId = _aliases[norm];
    if (exactAliasId != null) {
      for (final b in books) {
        if (b.id == exactAliasId) {
          addBook(b);
          break;
        }
      }
    }
    for (final b in books) {
      if (_normalizeToken(b.name) == norm) addBook(b);
    }

    // 2. Prefix match on normalized canonical book names (e.g., `exodu` -> `exodus`, `1pe` -> `1peter`).
    for (final b in books) {
      final bookNorm = _normalizeToken(b.name);
      if (bookNorm.startsWith(norm)) {
        addBook(b);
      }
    }

    // 3. Prefix match on aliases (e.g., `1co` -> `1 Corinthians`).
    for (final entry in _aliases.entries) {
      if (entry.key.startsWith(norm)) {
        for (final b in books) {
          if (b.id == entry.value) {
            addBook(b);
            break;
          }
        }
      }
    }

    // 4. Fallback contains / mild typo match (edit distance <= 1 for >= 4 chars).
    if (ranked.isEmpty && norm.length >= 3) {
      for (final b in books) {
        final bookNorm = _normalizeToken(b.name);
        if (bookNorm.contains(norm) ||
            (norm.length >= 4 && _isWithinOneEdit(norm, bookNorm))) {
          addBook(b);
        }
      }
    }

    return ranked;
  }

  static bool _isExactBookOrAlias(String rawBook, List<BibleBook> books) {
    final norm = _normalizeToken(rawBook);
    if (norm.isEmpty) return false;
    if (_aliases.containsKey(norm)) return true;
    return books.any((b) => _normalizeToken(b.name) == norm);
  }

  static BibleBook? _exactBookMatch(String rawBook, List<BibleBook> books) {
    final norm = _normalizeToken(rawBook);
    for (final b in books) {
      if (_normalizeToken(b.name) == norm) return b;
    }
    return null;
  }

  static String _normalizeToken(String raw) {
    var cleaned = raw.toLowerCase().replaceAll(RegExp(r'[\.\s]+'), '');
    cleaned = cleaned
        .replaceFirst(RegExp(r'^1st'), '1')
        .replaceFirst(RegExp(r'^2nd'), '2')
        .replaceFirst(RegExp(r'^3rd'), '3');
    return cleaned;
  }

  static bool _isWithinOneEdit(String query, String target) {
    final prefix = target.length > query.length + 1
        ? target.substring(0, query.length + 1)
        : target;
    var i = 0;
    var j = 0;
    var edits = 0;
    while (i < query.length && j < prefix.length) {
      if (query[i] == prefix[j]) {
        i++;
        j++;
      } else {
        edits++;
        if (edits > 1) return false;
        if (query.length > prefix.length) {
          i++;
        } else if (prefix.length > query.length) {
          j++;
        } else {
          i++;
          j++;
        }
      }
    }
    edits += (query.length - i);
    return edits <= 1;
  }

  static String? _previewFor(
    KjvDatabase? kjvDb,
    int bookId,
    int chapter,
    int verse,
  ) {
    if (kjvDb == null || verse < 1) return null;
    final verses = kjvDb.getChapterVerses(bookId, chapter);
    for (final v in verses) {
      if (v.verse == verse) {
        return v.text;
      }
    }
    return null;
  }
}
