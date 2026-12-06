import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../verse_link/verse_anchor.dart';
import 'bible_translation.dart';

class BibleVerse {
  const BibleVerse({
    required this.id,
    required this.bookId,
    required this.chapter,
    required this.verse,
    required this.text,
  });

  final int id;
  final int bookId;
  final int chapter;
  final int verse;
  final String text;
}

class BibleSearchResult {
  const BibleSearchResult({
    required this.bookId,
    required this.bookName,
    required this.abbrev,
    required this.chapter,
    required this.verse,
    required this.text,
  });

  final int bookId;
  final String bookName;
  final String abbrev;
  final int chapter;
  final int verse;
  final String text;

  VerseAnchor toAnchor() => VerseAnchor(
        bookId: bookId,
        bookName: bookName,
        chapter: chapter,
        verseStart: verse,
      );
}

/// Read-only wrapper around a bundled 66-book SQLite + FTS5 Bible database
/// (KJV English or Tagalog Ang Biblia 1905).
class KjvDatabase {
  KjvDatabase._(this._db, this.translation);

  final Database _db;
  final BibleTranslation translation;

  /// Copies the bundled asset DB into app documents storage on first run
  /// and opens it read-only. Never makes any network calls.
  static Future<KjvDatabase> openFromAssets({
    BibleTranslation translation = BibleTranslation.kjv,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final targetFile = File(p.join(docsDir.path, translation.localFileName));

    if (!await targetFile.exists()) {
      final byteData = await rootBundle.load(translation.assetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final tempFile = File('${targetFile.path}.tmp');
      await tempFile.writeAsBytes(bytes, flush: true);
      await tempFile.rename(targetFile.path);
    }

    final db = sqlite3.open(targetFile.path, mode: OpenMode.readOnly);
    return KjvDatabase._(db, translation);
  }

  /// Opens an existing SQLite file directly (used in unit/widget tests).
  factory KjvDatabase.openFile(
    String filePath, {
    BibleTranslation translation = BibleTranslation.kjv,
  }) {
    final db = sqlite3.open(filePath, mode: OpenMode.readOnly);
    return KjvDatabase._(db, translation);
  }

  List<BibleBook> getBooks({String? testament, bool alphabetical = false}) {
    final whereClause =
        testament != null ? 'WHERE testament = ?' : '';
    final orderClause = alphabetical ? 'ORDER BY name ASC' : 'ORDER BY id ASC';
    final sql = '''
      SELECT id, name, abbrev, testament, chapter_count, verse_count
      FROM books
      $whereClause
      $orderClause
    ''';

    final rows = testament != null
        ? _db.select(sql, [testament])
        : _db.select(sql);

    return rows
        .map(
          (row) => BibleBook(
            id: row['id'] as int,
            name: row['name'] as String,
            abbrev: row['abbrev'] as String,
            testament: row['testament'] as String,
            chapterCount: row['chapter_count'] as int,
            verseCount: row['verse_count'] as int,
          ),
        )
        .toList(growable: false);
  }

  BibleBook? getBookById(int bookId) {
    final rows = _db.select(
      '''
      SELECT id, name, abbrev, testament, chapter_count, verse_count
      FROM books
      WHERE id = ?
      ''',
      [bookId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return BibleBook(
      id: row['id'] as int,
      name: row['name'] as String,
      abbrev: row['abbrev'] as String,
      testament: row['testament'] as String,
      chapterCount: row['chapter_count'] as int,
      verseCount: row['verse_count'] as int,
    );
  }

  List<BibleVerse> getChapterVerses(int bookId, int chapter) {
    final rows = _db.select(
      '''
      SELECT id, book_id, chapter, verse, text
      FROM verses
      WHERE book_id = ? AND chapter = ?
      ORDER BY verse ASC
      ''',
      [bookId, chapter],
    );
    return rows
        .map(
          (row) => BibleVerse(
            id: row['id'] as int,
            bookId: row['book_id'] as int,
            chapter: row['chapter'] as int,
            verse: row['verse'] as int,
            text: row['text'] as String,
          ),
        )
        .toList(growable: false);
  }

  int getChapterVerseCount(int bookId, int chapter) {
    final rows = _db.select(
      'SELECT COUNT(*) AS cnt FROM verses WHERE book_id = ? AND chapter = ?',
      [bookId, chapter],
    );
    return (rows.first['cnt'] as int?) ?? 0;
  }

  /// Sub-50ms offline FTS5 search supporting exact words, exact phrases,
  /// testament filter, and optional book/chapter narrowing.
  List<BibleSearchResult> searchVerses(
    String rawQuery, {
    String? testament,
    int? bookId,
    int? chapter,
    bool exactPhrase = false,
    int limit = 100,
  }) {
    final ftsQuery = buildFtsQuery(rawQuery, exactPhrase: exactPhrase);
    if (ftsQuery == null) return const [];

    final filters = StringBuffer();
    final params = <Object?>[ftsQuery];
    if (testament != null) {
      filters.write(' AND b.testament = ?');
      params.add(testament);
    }
    if (bookId != null) {
      filters.write(' AND v.book_id = ?');
      params.add(bookId);
    }
    if (chapter != null) {
      filters.write(' AND v.chapter = ?');
      params.add(chapter);
    }
    params.add(limit);

    final rows = _db.select(
      '''
      SELECT v.book_id, b.name AS book_name, b.abbrev, v.chapter, v.verse, v.text
      FROM verses_fts f
      JOIN verses v ON v.id = f.rowid
      JOIN books b ON b.id = v.book_id
      WHERE verses_fts MATCH ?
      $filters
      ORDER BY bm25(verses_fts), v.id ASC
      LIMIT ?
      ''',
      params,
    );

    return rows
        .map(
          (row) => BibleSearchResult(
            bookId: row['book_id'] as int,
            bookName: row['book_name'] as String,
            abbrev: row['abbrev'] as String,
            chapter: row['chapter'] as int,
            verse: row['verse'] as int,
            text: row['text'] as String,
          ),
        )
        .toList(growable: false);
  }

  /// Sanitizes user input into a safe FTS5 MATCH expression.
  /// Quoted input or [exactPhrase]=true searches consecutive tokens as a phrase.
  static String? buildFtsQuery(String rawQuery, {bool exactPhrase = false}) {
    var trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return null;

    final isQuoted =
        trimmed.length >= 2 && trimmed.startsWith('"') && trimmed.endsWith('"');
    if (isQuoted) {
      trimmed = trimmed.substring(1, trimmed.length - 1).trim();
    }

    final tokens = RegExp(r"[\p{L}\p{N}']+", unicode: true)
        .allMatches(trimmed)
        .map((m) => m.group(0)!)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    if (tokens.isEmpty) return null;

    final escapedTokens =
        tokens.map((t) => t.replaceAll('"', '""')).toList(growable: false);

    if (exactPhrase || isQuoted || escapedTokens.length == 1) {
      return '"${escapedTokens.join(' ')}"';
    }

    // Multiple unquoted words: require every exact word in any order.
    return escapedTokens.map((t) => '"$t"').join(' AND ');
  }

  void close() => _db.dispose();
}
