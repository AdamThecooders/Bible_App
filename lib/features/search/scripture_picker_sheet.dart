import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_providers.dart';
import '../../core/verse_link/verse_anchor.dart';
import 'bible_search_controller.dart';

/// Reusable Book → Chapter → Verse selector with Testament filter & Canonical/A–Z sorting.
class ScripturePickerSheet extends ConsumerStatefulWidget {
  const ScripturePickerSheet({
    super.key,
    this.initialBookId,
    this.initialChapter,
    this.allowVerseRange = false,
    this.title = 'Select Passage',
  });

  final int? initialBookId;
  final int? initialChapter;
  final bool allowVerseRange;
  final String title;

  static Future<VerseAnchor?> show(
    BuildContext context, {
    int? initialBookId,
    int? initialChapter,
    bool allowVerseRange = false,
    String title = 'Select Passage',
  }) {
    return showModalBottomSheet<VerseAnchor>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ScripturePickerSheet(
          initialBookId: initialBookId,
          initialChapter: initialChapter,
          allowVerseRange: allowVerseRange,
          title: title,
        ),
      ),
    );
  }

  @override
  ConsumerState<ScripturePickerSheet> createState() =>
      _ScripturePickerSheetState();
}

class _ScripturePickerSheetState extends ConsumerState<ScripturePickerSheet> {
  TestamentFilter _testament = TestamentFilter.all;
  bool _alphabetical = false;
  BibleBook? _selectedBook;
  int? _selectedChapter;
  int? _rangeStart;

  @override
  void initState() {
    super.initState();
    if (widget.initialBookId != null) {
      final db = ref.read(kjvDatabaseProvider);
      _selectedBook = db.getBookById(widget.initialBookId!);
      if (_selectedBook != null && widget.initialChapter != null) {
        _selectedChapter = widget.initialChapter!.clamp(
          1,
          _selectedBook!.chapterCount,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(kjvDatabaseProvider);
    final theme = Theme.of(context);

    final testamentCode = switch (_testament) {
      TestamentFilter.all => null,
      TestamentFilter.ot => 'OT',
      TestamentFilter.nt => 'NT',
    };
    final books = db.getBooks(
      testament: testamentCode,
      alphabetical: _alphabetical,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              if (_selectedBook != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    setState(() {
                      if (_selectedChapter != null) {
                        _selectedChapter = null;
                        _rangeStart = null;
                      } else {
                        _selectedBook = null;
                      }
                    });
                  },
                ),
              Expanded(
                child: Text(
                  _headerTitle(),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _selectedBook == null
              ? _buildBookStep(books)
              : _selectedChapter == null
                  ? _buildChapterStep(_selectedBook!)
                  : _buildVerseStep(
                      _selectedBook!,
                      _selectedChapter!,
                      db.getChapterVerseCount(
                        _selectedBook!.id,
                        _selectedChapter!,
                      ),
                    ),
        ),
      ],
    );
  }

  String _headerTitle() {
    if (_selectedBook == null) return widget.title;
    if (_selectedChapter == null) return _selectedBook!.name;
    return '${_selectedBook!.name} $_selectedChapter';
  }

  Widget _buildBookStep(List<BibleBook> books) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _testament == TestamentFilter.all,
                      onSelected: (_) =>
                          setState(() => _testament = TestamentFilter.all),
                    ),
                    ChoiceChip(
                      label: const Text('OT'),
                      selected: _testament == TestamentFilter.ot,
                      onSelected: (_) =>
                          setState(() => _testament = TestamentFilter.ot),
                    ),
                    ChoiceChip(
                      label: const Text('NT'),
                      selected: _testament == TestamentFilter.nt,
                      onSelected: (_) =>
                          setState(() => _testament = TestamentFilter.nt),
                    ),
                  ],
                ),
              ),
              FilterChip(
                avatar: Icon(
                  _alphabetical ? Icons.sort_by_alpha : Icons.format_list_numbered,
                  size: 18,
                ),
                label: Text(_alphabetical ? 'A–Z' : 'Order'),
                selected: _alphabetical,
                onSelected: (v) => setState(() => _alphabetical = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              return ListTile(
                leading: CircleAvatar(
                  radius: 16,
                  child: Text(
                    book.testament,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                title: Text(book.name),
                subtitle: Text('${book.chapterCount} chapters'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => setState(() => _selectedBook = book),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChapterStep(BibleBook book) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: book.chapterCount,
      itemBuilder: (context, index) {
        final chapter = index + 1;
        return OutlinedButton(
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => setState(() => _selectedChapter = chapter),
          child: Text('$chapter'),
        );
      },
    );
  }

  Widget _buildVerseStep(BibleBook book, int chapter, int verseCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                icon: const Icon(Icons.menu_book, size: 18),
                label: Text('Whole Chapter (${book.abbrev} $chapter)'),
                onPressed: () {
                  Navigator.of(context).pop(
                    VerseAnchor(
                      bookId: book.id,
                      bookName: book.name,
                      chapter: chapter,
                      verseStart: 0,
                    ),
                  );
                },
              ),
              if (widget.allowVerseRange && _rangeStart != null)
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      VerseAnchor(
                        bookId: book.id,
                        bookName: book.name,
                        chapter: chapter,
                        verseStart: _rangeStart!,
                      ),
                    );
                  },
                  child: Text('Use v.$_rangeStart only'),
                ),
            ],
          ),
        ),
        if (widget.allowVerseRange)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              _rangeStart == null
                  ? 'Tap a verse (tap once for single verse, or tap a second verse for a range)'
                  : 'Selected start: v.$_rangeStart — tap an end verse or "Use v.$_rangeStart only"',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: verseCount,
            itemBuilder: (context, index) {
              final verse = index + 1;
              final isSelectedStart = _rangeStart == verse;
              return OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: isSelectedStart
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                ),
                onPressed: () {
                  if (!widget.allowVerseRange) {
                    Navigator.of(context).pop(
                      VerseAnchor(
                        bookId: book.id,
                        bookName: book.name,
                        chapter: chapter,
                        verseStart: verse,
                      ),
                    );
                    return;
                  }

                  if (_rangeStart == null) {
                    setState(() => _rangeStart = verse);
                  } else if (verse < _rangeStart!) {
                    setState(() => _rangeStart = verse);
                  } else {
                    Navigator.of(context).pop(
                      VerseAnchor(
                        bookId: book.id,
                        bookName: book.name,
                        chapter: chapter,
                        verseStart: _rangeStart!,
                        verseEnd: verse == _rangeStart ? null : verse,
                      ),
                    );
                  }
                },
                child: Text('$verse'),
              );
            },
          ),
        ),
      ],
    );
  }

  String bookNameShort(BibleBook book) => book.abbrev;
}
