import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/verse_link/reference_parser.dart';
import '../../core/verse_link/verse_anchor.dart';

enum TestamentFilter { all, ot, nt }

class BibleSearchState {
  const BibleSearchState({
    this.query = '',
    this.testament = TestamentFilter.all,
    this.selectedBook,
    this.selectedChapter,
    this.exactPhrase = false,
    this.parsedReference,
    this.results = const [],
    this.elapsedMs = 0,
  });

  final String query;
  final TestamentFilter testament;
  final BibleBook? selectedBook;
  final int? selectedChapter;
  final bool exactPhrase;
  final VerseAnchor? parsedReference;
  final List<BibleSearchResult> results;
  final int elapsedMs;
}

class BibleSearchController extends StateNotifier<BibleSearchState> {
  BibleSearchController(this._db) : super(const BibleSearchState()) {
    _allBooks = _db.getBooks();
  }

  KjvDatabase _db;
  List<BibleBook> _allBooks = const [];

  void setDatabase(KjvDatabase db) {
    if (identical(_db, db)) return;
    _db = db;
    _allBooks = _db.getBooks();
    final updatedBook = state.selectedBook != null
        ? _db.getBookById(state.selectedBook!.id)
        : null;
    _runSearch(
      query: state.query,
      testament: state.testament,
      selectedBook: updatedBook,
      selectedChapter: updatedBook == null ? null : state.selectedChapter,
      exactPhrase: state.exactPhrase,
    );
  }

  List<BibleBook> getBooks({
    TestamentFilter testament = TestamentFilter.all,
    bool alphabetical = false,
  }) {
    final code = switch (testament) {
      TestamentFilter.all => null,
      TestamentFilter.ot => 'OT',
      TestamentFilter.nt => 'NT',
    };
    return _db.getBooks(testament: code, alphabetical: alphabetical);
  }

  BibleBook? getBookById(int bookId) => _db.getBookById(bookId);

  List<BibleVerse> getChapterVerses(int bookId, int chapter) =>
      _db.getChapterVerses(bookId, chapter);

  void updateQuery(String query) {
    _runSearch(
      query: query,
      testament: state.testament,
      selectedBook: state.selectedBook,
      selectedChapter: state.selectedChapter,
      exactPhrase: state.exactPhrase,
    );
  }

  void setTestamentFilter(TestamentFilter filter) {
    // Clear book/chapter scope if it conflicts with the newly chosen testament.
    var book = state.selectedBook;
    var chapter = state.selectedChapter;
    if (book != null) {
      if ((filter == TestamentFilter.ot && book.testament != 'OT') ||
          (filter == TestamentFilter.nt && book.testament != 'NT')) {
        book = null;
        chapter = null;
      }
    }
    _runSearch(
      query: state.query,
      testament: filter,
      selectedBook: book,
      selectedChapter: chapter,
      exactPhrase: state.exactPhrase,
    );
  }

  void setBookFilter(BibleBook? book) {
    _runSearch(
      query: state.query,
      testament: book == null
          ? state.testament
          : (book.testament == 'NT' ? TestamentFilter.nt : TestamentFilter.ot),
      selectedBook: book,
      selectedChapter: null,
      exactPhrase: state.exactPhrase,
    );
  }

  void setChapterFilter(int? chapter) {
    _runSearch(
      query: state.query,
      testament: state.testament,
      selectedBook: state.selectedBook,
      selectedChapter: state.selectedBook == null ? null : chapter,
      exactPhrase: state.exactPhrase,
    );
  }

  void setExactPhrase(bool exact) {
    _runSearch(
      query: state.query,
      testament: state.testament,
      selectedBook: state.selectedBook,
      selectedChapter: state.selectedChapter,
      exactPhrase: exact,
    );
  }

  void clear() {
    state = BibleSearchState(
      testament: state.testament,
      selectedBook: state.selectedBook,
      selectedChapter: state.selectedChapter,
      exactPhrase: state.exactPhrase,
    );
  }

  void _runSearch({
    required String query,
    required TestamentFilter testament,
    required BibleBook? selectedBook,
    required int? selectedChapter,
    required bool exactPhrase,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = BibleSearchState(
        query: query,
        testament: testament,
        selectedBook: selectedBook,
        selectedChapter: selectedChapter,
        exactPhrase: exactPhrase,
      );
      return;
    }

    final sw = Stopwatch()..start();
    final parsed = ReferenceParser.parse(trimmed, _allBooks);
    final testamentCode = switch (testament) {
      TestamentFilter.all => null,
      TestamentFilter.ot => 'OT',
      TestamentFilter.nt => 'NT',
    };

    final hits = _db.searchVerses(
      trimmed,
      testament: selectedBook == null ? testamentCode : null,
      bookId: selectedBook?.id,
      chapter: selectedChapter,
      exactPhrase: exactPhrase,
      limit: 100,
    );
    sw.stop();

    state = BibleSearchState(
      query: query,
      testament: testament,
      selectedBook: selectedBook,
      selectedChapter: selectedChapter,
      exactPhrase: exactPhrase,
      parsedReference: parsed,
      results: hits,
      elapsedMs: sw.elapsedMilliseconds,
    );
  }
}

final bibleSearchControllerProvider =
    StateNotifierProvider<BibleSearchController, BibleSearchState>((ref) {
  final initialDb = ref.read(activeBibleDatabaseProvider);
  final controller = BibleSearchController(initialDb);
  ref.listen<KjvDatabase>(activeBibleDatabaseProvider, (_, nextDb) {
    controller.setDatabase(nextDb);
  });
  return controller;
});
