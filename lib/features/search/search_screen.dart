import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../bible_reader/bible_reader_controller.dart';
import 'bible_search_controller.dart';
import 'scripture_picker_sheet.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _textController = TextEditingController();
  bool _alphabeticalBooks = false;
  TestamentFilter _browseTestament = TestamentFilter.all;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _jumpToAnchor(VerseAnchor anchor) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (mounted) {
      context.go('/bible');
    }
  }

  Future<void> _pickBookFilter(BibleSearchController controller) async {
    final anchor = await ScripturePickerSheet.show(
      context,
      initialStep: ScripturePickerStep.book,
      selectBookOnly: true,
      title: 'Filter by Book',
    );
    if (anchor == null) return;
    final book = controller.getBookById(anchor.bookId);
    if (book != null) {
      controller.setBookFilter(book);
    }
  }

  Future<void> _pickChapterFilter(
    BibleSearchController controller,
    BibleBook book,
  ) async {
    final anchor = await ScripturePickerSheet.show(
      context,
      initialBookId: book.id,
      initialStep: ScripturePickerStep.chapter,
      selectChapterOnly: true,
      title: '${book.name} — Select Chapter',
    );
    if (anchor == null) return;
    controller.setChapterFilter(anchor.chapter);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(bibleSearchControllerProvider);
    final controller = ref.read(bibleSearchControllerProvider.notifier);
    final theme = Theme.of(context);
    final hasQuery = searchState.query.trim().isNotEmpty;
    final otPalette = TestamentPalette.of(context, isNewTestament: false);
    final ntPalette = TestamentPalette.of(context, isNewTestament: true);
    final settings = ref.watch(readerSettingsProvider);
    final selectedBook = searchState.selectedBook;
    final selectedBookPalette = selectedBook != null
        ? TestamentPalette.forTestamentCode(context, selectedBook.testament)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              key: const ValueKey('search_translation_toggle'),
              visualDensity: VisualDensity.compact,
              backgroundColor: theme.colorScheme.primaryContainer,
              side: BorderSide.none,
              label: Text(
                settings.translation.shortLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              tooltip: 'Switch Bible version (${settings.translation.displayName})',
              onPressed: () {
                ref
                    .read(readerSettingsProvider.notifier)
                    .setTranslation(settings.translation.next);
              },
            ),
          ),
        ],
      ),
      body: AdaptiveContent(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pagePadding,
                4,
                context.pagePadding,
                8,
              ),
            child: TextField(
              controller: _textController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: selectedBook == null
                    ? 'Search verses or reference'
                    : 'Search in ${selectedBook.name}${searchState.selectedChapter != null ? ' ${searchState.selectedChapter}' : ''}',
                prefixIcon: Icon(
                  Icons.search,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                suffixIcon: hasQuery
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _textController.clear();
                          controller.clear();
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.45),
                  ),
                ),
              ),
              onChanged: controller.updateQuery,
            ),
          ),
          // Clickable Book & Chapter selector bar for targeted searching & quick browsing.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                InputChip(
                  avatar: Icon(
                    Icons.menu_book_outlined,
                    size: 16,
                    color: selectedBookPalette?.onContainer,
                  ),
                  label: Text(
                    selectedBook != null
                        ? 'Book: ${selectedBook.name}'
                        : 'Book: All',
                    style: selectedBookPalette != null
                        ? TextStyle(
                            color: selectedBookPalette.onContainer,
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                  selected: selectedBook != null,
                  selectedColor: selectedBookPalette?.container,
                  onPressed: () => _pickBookFilter(controller),
                  onDeleted: selectedBook != null
                      ? () => controller.setBookFilter(null)
                      : null,
                ),
                if (selectedBook != null) ...[
                  const SizedBox(width: 8),
                  InputChip(
                    avatar: Icon(
                      Icons.tag,
                      size: 16,
                      color: selectedBookPalette?.onContainer,
                    ),
                    label: Text(
                      searchState.selectedChapter != null
                          ? 'Chapter ${searchState.selectedChapter}'
                          : 'Chapter: All',
                      style: TextStyle(
                        color: selectedBookPalette?.onContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: searchState.selectedChapter != null,
                    selectedColor: selectedBookPalette?.container,
                    onPressed: () =>
                        _pickChapterFilter(controller, selectedBook),
                    onDeleted: searchState.selectedChapter != null
                        ? () => controller.setChapterFilter(null)
                        : null,
                  ),
                ],
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Exact phrase'),
                  selected: searchState.exactPhrase,
                  onSelected: controller.setExactPhrase,
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected:
                      (hasQuery ? searchState.testament : _browseTestament) ==
                          TestamentFilter.all,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.all);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.all);
                      controller.setTestamentFilter(TestamentFilter.all);
                    }
                  },
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(
                    'Old Testament',
                    style: TextStyle(
                      color: (hasQuery
                                  ? searchState.testament
                                  : _browseTestament) ==
                              TestamentFilter.ot
                          ? otPalette.onContainer
                          : otPalette.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selectedColor: otPalette.container,
                  selected:
                      (hasQuery ? searchState.testament : _browseTestament) ==
                          TestamentFilter.ot,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.ot);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.ot);
                      controller.setTestamentFilter(TestamentFilter.ot);
                    }
                  },
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(
                    'New Testament',
                    style: TextStyle(
                      color: (hasQuery
                                  ? searchState.testament
                                  : _browseTestament) ==
                              TestamentFilter.nt
                          ? ntPalette.onContainer
                          : ntPalette.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selectedColor: ntPalette.container,
                  selected:
                      (hasQuery ? searchState.testament : _browseTestament) ==
                          TestamentFilter.nt,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.nt);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.nt);
                      controller.setTestamentFilter(TestamentFilter.nt);
                    }
                  },
                ),
                if (!hasQuery && selectedBook == null) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    avatar: Icon(
                      _alphabeticalBooks
                          ? Icons.sort_by_alpha
                          : Icons.format_list_numbered,
                      size: 16,
                    ),
                    label: Text(_alphabeticalBooks ? 'A–Z' : 'Canonical'),
                    selected: _alphabeticalBooks,
                    onSelected: (v) => setState(() => _alphabeticalBooks = v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: hasQuery
                ? _buildSearchResults(context, theme, searchState)
                : selectedBook != null
                    ? _buildScopedBookChapterBrowser(
                        context,
                        theme,
                        controller,
                        selectedBook,
                        searchState.selectedChapter,
                      )
                    : _buildBookBrowser(context, controller),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildScopedBookChapterBrowser(
    BuildContext context,
    ThemeData theme,
    BibleSearchController controller,
    BibleBook book,
    int? chapter,
  ) {
    final palette = TestamentPalette.forTestamentCode(context, book.testament);

    if (chapter != null) {
      final verses = controller.getChapterVerses(book.id, chapter);
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Card(
            color: palette.container,
            child: ListTile(
              leading: Icon(Icons.menu_book, color: palette.onContainer),
              title: Text(
                'Open ${book.name} $chapter in Reader',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: palette.onContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: Icon(Icons.arrow_forward, color: palette.onContainer),
              onTap: () => _jumpToAnchor(
                VerseAnchor(
                  bookId: book.id,
                  bookName: book.name,
                  chapter: chapter,
                  verseStart: 0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final v in verses)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                title: Text(
                  '${book.name} $chapter:${v.verse}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  v.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _jumpToAnchor(
                  VerseAnchor(
                    bookId: book.id,
                    bookName: book.name,
                    chapter: chapter,
                    verseStart: v.verse,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = ResponsiveLayout.gridColumnsForWidth(
          constraints.maxWidth - 32,
          minTileWidth: 58,
        );
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: book.chapterCount,
          itemBuilder: (context, index) {
            final ch = index + 1;
            return OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: palette.accent,
                side: BorderSide(color: palette.accent.withValues(alpha: 0.45)),
              ),
              onPressed: () => controller.setChapterFilter(ch),
              child: Text('$ch'),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    ThemeData theme,
    BibleSearchState state,
  ) {
    final parsedRef = state.parsedReference;
    final hits = state.results;

    if (parsedRef == null && hits.isEmpty) {
      return Center(
        child: Text(
          'No results for "${state.query.trim()}"',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (parsedRef != null) ...[
          Builder(
            builder: (context) {
              final refPalette =
                  TestamentPalette.forBookId(context, parsedRef.bookId);
              return Card(
                color: refPalette.container,
                child: ListTile(
                  leading: Icon(
                    Icons.menu_book,
                    color: refPalette.onContainer,
                  ),
                  title: Text(
                    'Go to ${parsedRef.displayLabel}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: refPalette.onContainer,
                    ),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward,
                    color: refPalette.onContainer,
                  ),
                  onTap: () => _jumpToAnchor(parsedRef),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        if (hits.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${hits.length}${hits.length == 100 ? '+' : ''} results',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final hit in hits)
          Builder(
            builder: (context) {
              final hitPalette =
                  TestamentPalette.forBookId(context, hit.bookId);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    '${hit.bookName} ${hit.chapter}:${hit.verse}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hitPalette.accent,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      hit.text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  onTap: () => _jumpToAnchor(hit.toAnchor()),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildBookBrowser(
    BuildContext context,
    BibleSearchController controller,
  ) {
    final books = controller.getBooks(
      testament: _browseTestament,
      alphabetical: _alphabeticalBooks,
    );

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final book = books[index];
        final palette = TestamentPalette.forTestamentCode(
          context,
          book.testament,
        );
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: palette.container,
              child: Text(
                '${book.id}',
                style: TextStyle(
                  fontSize: 12,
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
            subtitle: Text('${book.chapterCount} ch.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final anchor = await ScripturePickerSheet.show(
                context,
                initialBookId: book.id,
                initialStep: ScripturePickerStep.chapter,
                title: book.name,
              );
              if (anchor != null) {
                await _jumpToAnchor(anchor);
              }
            },
          ),
        );
      },
    );
  }
}
