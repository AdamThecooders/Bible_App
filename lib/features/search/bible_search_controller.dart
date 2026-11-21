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
    this.exactPhrase = false,
    this.parsedReference,
    this.results = const [],
    this.elapsedMs = 0,
  });

  final String query;
  final TestamentFilter testament;
  final bool exactPhrase;
  final VerseAnchor? parsedReference;
  final List<BibleSearchResult> results;
  final int elapsedMs;

  BibleSearchState copyWith({
    String? query,
    TestamentFilter? testament,
    bool? exactPhrase,
    VerseAnchor? parsedReference,
    bool clearParsedReference = false,
    List<BibleSearchResult>? results,
    int? elapsedMs,
  }) {
    return BibleSearchState(
      query: query ?? this.query,
      testament: testament ?? this.testament,
      exactPhrase: exactPhrase ?? this.exactPhrase,
      parsedReference: clearParsedReference
          ? null
          : (parsedReference ?? this.parsedReference),
      results: results ?? this.results,
      elapsedMs: elapsedMs ?? this.elapsedMs,
    );
  }
}

class BibleSearchController extends StateNotifier<BibleSearchState> {
  BibleSearchController(this._db) : super(const BibleSearchState()) {
    _allBooks = _db.getBooks();
  }

  final KjvDatabase _db;
  late final List<BibleBook> _allBooks;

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

  void updateQuery(String query) {
    _runSearch(
      query: query,
      testament: state.testament,
      exactPhrase: state.exactPhrase,
    );
  }

  void setTestamentFilter(TestamentFilter filter) {
    _runSearch(
      query: state.query,
      testament: filter,
      exactPhrase: state.exactPhrase,
    );
  }

  void setExactPhrase(bool exact) {
    _runSearch(
      query: state.query,
      testament: state.testament,
      exactPhrase: exact,
    );
  }

  void clear() {
    state = BibleSearchState(
      testament: state.testament,
      exactPhrase: state.exactPhrase,
    );
  }

  void _runSearch({
    required String query,
    required TestamentFilter testament,
    required bool exactPhrase,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = BibleSearchState(
        query: query,
        testament: testament,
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
      testament: testamentCode,
      exactPhrase: exactPhrase,
      limit: 100,
    );
    sw.stop();

    state = BibleSearchState(
      query: query,
      testament: testament,
      exactPhrase: exactPhrase,
      parsedReference: parsed,
      results: hits,
      elapsedMs: sw.elapsedMilliseconds,
    );
  }
}

final bibleSearchControllerProvider =
    StateNotifierProvider<BibleSearchController, BibleSearchState>((ref) {
  final db = ref.watch(kjvDatabaseProvider);
  return BibleSearchController(db);
});
