import '../database/kjv_database.dart';
import 'verse_anchor.dart';

/// Represents an in-progress `@...` or plain-text verse mention ending at [end].
class ActiveMention {
  const ActiveMention({
    required this.start,
    required this.end,
    required this.query,
    this.hasAtPrefix = true,
  });

  /// Start index in the text (the `@` char when [hasAtPrefix] is true, or
  /// the start of the plain-text reference fragment otherwise).
  final int start;

  /// Current cursor offset (exclusive end of the mention).
  final int end;

  /// Query text up to [end] (without leading `@`).
  final String query;

  /// True when triggered via `@`, false when triggered from plain text.
  final bool hasAtPrefix;
}

/// Guided 3-step stage for `@` Scripture suggestions: Book → Chapter → Verse.
enum VerseSuggestionStage { book, chapter, verse }

/// A single autocomplete suggestion for an `@` mention.
class VerseMentionSuggestion {
  const VerseMentionSuggestion({
    required this.stage,
    required this.book,
    this.chapter,
    this.verseStart,
    this.verseEnd,
    this.anchor,
    required this.label,
    this.subtitle,
    this.isExactReference = false,
  });

  final VerseSuggestionStage stage;
  final BibleBook book;
  final int? chapter;
  final int? verseStart;
  final int? verseEnd;

  /// Non-null only for [VerseSuggestionStage.verse] (final linkable passage).
  final VerseAnchor? anchor;

  final String label;
  final String? subtitle;
  final bool isExactReference;

  bool get isFinalVerse =>
      stage == VerseSuggestionStage.verse && anchor != null;

  /// Text to insert into the editor when this suggestion is tapped.
  /// - Book stage -> `@Exodus ` (or `Exodus ` when [includeAtPrefix] is false)
  /// - Chapter stage -> `@Exodus 3:` (or `Exodus 3:`)
  /// - Verse stage -> `Exodus 3:14` (commits linked verse)
  String insertionTokenFor({required bool includeAtPrefix}) {
    final prefix = includeAtPrefix ? '@' : '';
    switch (stage) {
      case VerseSuggestionStage.book:
        return '$prefix${book.name} ';
      case VerseSuggestionStage.chapter:
        return '$prefix${book.name} $chapter:';
      case VerseSuggestionStage.verse:
        return anchor!.displayLabel;
    }
  }

  /// Text to insert for `@`-prefixed mentions (kept for backwards compatibility).
  String get insertionToken => insertionTokenFor(includeAtPrefix: true);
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

  /// Flexible mention pattern: allows missing spaces, arbitrary casing,
  /// hyphenated Tagalog book names (`Mga Taga-Galacia`), and numbered books
  /// (`exodu3:14`, `Exodus 3:14`, `1peter`, `1pet2:9`, `ps23:1-3`).
  static final RegExp _queryPattern = RegExp(
    r'^\s*([1-3]?\s*[a-zA-Z](?:[a-zA-Z\s\.]|-[a-zA-Z])*?)(?:\s*(\d+)(?:\s*:\s*(\d*)(?:\s*[-–—]\s*(\d*))?)?)?\s*$',
  );

  static final RegExp _leadingNumberOnly = RegExp(r'^\s*([1-3])\s*$');

  /// Safe aliases allowed for plain-text auto-detection when paired with `chapter:verse`
  /// (excludes ambiguous 2-letter English words like `is`, `am`, `he`, `so`, `pm`, `mr`, `re`).
  static const Map<String, int> _plainTextAliases = {
    'genesis': 1, 'gen': 1, 'gn': 1,
    'exodus': 2, 'exod': 2, 'exo': 2,
    'leviticus': 3, 'lev': 3, 'lv': 3,
    'numbers': 4, 'num': 4, 'nm': 4,
    'deuteronomy': 5, 'deut': 5, 'deu': 5, 'dt': 5,
    'joshua': 6, 'josh': 6, 'jos': 6,
    'judges': 7, 'judg': 7, 'jdg': 7,
    'ruth': 8, 'rth': 8,
    '1samuel': 9, '1sam': 9, '1sa': 9, '1sm': 9,
    '2samuel': 10, '2sam': 10, '2sa': 10, '2sm': 10,
    '1kings': 11, '1kgs': 11, '1ki': 11, '1kg': 11,
    '2kings': 12, '2kgs': 12, '2ki': 12, '2kg': 12,
    '1chronicles': 13, '1chron': 13, '1chr': 13, '1ch': 13,
    '2chronicles': 14, '2chron': 14, '2chr': 14, '2ch': 14,
    'ezra': 15, 'ezr': 15,
    'nehemiah': 16, 'neh': 16,
    'esther': 17, 'esth': 17, 'est': 17,
    'job': 18, 'jb': 18,
    'psalms': 19, 'psalm': 19, 'psa': 19, 'psm': 19, 'pss': 19, 'ps': 19,
    'proverbs': 20, 'prov': 20, 'pro': 20, 'prv': 20,
    'ecclesiastes': 21, 'eccles': 21, 'eccl': 21, 'ecc': 21,
    'songofsolomon': 22, 'songofsongs': 22, 'song': 22, 'sos': 22,
    'isaiah': 23, 'isa': 23,
    'jeremiah': 24, 'jer': 24,
    'lamentations': 25, 'lam': 25,
    'ezekiel': 26, 'ezek': 26, 'eze': 26, 'ezk': 26,
    'daniel': 27, 'dan': 27,
    'hosea': 28, 'hos': 28,
    'joel': 29,
    'amos': 30,
    'obadiah': 31, 'obad': 31,
    'jonah': 32, 'jon': 32, 'jnh': 32,
    'micah': 33, 'mic': 33,
    'nahum': 34, 'nah': 34,
    'habakkuk': 35, 'hab': 35,
    'zephaniah': 36, 'zeph': 36, 'zep': 36,
    'haggai': 37, 'hag': 37,
    'zechariah': 38, 'zech': 38, 'zec': 38,
    'malachi': 39, 'mal': 39,
    'matthew': 40, 'matt': 40, 'mat': 40, 'mt': 40,
    'mark': 41, 'mrk': 41, 'mk': 41,
    'luke': 42, 'luk': 42, 'lk': 42,
    'john': 43, 'joh': 43, 'jhn': 43, 'jn': 43,
    'acts': 44, 'act': 44,
    'romans': 45, 'rom': 45,
    '1corinthians': 46, '1cor': 46, '1co': 46,
    '2corinthians': 47, '2cor': 47, '2co': 47,
    'galatians': 48, 'gal': 48,
    'ephesians': 49, 'eph': 49,
    'philippians': 50, 'phil': 50, 'php': 50,
    'colossians': 51, 'col': 51,
    '1thessalonians': 52, '1thess': 52, '1thes': 52, '1th': 52,
    '2thessalonians': 53, '2thess': 53, '2thes': 53, '2th': 53,
    '1timothy': 54, '1tim': 54, '1ti': 54, '1tm': 54,
    '2timothy': 55, '2tim': 55, '2ti': 55, '2tm': 55,
    'titus': 56, 'tit': 56,
    'philemon': 57, 'phlm': 57, 'phm': 57,
    'hebrews': 58, 'heb': 58,
    'james': 59, 'jas': 59, 'jam': 59,
    '1peter': 60, '1pet': 60, '1pe': 60, '1pt': 60,
    '2peter': 61, '2pet': 61, '2pe': 61, '2pt': 61,
    '1john': 62, '1jhn': 62, '1jn': 62, '1jo': 62,
    '2john': 63, '2jhn': 63, '2jn': 63, '2jo': 63,
    '3john': 64, '3jhn': 64, '3jn': 64, '3jo': 64,
    'jude': 65, 'jud': 65, 'jd': 65,
    'revelation': 66, 'revelations': 66, 'rev': 66, 'rv': 66,
    // Tagalog (Ang Biblia) safe plain-text book names & abbreviations
    'exodo': 2,
    'levitico': 3,
    'mgabilang': 4, 'bilang': 4, 'bil': 4,
    'deuteronomio': 5,
    'josue': 6,
    'mgahukom': 7, 'hukom': 7, 'huk': 7,
    '1mgahari': 11, '1hari': 11, '1har': 11,
    '2mgahari': 12, '2hari': 12, '2har': 12,
    '1mgacronica': 13, '1cronica': 13, '1cro': 13,
    '2mgacronica': 14, '2cronica': 14, '2cro': 14,
    'nehemias': 16,
    'ester': 17,
    'mgaawit': 19, 'awit': 19,
    'mgakawikaan': 20, 'kawikaan': 20, 'kaw': 20,
    'mangangaral': 21, 'mang': 21, 'eclesiastes': 21,
    'awitnisolomon': 22, 'awitngmgaawit': 22,
    'isaias': 23,
    'jeremias': 24,
    'mgapanaghoy': 25, 'panaghoy': 25,
    'oseas': 28,
    'obadias': 31,
    'jonas': 32,
    'mikas': 33,
    'habacuc': 35, 'habakuk': 35,
    'zefanias': 36,
    'hagai': 37,
    'zacarias': 38,
    'malachias': 39, 'malakias': 39,
    'mateo': 40,
    'marcos': 41,
    'lucas': 42,
    'juan': 43,
    'mgagawa': 44, 'gawa': 44,
    'mgaromano': 45, 'mgatagaroma': 45, 'romano': 45, 'roma': 45,
    '1mgacorinto': 46, '1mgatagacorinto': 46, '1corinto': 46,
    '2mgacorinto': 47, '2mgatagacorinto': 47, '2corinto': 47,
    'mgatagagalacia': 48, 'mgagalacia': 48, 'galacia': 48,
    'mgaefeso': 49, 'mgatagaefeso': 49, 'efeso': 49, 'efe': 49,
    'mgatagafilipos': 50, 'mgafilipos': 50, 'filipos': 50, 'fil': 50,
    'mgatagacolosas': 51, 'mgacolosas': 51, 'colosas': 51,
    '1mgatagatesalonica': 52, '1mgatesalonica': 52, '1tesalonica': 52, '1tes': 52,
    '2mgatagatesalonica': 53, '2mgatesalonica': 53, '2tesalonica': 53, '2tes': 53,
    '1timoteo': 54,
    '2timoteo': 55,
    'tito': 56,
    'filemon': 57, 'flm': 57,
    'mgahebreo': 58, 'hebreo': 58,
    'santiago': 59,
    '1pedro': 60, '1ped': 60,
    '2pedro': 61, '2ped': 61,
    '1juan': 62,
    '2juan': 63,
    '3juan': 64,
    'judas': 65,
    'pahayag': 66, 'pah': 66,
  };

  /// Compiled plain-text Scripture reference matcher supporting full names,
  /// common abbreviations, and connected verse ranges (e.g. `Proverbs 13:1-4`,
  /// `Prov 13:1-4`, `1 Cor 13:4-7`, `Psalm 23`).
  static final RegExp _plainInlineRefPattern = _buildPlainInlineRefPattern();

  static RegExp _buildPlainInlineRefPattern() {
    final patterns = <String>[];
    for (final key in _plainTextAliases.keys) {
      if (key == 'songofsolomon') {
        patterns.add(r'song\s+of\s+solomon');
      } else if (key == 'songofsongs') {
        patterns.add(r'song\s+of\s+songs');
      } else if (key == 'awitnisolomon') {
        patterns.add(r'awit\s+ni\s+solomon');
      } else if (key == 'awitngmgaawit') {
        patterns.add(r'awit\s+ng\s+mga\s+awit');
      } else if (key.startsWith('mgataga')) {
        final rest = RegExp.escape(key.substring(7));
        patterns.add('mga\\s+taga[-\\s]?$rest');
      } else if (key.startsWith('mga')) {
        final rest = RegExp.escape(key.substring(3));
        patterns.add('mga\\s+$rest');
      } else if (key.startsWith('1') ||
          key.startsWith('2') ||
          key.startsWith('3')) {
        final digit = key[0];
        final ord = switch (digit) {
          '1' => 'st',
          '2' => 'nd',
          _ => 'rd',
        };
        final rest = key.substring(1);
        if (rest.startsWith('mgataga')) {
          final tail = RegExp.escape(rest.substring(7));
          patterns.add('$digit(?:$ord)?\\s*mga\\s+taga[-\\s]?$tail');
        } else if (rest.startsWith('mga')) {
          final tail = RegExp.escape(rest.substring(3));
          patterns.add('$digit(?:$ord)?\\s*mga\\s+$tail');
        } else {
          patterns.add('$digit(?:$ord)?\\s*${RegExp.escape(rest)}');
        }
      } else {
        patterns.add(RegExp.escape(key));
      }
    }
    patterns.sort((a, b) => b.length.compareTo(a.length));
    final bookAlt = patterns.join('|');
    return RegExp(
      '(?<![A-Za-z0-9@])($bookAlt)'
      r'(?:\.?\s*(\d{1,3})\s*:\s*(\d{1,3})(?:\s*[-–—]\s*(\d{1,3}))?|\s+(\d{1,3}))'
      r'(?![A-Za-z0-9:]|\s*[-–—]\s*\d)',
      caseSensitive: false,
    );
  }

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
    // Tagalog (Ang Biblia) aliases
    'exodo': 2,
    'levitico': 3,
    'mgabilang': 4, 'bilang': 4, 'bil': 4,
    'deuteronomio': 5,
    'josue': 6,
    'mgahukom': 7, 'hukom': 7, 'huk': 7,
    '1mgahari': 11, '1hari': 11, '1har': 11,
    '2mgahari': 12, '2hari': 12, '2har': 12,
    '1mgacronica': 13, '1cronica': 13, '1cro': 13,
    '2mgacronica': 14, '2cronica': 14, '2cro': 14,
    'nehemias': 16,
    'ester': 17,
    'mgaawit': 19, 'awit': 19,
    'mgakawikaan': 20, 'kawikaan': 20, 'kaw': 20,
    'mangangaral': 21, 'mang': 21, 'eclesiastes': 21,
    'awitnisolomon': 22, 'awitngmgaawit': 22, 'awits': 22,
    'isaias': 23,
    'jeremias': 24,
    'mgapanaghoy': 25, 'panaghoy': 25, 'pan': 25,
    'oseas': 28, 'ose': 28,
    'obadias': 31, 'oba': 31,
    'jonas': 32,
    'mikas': 33, 'mik': 33,
    'habacuc': 35, 'habakuk': 35,
    'zefanias': 36, 'zef': 36,
    'hagai': 37,
    'zacarias': 38, 'zac': 38,
    'malachias': 39, 'malakias': 39,
    'mateo': 40,
    'marcos': 41, 'mar': 41,
    'lucas': 42, 'luc': 42,
    'juan': 43,
    'mgagawa': 44, 'gawa': 44,
    'mgaromano': 45, 'mgatagaroma': 45, 'romano': 45, 'roma': 45,
    '1mgacorinto': 46, '1mgatagacorinto': 46, '1corinto': 46,
    '2mgacorinto': 47, '2mgatagacorinto': 47, '2corinto': 47,
    'mgatagagalacia': 48, 'mgagalacia': 48, 'galacia': 48,
    'mgaefeso': 49, 'mgatagaefeso': 49, 'efeso': 49, 'efe': 49,
    'mgatagafilipos': 50, 'mgafilipos': 50, 'filipos': 50, 'fil': 50,
    'mgatagacolosas': 51, 'mgacolosas': 51, 'colosas': 51,
    '1mgatagatesalonica': 52, '1mgatesalonica': 52, '1tesalonica': 52, '1tes': 52,
    '2mgatagatesalonica': 53, '2mgatesalonica': 53, '2tesalonica': 53, '2tes': 53,
    '1timoteo': 54,
    '2timoteo': 55,
    'tito': 56,
    'filemon': 57, 'flm': 57,
    'mgahebreo': 58, 'hebreo': 58,
    'santiago': 59, 'san': 59,
    '1pedro': 60, '1ped': 60,
    '2pedro': 61, '2ped': 61,
    '1juan': 62,
    '2juan': 63,
    '3juan': 64,
    'judas': 65,
    'pahayag': 66, 'pah': 66,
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

    return ActiveMention(
      start: atIndex,
      end: cursorOffset,
      query: query,
      hasAtPrefix: true,
    );
  }

  /// Detects either an `@` verse mention OR an in-progress plain-text Bible
  /// reference at [cursorOffset] without requiring `@` (e.g. `Prov`, `Proverbs 13`,
  /// `Proverbs 13:1`, `1 Cor 13:4-`, `Juan 3:`).
  static ActiveMention? detectActiveMentionOrPlainText({
    required String text,
    required int cursorOffset,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    final atMention = detectActiveMention(text, cursorOffset);
    if (atMention != null) return atMention;

    if (cursorOffset <= 0 || cursorOffset > text.length || books.isEmpty) {
      return null;
    }

    // Walk backward up to 44 chars stopping at line breaks or clause punctuation.
    final scanStart = (cursorOffset - 44).clamp(0, cursorOffset);
    var segStart = scanStart;
    for (var i = cursorOffset - 1; i >= scanStart; i--) {
      final ch = text[i];
      if (ch == '\n' ||
          ch == '\r' ||
          ch == ',' ||
          ch == ';' ||
          ch == '!' ||
          ch == '?' ||
          ch == '(' ||
          ch == ')' ||
          ch == '[' ||
          ch == ']' ||
          ch == '"' ||
          ch == '@' ||
          ch == '/') {
        segStart = i + 1;
        break;
      }
      if (ch == '.') {
        // Allow period right after a book abbreviation (e.g. `Prov. 3:5`),
        // otherwise treat as sentence boundary.
        final next = i + 1 < cursorOffset ? text[i + 1] : '';
        if (next != ' ' && !RegExp(r'\d').hasMatch(next)) {
          segStart = i + 1;
          break;
        }
      }
    }

    final segment = text.substring(segStart, cursorOffset);
    if (segment.trim().isEmpty) return null;

    // Ignore multiple trailing spaces (user has moved on).
    if (segment.endsWith('  ')) return null;

    // Collect word-boundary offsets inside [segment], limiting to last 5 tokens.
    final boundaries = <int>[];
    for (var i = 0; i < segment.length; i++) {
      final ch = segment[i];
      if (ch == ' ' || ch == '\t') continue;
      if (i == 0 || segment[i - 1] == ' ' || segment[i - 1] == '\t') {
        boundaries.add(i);
      }
    }
    if (boundaries.isEmpty) return null;

    final startCandidates = boundaries.length > 5
        ? boundaries.sublist(boundaries.length - 5)
        : boundaries;

    // Try longest multi-word candidate first (`1 Mga Taga-Corinto 13:4`,
    // `Song of Solomon 2`, `1 Cor 13`, `Proverbs 13:1`, `Prov`).
    for (final relStart in startCandidates) {
      final candidate = segment.substring(relStart);
      final trimmed = candidate.trim();
      if (trimmed.isEmpty) continue;

      final hasTrailingSpace = candidate.endsWith(' ');
      final hasColon = trimmed.contains(':');

      // Once user presses space after a complete `Book Ch:V` reference, stop
      // suggesting so the bar closes cleanly while continuing to type prose.
      if (hasTrailingSpace && hasColon) {
        final afterColon = trimmed.substring(trimmed.indexOf(':') + 1).trim();
        if (afterColon.isNotEmpty && !RegExp(r'[-–—]\s*$').hasMatch(afterColon)) {
          continue;
        }
      }

      final match = _queryPattern.firstMatch(trimmed);
      if (match == null) continue;

      final rawBook = (match.group(1) ?? '').trim();
      final chapterStr = match.group(2);
      final normBook = _normalizeToken(rawBook);
      if (normBook.isEmpty) continue;

      // Avoid triggering on Tagalog plural article "mga" alone or tiny words.
      if (normBook == 'mga' || normBook == 'mgataga') continue;

      final startsWithBookDigit = RegExp(r'^[1-3]').hasMatch(normBook);
      if (chapterStr == null || chapterStr.isEmpty) {
        // Book-only stage without `@`:
        // Require >=3 normalized chars (or numbered book like `1 c` / `1 pe`)
        // and no trailing space unless the book/alias itself is complete.
        if (startsWithBookDigit) {
          if (normBook.length < 2) continue;
        } else {
          if (normBook.length < 3) continue;
        }
        if (hasTrailingSpace && !_isExactPlainBookOrAlias(rawBook, books)) {
          continue;
        }
      } else {
        // Chapter or Verse stage without `@`:
        // Require safe plain-text alias or >=3 chars so `is 3` / `am 2` / `he 1` never trigger.
        if (!startsWithBookDigit &&
            normBook.length < 3 &&
            !_plainTextAliases.containsKey(normBook)) {
          continue;
        }
        if (hasTrailingSpace && !hasColon) {
          // Wait until user types `:` or digits; typing `John 3 ` shouldn't keep popping up for prose.
          continue;
        }
      }

      final suggestions = suggest(
        query: candidate,
        books: books,
        kjvDb: kjvDb,
        maxResults: 3,
        allowFuzzy: false,
      );
      if (suggestions.isNotEmpty) {
        return ActiveMention(
          start: segStart + relStart,
          end: cursorOffset,
          query: candidate,
          hasAtPrefix: false,
        );
      }
    }

    return null;
  }

  /// Generates guided offline suggestions capped at [maxResults] (default 3):
  /// 1. Book stage (`@e`, `@exo`, `@1`, `@1peter`) -> suggests Books only.
  /// 2. Chapter stage (`@Exodus `, `@Exodus 3`, `@exodu3`) -> suggests Chapters only.
  /// 3. Verse stage (`@Exodus 3:`, `@Exodus 3:1`, `@exodu3:14`) -> suggests Verses only
  ///    (concise references without dumping full verse text).
  static List<VerseMentionSuggestion> suggest({
    required String query,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
    int maxResults = 3,
    bool allowFuzzy = true,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty || books.isEmpty) return const [];

    final hasTrailingSpace = query.endsWith(' ');

    // Case 1: Leading book number only (`@1`, `@2`, `@3`, or `@1 `).
    final numOnly = _leadingNumberOnly.firstMatch(trimmed);
    if (numOnly != null) {
      if (!allowFuzzy) return const [];
      final digit = numOnly.group(1)!;
      return books
          .where((b) => b.name.startsWith('$digit '))
          .take(maxResults)
          .map(_bookSuggestion)
          .toList(growable: false);
    }

    final match = _queryPattern.firstMatch(trimmed);
    if (match == null) return const [];

    final rawBook = match.group(1) ?? '';
    final chapterStr = match.group(2);
    final verseStr = match.group(3);
    final verseEndStr = match.group(4);
    final hasColon = trimmed.contains(':');

    final matchedBooks = _matchBooks(rawBook, books, allowFuzzy: allowFuzzy);
    if (matchedBooks.isEmpty) return const [];

    // Case 2: Stage 3 — Verse suggestions (`@Exodus 3:`, `@Exodus 3:1`, `@Proverbs 13:1-`, `@Proverbs 13:1-4`).
    if (chapterStr != null && chapterStr.isNotEmpty && hasColon) {
      final chapter = int.tryParse(chapterStr);
      if (chapter == null || chapter < 1) return const [];

      final afterColon = trimmed.substring(trimmed.indexOf(':') + 1);
      final hasRangeDash = RegExp(r'[-–—]').hasMatch(afterColon);

      final suggestions = <VerseMentionSuggestion>[];
      for (final book in matchedBooks) {
        if (chapter > book.chapterCount) continue;
        final verseCount = kjvDb?.getChapterVerseCount(book.id, chapter);

        if (verseStr != null && verseStr.isNotEmpty) {
          final verseStart = int.tryParse(verseStr);
          if (verseStart == null || verseStart < 1) continue;
          if (verseCount != null && verseStart > verseCount) continue;

          if (hasRangeDash) {
            final maxEnd = verseCount ?? 176;
            if (verseEndStr == null || verseEndStr.isEmpty) {
              // User typed `@Proverbs 13:1-` -> suggest next connected verse ranges.
              for (var end = verseStart + 1;
                  end <= maxEnd && suggestions.length < maxResults;
                  end++) {
                suggestions.add(
                  _verseSuggestion(
                    book: book,
                    chapter: chapter,
                    verseStart: verseStart,
                    verseEnd: end,
                  ),
                );
              }
              if (suggestions.isEmpty) {
                suggestions.add(
                  _verseSuggestion(
                    book: book,
                    chapter: chapter,
                    verseStart: verseStart,
                    isExactReference: true,
                  ),
                );
              }
            } else {
              final parsedEnd = int.tryParse(verseEndStr);
              if (parsedEnd != null &&
                  parsedEnd > verseStart &&
                  parsedEnd <= maxEnd) {
                suggestions.add(
                  _verseSuggestion(
                    book: book,
                    chapter: chapter,
                    verseStart: verseStart,
                    verseEnd: parsedEnd,
                    isExactReference: true,
                  ),
                );
              }
              // Suggest prefix-matching end verses > verseStart (e.g. `5-1` -> `5-10`, `5-11`, `5-12`).
              if (verseCount != null) {
                for (var end = verseStart + 1;
                    end <= verseCount && suggestions.length < maxResults;
                    end++) {
                  if (end == parsedEnd) continue;
                  if (end.toString().startsWith(verseEndStr)) {
                    suggestions.add(
                      _verseSuggestion(
                        book: book,
                        chapter: chapter,
                        verseStart: verseStart,
                        verseEnd: end,
                      ),
                    );
                  }
                }
              }
              if (suggestions.isEmpty && parsedEnd == verseStart) {
                suggestions.add(
                  _verseSuggestion(
                    book: book,
                    chapter: chapter,
                    verseStart: verseStart,
                    isExactReference: true,
                  ),
                );
              }
            }
            break;
          }

          // Single verse exact match first.
          suggestions.add(
            _verseSuggestion(
              book: book,
              chapter: chapter,
              verseStart: verseStart,
              isExactReference: true,
            ),
          );

          // Also suggest verses starting with that prefix (e.g. `1` -> `1`, `10`, `11`).
          if (verseCount != null) {
            for (var v = 1;
                v <= verseCount && suggestions.length < maxResults;
                v++) {
              if (v == verseStart) continue;
              if (v.toString().startsWith(verseStr)) {
                suggestions.add(
                  _verseSuggestion(
                    book: book,
                    chapter: chapter,
                    verseStart: v,
                  ),
                );
              }
            }
          }
          break;
        } else {
          // User typed `@Exodus 3:` -> suggest opening verses (max 3).
          final limit = verseCount != null
              ? verseCount.clamp(1, maxResults)
              : maxResults;
          for (var v = 1; v <= limit && suggestions.length < maxResults; v++) {
            suggestions.add(
              _verseSuggestion(
                book: book,
                chapter: chapter,
                verseStart: v,
              ),
            );
          }
          break;
        }
      }
      return suggestions.take(maxResults).toList(growable: false);
    }

    // Case 3: Stage 2 — Chapter suggestions (`@Exodus 3`, `@exodu3`, or `@Exodus `).
    if (chapterStr != null && chapterStr.isNotEmpty) {
      final book = matchedBooks.first;
      final chapterNum = int.tryParse(chapterStr);
      if (chapterNum == null || chapterNum < 1) return const [];

      final suggestions = <VerseMentionSuggestion>[];
      if (chapterNum <= book.chapterCount) {
        suggestions.add(_chapterSuggestion(book, chapterNum, kjvDb));
      }
      for (var c = 1; c <= book.chapterCount && suggestions.length < maxResults; c++) {
        if (c == chapterNum) continue;
        if (c.toString().startsWith(chapterStr)) {
          suggestions.add(_chapterSuggestion(book, c, kjvDb));
        }
      }
      return suggestions.take(maxResults).toList(growable: false);
    }

    // Trailing space right after an exact book name (`@Exodus `, `@1 Peter `) -> advance to Chapter stage!
    if (hasTrailingSpace && _isExactBookOrAlias(rawBook, books)) {
      final book = matchedBooks.first;
      final limit = book.chapterCount.clamp(1, maxResults);
      return [
        for (var c = 1; c <= limit; c++) _chapterSuggestion(book, c, kjvDb),
      ];
    }

    // Case 4: Stage 1 — Book suggestions only (`@e`, `@exo`, `@1p`, `@1peter`).
    return matchedBooks
        .take(maxResults)
        .map(_bookSuggestion)
        .toList(growable: false);
  }

  static VerseMentionSuggestion _bookSuggestion(BibleBook book) {
    final testamentLabel =
        book.testament == 'NT' ? 'New Testament' : 'Old Testament';
    return VerseMentionSuggestion(
      stage: VerseSuggestionStage.book,
      book: book,
      label: book.name,
      subtitle: '$testamentLabel • ${book.chapterCount} ch.',
    );
  }

  static VerseMentionSuggestion _chapterSuggestion(
    BibleBook book,
    int chapter,
    KjvDatabase? kjvDb,
  ) {
    final verseCount = kjvDb?.getChapterVerseCount(book.id, chapter);
    return VerseMentionSuggestion(
      stage: VerseSuggestionStage.chapter,
      book: book,
      chapter: chapter,
      label: '${book.name} $chapter',
      subtitle: verseCount != null
          ? 'Chapter $chapter • $verseCount verses'
          : 'Chapter $chapter',
    );
  }

  static VerseMentionSuggestion _verseSuggestion({
    required BibleBook book,
    required int chapter,
    required int verseStart,
    int? verseEnd,
    bool isExactReference = false,
  }) {
    final anchor = VerseAnchor(
      bookId: book.id,
      bookName: book.name,
      chapter: chapter,
      verseStart: verseStart,
      verseEnd: verseEnd,
    );
    return VerseMentionSuggestion(
      stage: VerseSuggestionStage.verse,
      book: book,
      chapter: chapter,
      verseStart: verseStart,
      verseEnd: verseEnd,
      anchor: anchor,
      label: anchor.displayLabel,
      subtitle: verseEnd != null && verseEnd > verseStart
          ? 'Verses $verseStart–$verseEnd'
          : 'Verse $verseStart',
      isExactReference: isExactReference,
    );
  }

  /// Resolves a complete `@` mention when the user presses space, newline,
  /// or punctuation after a completed verse (`@exodu3:14 `) or chapter+newline.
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
          // Commit immediately when a complete chapter:verse is typed (`@exodu3:14 `).
          if (hasColon && top.isFinalVerse && top.isExactReference) {
            return _commitMention(
              text: text,
              mentionStart: beforeDelimiter.start,
              mentionEnd: beforeDelimiter.end,
              anchor: top.anchor!,
              trailingOffset: cursorOffset,
            );
          }
          // On newline or punctuation after a chapter (`@Exodus 3\n`), commit chapter anchor.
          if ((isNewline || isPunctuation) &&
              top.stage == VerseSuggestionStage.chapter &&
              top.chapter != null) {
            return _commitMention(
              text: text,
              mentionStart: beforeDelimiter.start,
              mentionEnd: beforeDelimiter.end,
              anchor: VerseAnchor(
                bookId: top.book.id,
                bookName: top.book.name,
                chapter: top.chapter!,
                verseStart: 0,
              ),
              trailingOffset: cursorOffset,
            );
          }
        }
      }
    }

    return null;
  }

  /// Resolves any remaining valid complete `@mention` tokens in [text] (e.g. on Save).
  static ({String text, List<VerseAnchor> anchors}) resolveAllMentions({
    required String text,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    final pattern = RegExp(
      r'(^|[\s(\["\x27-])@([1-3]?\s*[A-Za-z][A-Za-z\s\.]{0,24}?\s*\d{1,3}(?:\s*:\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3})?)?)(?=$|[\s.,;!?\)\]"'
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
      final top = suggestions.first;
      final VerseAnchor anchor;
      if (top.isFinalVerse) {
        anchor = top.anchor!;
      } else if (top.stage == VerseSuggestionStage.chapter &&
          top.chapter != null) {
        anchor = VerseAnchor(
          bookId: top.book.id,
          bookName: top.book.name,
          chapter: top.chapter!,
          verseStart: 0,
        );
      } else {
        return m.group(0)!;
      }
      if (!foundAnchors.contains(anchor)) {
        foundAnchors.add(anchor);
      }
      return '$prefix${anchor.displayLabel}';
    });

    return (text: updated, anchors: foundAnchors);
  }

  /// Finds all inline Scripture link spans in [text] (including connected verse
  /// ranges like `Proverbs 13:1-4`, abbreviations like `Prov 13:1-4` or
  /// `1 Cor 13:4-7`, and canonical chapter references like `Psalm 23`) so they
  /// can be auto-attached, highlighted in link blue, and tapped to jump to Module 1.
  static List<InlineVerseMatch> findInlineVerseLinks({
    required String text,
    required List<VerseAnchor> attachedAnchors,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    if (text.isEmpty) return const [];
    final candidates = <InlineVerseMatch>[];

    // 1. Scan plain text for valid Scripture references (ranges, single verses,
    //    abbreviations, and capitalized canonical chapters).
    if (books.isNotEmpty) {
      final booksById = {for (final b in books) b.id: b};
      for (final m in _plainInlineRefPattern.allMatches(text)) {
        final rawBook = m.group(1)!;
        final colonChapterStr = m.group(2);
        final verseStartStr = m.group(3);
        final verseEndStr = m.group(4);
        final chapterOnlyStr = m.group(5);

        final normBook = _normalizeToken(rawBook);
        final bookId = _plainTextAliases[normBook];
        if (bookId == null) continue;
        final book = booksById[bookId];
        if (book == null) continue;

        final isChapterOnly = colonChapterStr == null;
        if (isChapterOnly) {
          // Only auto-detect chapter-only refs when capitalized full canonical
          // book name (or `Psalm`) to avoid false positives like `PS 5` or `job 2`.
          if (!_isCapitalizedCanonicalBook(rawBook, book)) continue;
          final chapter = int.tryParse(chapterOnlyStr ?? '');
          if (chapter == null || chapter < 1 || chapter > book.chapterCount) {
            continue;
          }
          candidates.add(
            InlineVerseMatch(
              start: m.start,
              end: m.end,
              anchor: VerseAnchor(
                bookId: book.id,
                bookName: book.name,
                chapter: chapter,
                verseStart: 0,
              ),
              matchedText: m.group(0)!,
            ),
          );
          continue;
        }

        final chapter = int.tryParse(colonChapterStr);
        final verseStart = int.tryParse(verseStartStr ?? '');
        final parsedEnd =
            verseEndStr != null ? int.tryParse(verseEndStr) : null;
        if (chapter == null ||
            chapter < 1 ||
            chapter > book.chapterCount ||
            verseStart == null ||
            verseStart < 1) {
          continue;
        }

        final maxVerse = kjvDb?.getChapterVerseCount(book.id, chapter) ?? 176;
        if (verseStart > maxVerse) continue;

        int? validEnd;
        if (parsedEnd != null) {
          if (parsedEnd < verseStart || parsedEnd > maxVerse) {
            // Invalid or incomplete range (e.g. typing `5-1` on the way to `5-12`).
            continue;
          }
          validEnd = parsedEnd > verseStart ? parsedEnd : null;
        }

        candidates.add(
          InlineVerseMatch(
            start: m.start,
            end: m.end,
            anchor: VerseAnchor(
              bookId: book.id,
              bookName: book.name,
              chapter: chapter,
              verseStart: verseStart,
              verseEnd: validEnd,
            ),
            matchedText: m.group(0)!,
          ),
        );
      }
    }

    // 2. Also match any explicit attached anchor displayLabels (exact canonical labels).
    for (final anchor in attachedAnchors) {
      final label = anchor.displayLabel;
      if (label.isEmpty) continue;
      final pattern = RegExp(
        '(?<![A-Za-z0-9@])${RegExp.escape(label)}(?![A-Za-z0-9:]|\\s*[-–—]\\s*\\d)',
      );
      for (final m in pattern.allMatches(text)) {
        candidates.add(
          InlineVerseMatch(
            start: m.start,
            end: m.end,
            anchor: anchor,
            matchedText: m.group(0)!,
          ),
        );
      }
    }

    // Prefer longer matches first when spans overlap (e.g. `Proverbs 13:1-4` over `Proverbs 13:1`).
    candidates.sort((a, b) {
      final lenCmp = (b.end - b.start).compareTo(a.end - a.start);
      if (lenCmp != 0) return lenCmp;
      return a.start.compareTo(b.start);
    });

    final matches = <InlineVerseMatch>[];
    for (final candidate in candidates) {
      _addIfNonOverlapping(matches, candidate);
    }

    matches.sort((a, b) => a.start.compareTo(b.start));
    return matches;
  }

  /// Extracts unique valid Scripture anchors written anywhere in [text] so notes
  /// can automatically attach passages mentioned in the text box.
  static List<VerseAnchor> extractAnchorsFromText({
    required String text,
    required List<BibleBook> books,
    KjvDatabase? kjvDb,
  }) {
    final matches = findInlineVerseLinks(
      text: text,
      attachedAnchors: const [],
      books: books,
      kjvDb: kjvDb,
    );
    final unique = <VerseAnchor>[];
    for (final m in matches) {
      if (!unique.contains(m.anchor)) {
        unique.add(m.anchor);
      }
    }
    return unique;
  }

  static bool _isCapitalizedCanonicalBook(String rawBook, BibleBook book) {
    final trimmed = rawBook.trim();
    if (trimmed.isEmpty) return false;
    final norm = _normalizeToken(trimmed);
    final bookNorm = _normalizeToken(book.name);
    final isFullCanonical = norm == bookNorm ||
        (book.id == 19 && norm == 'psalm') ||
        (book.id == 22 && norm == 'songofsongs');
    if (!isFullCanonical) return false;
    // Require first alphabetic character to be uppercase (e.g. `Psalm 23`, `1 Peter 2`).
    final firstLetterMatch = RegExp(r'[A-Za-z]').firstMatch(trimmed);
    if (firstLetterMatch == null) return false;
    final letter = firstLetterMatch.group(0)!;
    return letter == letter.toUpperCase();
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

  static List<BibleBook> _matchBooks(
    String rawBook,
    List<BibleBook> books, {
    bool allowFuzzy = true,
  }) {
    final norm = _normalizeToken(rawBook);
    if (norm.isEmpty) return const [];

    final ranked = <BibleBook>[];
    final seenIds = <int>{};

    void addBook(BibleBook b) {
      if (seenIds.add(b.id)) ranked.add(b);
    }

    // 1. Exact alias or exact normalized book name match.
    final exactAliasId = allowFuzzy ? _aliases[norm] : _plainTextAliases[norm];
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

    // 3. Prefix match on aliases (e.g., `1co` -> `1 Corinthians`, `kawi` -> `Mga Kawikaan`).
    final aliasMap = allowFuzzy ? _aliases : _plainTextAliases;
    for (final entry in aliasMap.entries) {
      if (entry.key.startsWith(norm)) {
        for (final b in books) {
          if (b.id == entry.value) {
            addBook(b);
            break;
          }
        }
      }
    }

    // 4. Fallback contains / mild typo match (edit distance <= 1 for >= 4 chars) for `@` mode.
    if (allowFuzzy && ranked.isEmpty && norm.length >= 3) {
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

  static bool _isExactPlainBookOrAlias(String rawBook, List<BibleBook> books) {
    final norm = _normalizeToken(rawBook);
    if (norm.isEmpty) return false;
    if (_plainTextAliases.containsKey(norm)) return true;
    return books.any((b) => _normalizeToken(b.name) == norm);
  }

  static String _normalizeToken(String raw) {
    var cleaned = raw.toLowerCase().replaceAll(RegExp(r'[\.\s\-]+'), '');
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
}
