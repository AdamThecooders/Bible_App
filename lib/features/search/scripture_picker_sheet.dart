import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import 'bible_search_controller.dart';

enum ScripturePickerStep { book, chapter, verse }

/// Reusable Book → Chapter → Verse selector with clickable Book/Chapter/Verse
/// breadcrumbs, quick book filter, Testament filter (OT/NT distinct colors),
/// and Canonical/A–Z sorting.
class ScripturePickerSheet extends ConsumerStatefulWidget {
  const ScripturePickerSheet({
    super.key,
    this.initialBookId,
    this.initialChapter,
    this.initialStep,
    this.allowVerseRange = false,
    this.selectChapterOnly = false,
    this.selectBookOnly = false,
    this.title = 'Select Passage',
  });

  final int? initialBookId;
  final int? initialChapter;
  final ScripturePickerStep? initialStep;
  final bool allowVerseRange;
  final bool selectChapterOnly;
  final bool selectBookOnly;
  final String title;

  static Future<VerseAnchor?> show(
    BuildContext context, {
    int? initialBookId,
    int? initialChapter,
    ScripturePickerStep? initialStep,
    bool allowVerseRange = false,
    bool selectChapterOnly = false,
    bool selectBookOnly = false,
    String title = 'Select Passage',
  }) {
    return showModalBottomSheet<VerseAnchor>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ScripturePickerSheet(
          initialBookId: initialBookId,
          initialChapter: initialChapter,
          initialStep: initialStep,
          allowVerseRange: allowVerseRange,
          selectChapterOnly: selectChapterOnly,
          selectBookOnly: selectBookOnly,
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
  final TextEditingController _bookSearchController = TextEditingController();
  TestamentFilter _testament = TestamentFilter.all;
  bool _alphabetical = false;
  BibleBook? _selectedBook;
  int? _selectedChapter;
  int? _rangeStart;
  int? _rangeEnd;
  late ScripturePickerStep _step;

  @override
  void initState() {
    super.initState();
    if (widget.initialBookId != null) {
      final db = ref.read(activeBibleDatabaseProvider);
      _selectedBook = db.getBookById(widget.initialBookId!);
      if (_selectedBook != null && widget.initialChapter != null) {
        _selectedChapter = widget.initialChapter!.clamp(
          1,
          _selectedBook!.chapterCount,
        );
      }
    }
    if (widget.initialStep != null) {
      _step = widget.initialStep!;
      if (_step == ScripturePickerStep.chapter && _selectedBook == null) {
        _step = ScripturePickerStep.book;
      }
      if (_step == ScripturePickerStep.verse &&
          (_selectedBook == null || _selectedChapter == null)) {
        _step = _selectedBook == null
            ? ScripturePickerStep.book
            : ScripturePickerStep.chapter;
      }
    } else if (_selectedBook == null) {
      _step = ScripturePickerStep.book;
    } else if (_selectedChapter == null || widget.selectChapterOnly) {
      _step = ScripturePickerStep.chapter;
    } else {
      _step = ScripturePickerStep.verse;
    }
  }

  @override
  void dispose() {
    _bookSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(activeBibleDatabaseProvider);
    final theme = Theme.of(context);

    final testamentCode = switch (_testament) {
      TestamentFilter.all => null,
      TestamentFilter.ot => 'OT',
      TestamentFilter.nt => 'NT',
    };
    final allBooks = db.getBooks(
      testament: testamentCode,
      alphabetical: _alphabetical,
    );
    final bookQuery = _bookSearchController.text.trim().toLowerCase();
    final books = bookQuery.isEmpty
        ? allBooks
        : allBooks
            .where(
              (b) =>
                  b.name.toLowerCase().contains(bookQuery) ||
                  b.abbrev.toLowerCase().contains(bookQuery),
            )
            .toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
          child: Row(
            children: [
              if (_step != ScripturePickerStep.book)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    setState(() {
                      if (_step == ScripturePickerStep.verse) {
                        _step = ScripturePickerStep.chapter;
                        _rangeStart = null;
                        _rangeEnd = null;
                      } else {
                        _step = ScripturePickerStep.book;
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
        if (!widget.selectBookOnly) _buildClickableBreadcrumbs(context),
        const Divider(height: 1),
        Expanded(
          child: switch (_step) {
            ScripturePickerStep.book => _buildBookStep(context, books),
            ScripturePickerStep.chapter =>
              _buildChapterStep(context, _selectedBook!),
            ScripturePickerStep.verse => _buildVerseStep(
                context,
                _selectedBook!,
                _selectedChapter!,
                db.getChapterVerseCount(_selectedBook!.id, _selectedChapter!),
              ),
          },
        ),
      ],
    );
  }

  Widget _buildClickableBreadcrumbs(BuildContext context) {
    final theme = Theme.of(context);
    final selectedPalette = _selectedBook != null
        ? TestamentPalette.forTestamentCode(context, _selectedBook!.testament)
        : null;

    Widget crumb({
      required String label,
      required bool active,
      required VoidCallback? onTap,
    }) {
      final bg = active
          ? (selectedPalette?.container ?? theme.colorScheme.primaryContainer)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
      final fg = active
          ? (selectedPalette?.onContainer ??
              theme.colorScheme.onPrimaryContainer)
          : (onTap == null
              ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
              : theme.colorScheme.onSurface);
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: fg,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          crumb(
            label: _selectedBook?.name ?? 'Book',
            active: _step == ScripturePickerStep.book,
            onTap: () => setState(() {
              _step = ScripturePickerStep.book;
              _rangeStart = null;
              _rangeEnd = null;
            }),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Icon(Icons.chevron_right, size: 16),
          ),
          crumb(
            label: _selectedChapter != null
                ? 'Ch. $_selectedChapter'
                : 'Chapter',
            active: _step == ScripturePickerStep.chapter,
            onTap: _selectedBook != null
                ? () => setState(() {
                      _step = ScripturePickerStep.chapter;
                      _rangeStart = null;
                      _rangeEnd = null;
                    })
                : null,
          ),
          if (!widget.selectChapterOnly) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.chevron_right, size: 16),
            ),
            crumb(
              label: 'Verse',
              active: _step == ScripturePickerStep.verse,
              onTap: (_selectedBook != null && _selectedChapter != null)
                  ? () => setState(() => _step = ScripturePickerStep.verse)
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  String _headerTitle() {
    if (_step == ScripturePickerStep.book || _selectedBook == null) {
      return widget.title;
    }
    if (_step == ScripturePickerStep.chapter || _selectedChapter == null) {
      return _selectedBook!.name;
    }
    return '${_selectedBook!.name} $_selectedChapter';
  }

  Widget _buildBookStep(BuildContext context, List<BibleBook> books) {
    final otPalette = TestamentPalette.of(context, isNewTestament: false);
    final ntPalette = TestamentPalette.of(context, isNewTestament: true);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _bookSearchController,
            decoration: InputDecoration(
              hintText: 'Filter books',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _bookSearchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _bookSearchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _testament == TestamentFilter.all,
                onSelected: (_) =>
                    setState(() => _testament = TestamentFilter.all),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text(
                  'OT',
                  style: TextStyle(
                    color: _testament == TestamentFilter.ot
                        ? otPalette.onContainer
                        : otPalette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selectedColor: otPalette.container,
                selected: _testament == TestamentFilter.ot,
                onSelected: (_) =>
                    setState(() => _testament = TestamentFilter.ot),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text(
                  'NT',
                  style: TextStyle(
                    color: _testament == TestamentFilter.nt
                        ? ntPalette.onContainer
                        : ntPalette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selectedColor: ntPalette.container,
                selected: _testament == TestamentFilter.nt,
                onSelected: (_) =>
                    setState(() => _testament = TestamentFilter.nt),
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(
                  _alphabetical
                      ? Icons.sort_by_alpha
                      : Icons.format_list_numbered,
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
              final palette = TestamentPalette.forTestamentCode(
                context,
                book.testament,
              );
              return ListTile(
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: palette.container,
                  child: Text(
                    book.testament,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.onContainer,
                    ),
                  ),
                ),
                title: Text(
                  book.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: book.testament == 'NT' ? palette.accent : null,
                  ),
                ),
                subtitle: Text('${book.chapterCount} chapters'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (widget.selectBookOnly) {
                    Navigator.of(context).pop(
                      VerseAnchor(
                        bookId: book.id,
                        bookName: book.name,
                        chapter: 1,
                        verseStart: 0,
                      ),
                    );
                    return;
                  }
                  setState(() {
                    _selectedBook = book;
                    _selectedChapter = null;
                    _rangeStart = null;
                    _rangeEnd = null;
                    _step = ScripturePickerStep.chapter;
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChapterStep(BuildContext context, BibleBook book) {
    final palette = TestamentPalette.forTestamentCode(context, book.testament);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = ResponsiveLayout.gridColumnsForWidth(
          constraints.maxWidth - 32,
          minTileWidth: 58,
        );
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: book.chapterCount,
          itemBuilder: (context, index) {
            final chapter = index + 1;
            final isSelected = _selectedChapter == chapter;
            return OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor:
                    isSelected ? palette.onContainer : palette.accent,
                backgroundColor: isSelected ? palette.container : null,
                side: BorderSide(
                  color: palette.accent
                      .withValues(alpha: isSelected ? 0.9 : 0.45),
                ),
              ),
              onPressed: () {
                if (widget.selectChapterOnly) {
                  Navigator.of(context).pop(
                    VerseAnchor(
                      bookId: book.id,
                      bookName: book.name,
                      chapter: chapter,
                      verseStart: 0,
                    ),
                  );
                  return;
                }
                setState(() {
                  _selectedChapter = chapter;
                  _rangeStart = null;
                  _rangeEnd = null;
                  _step = ScripturePickerStep.verse;
                });
              },
              child: Text('$chapter'),
            );
          },
        );
      },
    );
  }

  Widget _buildVerseStep(
    BuildContext context,
    BibleBook book,
    int chapter,
    int verseCount,
  ) {
    final palette = TestamentPalette.forTestamentCode(context, book.testament);
    final selectedAnchor = _rangeStart != null
        ? VerseAnchor(
            bookId: book.id,
            bookName: book.name,
            chapter: chapter,
            verseStart: _rangeStart!,
            verseEnd: (_rangeEnd != null && _rangeEnd! > _rangeStart!)
                ? _rangeEnd
                : null,
          )
        : null;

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
                style: FilledButton.styleFrom(
                  backgroundColor: palette.container,
                  foregroundColor: palette.onContainer,
                ),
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
              if (widget.allowVerseRange && selectedAnchor != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => setState(() {
                        _rangeStart = null;
                        _rangeEnd = null;
                      }),
                      child: const Text('Clear'),
                    ),
                    const SizedBox(width: 4),
                    FilledButton.icon(
                      key: const ValueKey('confirm_verse_range_button'),
                      icon: const Icon(Icons.add_link, size: 18),
                      onPressed: () => Navigator.of(context).pop(selectedAnchor),
                      label: Text('Attach ${selectedAnchor.displayLabel}'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (widget.allowVerseRange)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              _rangeStart == null
                  ? 'Tap 1 verse, or start & end for a range'
                  : _rangeEnd == null
                      ? 'v.$_rangeStart selected — tap end verse or Attach'
                      : '${selectedAnchor!.displayLabel} selected',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = ResponsiveLayout.gridColumnsForWidth(
                constraints.maxWidth - 32,
                minTileWidth: 58,
              );
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: verseCount,
                itemBuilder: (context, index) {
                  final verse = index + 1;
                  final isBoundary = verse == _rangeStart || verse == _rangeEnd;
                  final isBetween = _rangeStart != null &&
                      _rangeEnd != null &&
                      verse > _rangeStart! &&
                      verse < _rangeEnd!;
                  return OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: isBoundary
                          ? Theme.of(context).colorScheme.onPrimary
                          : (isBetween ? palette.onContainer : palette.accent),
                      backgroundColor: isBoundary
                          ? palette.accent
                          : (isBetween ? palette.container : null),
                      side: BorderSide(
                        color: palette.accent.withValues(
                          alpha: (isBoundary || isBetween) ? 0.9 : 0.4,
                        ),
                        width: isBoundary ? 1.6 : 1,
                      ),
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
                        setState(() {
                          _rangeStart = verse;
                          _rangeEnd = null;
                        });
                      } else if (_rangeEnd == null) {
                        if (verse == _rangeStart) {
                          Navigator.of(context).pop(
                            VerseAnchor(
                              bookId: book.id,
                              bookName: book.name,
                              chapter: chapter,
                              verseStart: verse,
                            ),
                          );
                        } else if (verse > _rangeStart!) {
                          setState(() => _rangeEnd = verse);
                        } else {
                          setState(() {
                            _rangeEnd = _rangeStart;
                            _rangeStart = verse;
                          });
                        }
                      } else {
                        setState(() {
                          _rangeStart = verse;
                          _rangeEnd = null;
                        });
                      }
                    },
                    child: Text(
                      '$verse',
                      style: TextStyle(
                        fontWeight:
                            (isBoundary || isBetween) ? FontWeight.w700 : null,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String bookNameShort(BibleBook book) => book.abbrev;
}
