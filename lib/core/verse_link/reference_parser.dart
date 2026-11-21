import 'verse_anchor.dart';

/// Parses human-typed Bible references (e.g. "John 3:16", "Psalm 23", "1 Cor 13:4-7")
/// into a structured [VerseAnchor] when a matching canonical book is found.
class ReferenceParser {
  ReferenceParser._();

  static final RegExp _refPattern = RegExp(
    r'^\s*([1-3]?\s*[a-zA-Z][a-zA-Z\s\.]{0,30}?)\s*(\d+)(?:\s*[:\.\s]\s*(\d+)(?:\s*[-–—]\s*(\d+))?)?\s*$',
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
    'song': 22, 'sos': 22, 'so': 22, 'songofsolomon': 22, 'songofsongs': 22, 'canticles': 22,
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

  /// Attempts to parse [input] into a [VerseAnchor] validated against [books].
  /// Returns `null` if [input] is not a valid Scripture reference.
  static VerseAnchor? parse(String input, List<BibleBook> books) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || books.isEmpty) return null;

    final match = _refPattern.firstMatch(trimmed);
    if (match == null) {
      // Allow book-only lookup (e.g., "Genesis" or "Obadiah") -> chapter 1.
      final bookOnly = _matchBook(trimmed, books);
      if (bookOnly == null) return null;
      return VerseAnchor(
        bookId: bookOnly.id,
        bookName: bookOnly.name,
        chapter: 1,
        verseStart: 1,
      );
    }

    final rawBook = match.group(1)!;
    final chapter = int.tryParse(match.group(2) ?? '');
    if (chapter == null || chapter < 1) return null;

    final book = _matchBook(rawBook, books);
    if (book == null || chapter > book.chapterCount) return null;

    final verseStart = int.tryParse(match.group(3) ?? '');
    final verseEnd = int.tryParse(match.group(4) ?? '');

    if (verseStart == null) {
      return VerseAnchor(
        bookId: book.id,
        bookName: book.name,
        chapter: chapter,
        verseStart: 0, // Chapter-level reference
      );
    }
    if (verseStart < 1) return null;

    final validEnd =
        (verseEnd != null && verseEnd >= verseStart) ? verseEnd : null;

    return VerseAnchor(
      bookId: book.id,
      bookName: book.name,
      chapter: chapter,
      verseStart: verseStart,
      verseEnd: validEnd,
    );
  }

  static BibleBook? _matchBook(String rawBook, List<BibleBook> books) {
    final normalized = _normalizeBookToken(rawBook);
    if (normalized.isEmpty) return null;

    final aliasId = _aliases[normalized];
    if (aliasId != null) {
      for (final b in books) {
        if (b.id == aliasId) return b;
      }
    }

    // Fallback prefix match against canonical book names (minimum 3 chars).
    if (normalized.length >= 3) {
      for (final b in books) {
        final bookNorm = _normalizeBookToken(b.name);
        if (bookNorm.startsWith(normalized)) {
          return b;
        }
      }
    }
    return null;
  }

  static String _normalizeBookToken(String raw) {
    var cleaned = raw.toLowerCase().replaceAll(RegExp(r'[\.\s]+'), '');
    cleaned = cleaned
        .replaceFirst(RegExp(r'^1st'), '1')
        .replaceFirst(RegExp(r'^2nd'), '2')
        .replaceFirst(RegExp(r'^3rd'), '3');
    return cleaned;
  }
}
