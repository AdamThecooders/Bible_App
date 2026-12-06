import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../../core/verse_link/verse_anchor.dart';

class BibleReaderState {
  const BibleReaderState({
    required this.book,
    required this.chapter,
    required this.verses,
    this.highlightedVerseStart,
    this.highlightedVerseEnd,
    this.highlightToken = 0,
  });

  final BibleBook book;
  final int chapter;
  final List<BibleVerse> verses;
  final int? highlightedVerseStart;
  final int? highlightedVerseEnd;

  /// Incremented on every verse redirect so repeated jumps to the same verse still scroll/pulse.
  final int highlightToken;

  bool get hasPreviousChapter => !(book.id == 1 && chapter == 1);
  bool get hasNextChapter => !(book.id == 66 && chapter == book.chapterCount);

  bool isVerseHighlighted(int verseNumber) {
    final start = highlightedVerseStart;
    if (start == null || start <= 0) return false;
    final end = highlightedVerseEnd ?? start;
    return verseNumber >= start && verseNumber <= end;
  }

  BibleReaderState copyWith({
    BibleBook? book,
    int? chapter,
    List<BibleVerse>? verses,
    int? highlightedVerseStart,
    int? highlightedVerseEnd,
    int? highlightToken,
    bool clearHighlight = false,
  }) {
    return BibleReaderState(
      book: book ?? this.book,
      chapter: chapter ?? this.chapter,
      verses: verses ?? this.verses,
      highlightedVerseStart: clearHighlight
          ? null
          : (highlightedVerseStart ?? this.highlightedVerseStart),
      highlightedVerseEnd: clearHighlight
          ? null
          : (highlightedVerseEnd ?? this.highlightedVerseEnd),
      highlightToken: highlightToken ?? this.highlightToken,
    );
  }
}

class BibleReaderController extends StateNotifier<BibleReaderState> {
  BibleReaderController(this._db, this._settingsNotifier, ReaderSettings initial)
      : super(_loadInitialState(_db, initial));

  KjvDatabase _db;
  final ReaderSettingsNotifier _settingsNotifier;

  /// Switches the active translation DB in-place while keeping the exact
  /// current book, chapter, and any active verse highlight intact.
  void setDatabase(KjvDatabase db) {
    if (identical(_db, db)) return;
    _db = db;
    final book = _db.getBookById(state.book.id) ?? _db.getBookById(1)!;
    final safeChapter = state.chapter.clamp(1, book.chapterCount);
    final verses = _db.getChapterVerses(book.id, safeChapter);
    state = state.copyWith(
      book: book,
      chapter: safeChapter,
      verses: verses,
    );
  }

  static BibleReaderState _loadInitialState(
    KjvDatabase db,
    ReaderSettings settings,
  ) {
    final book = db.getBookById(settings.lastBookId) ?? db.getBookById(1)!;
    final chapter = settings.lastChapter.clamp(1, book.chapterCount);
    final verses = db.getChapterVerses(book.id, chapter);
    return BibleReaderState(
      book: book,
      chapter: chapter,
      verses: verses,
    );
  }

  /// Opens a chapter and optionally scrolls/highlights a target verse or range.
  Future<void> openPassage({
    required int bookId,
    required int chapter,
    int? verseStart,
    int? verseEnd,
  }) async {
    final book = _db.getBookById(bookId) ?? _db.getBookById(1)!;
    final safeChapter = chapter.clamp(1, book.chapterCount);
    final verses = _db.getChapterVerses(book.id, safeChapter);

    final hasVerseHighlight = verseStart != null && verseStart > 0;
    state = BibleReaderState(
      book: book,
      chapter: safeChapter,
      verses: verses,
      highlightedVerseStart: hasVerseHighlight ? verseStart : null,
      highlightedVerseEnd: hasVerseHighlight ? verseEnd : null,
      highlightToken:
          hasVerseHighlight ? state.highlightToken + 1 : state.highlightToken,
    );

    await _settingsNotifier.saveLastPassage(book.id, safeChapter);
  }

  Future<void> openAnchor(VerseAnchor anchor) {
    return openPassage(
      bookId: anchor.bookId,
      chapter: anchor.chapter,
      verseStart: anchor.verseStart > 0 ? anchor.verseStart : null,
      verseEnd: anchor.verseEnd,
    );
  }

  Future<void> nextChapter() async {
    if (!state.hasNextChapter) return;
    if (state.chapter < state.book.chapterCount) {
      await openPassage(bookId: state.book.id, chapter: state.chapter + 1);
    } else {
      await openPassage(bookId: state.book.id + 1, chapter: 1);
    }
  }

  Future<void> previousChapter() async {
    if (!state.hasPreviousChapter) return;
    if (state.chapter > 1) {
      await openPassage(bookId: state.book.id, chapter: state.chapter - 1);
    } else {
      final prevBook = _db.getBookById(state.book.id - 1)!;
      await openPassage(
        bookId: prevBook.id,
        chapter: prevBook.chapterCount,
      );
    }
  }

  void clearHighlight() {
    if (state.highlightedVerseStart == null) return;
    state = state.copyWith(clearHighlight: true);
  }
}

final readerSelectionActiveProvider = StateProvider<bool>((ref) => false);

final bibleReaderControllerProvider =
    StateNotifierProvider<BibleReaderController, BibleReaderState>((ref) {
  final initialDb = ref.read(activeBibleDatabaseProvider);
  final settingsNotifier = ref.read(readerSettingsProvider.notifier);
  final initialSettings = ref.read(readerSettingsProvider);
  final controller =
      BibleReaderController(initialDb, settingsNotifier, initialSettings);
  ref.listen<KjvDatabase>(activeBibleDatabaseProvider, (_, nextDb) {
    controller.setDatabase(nextDb);
  });
  return controller;
});

final allBookmarksWithNotesProvider =
    StreamProvider<List<BookmarkWithNotes>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllBookmarksWithNotes();
});

final chapterBookmarksProvider = StreamProvider.family<List<VerseBookmark>,
    ({int bookId, int chapter})>((ref, key) {
  return ref
      .watch(appDatabaseProvider)
      .watchChapterBookmarks(key.bookId, key.chapter);
});

final chapterLinkedNotesProvider = StreamProvider.family<
    Map<int, List<NoteWithAnchors>>, ({int bookId, int chapter})>((ref, key) {
  return ref
      .watch(appDatabaseProvider)
      .watchChapterLinkedNotes(key.bookId, key.chapter);
});
