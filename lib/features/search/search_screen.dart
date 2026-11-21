import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(bibleSearchControllerProvider);
    final controller = ref.read(bibleSearchControllerProvider.notifier);
    final theme = Theme.of(context);
    final hasQuery = searchState.query.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & Browse KJV'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _textController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Word, "exact phrase", or ref (e.g. John 3:16)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: hasQuery
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _textController.clear();
                          controller.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                filled: true,
              ),
              onChanged: controller.updateQuery,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Exact phrase'),
                  selected: searchState.exactPhrase,
                  onSelected: controller.setExactPhrase,
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('All'),
                  selected: (hasQuery ? searchState.testament : _browseTestament) ==
                      TestamentFilter.all,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.all);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.all);
                    }
                  },
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Old Testament'),
                  selected: (hasQuery ? searchState.testament : _browseTestament) ==
                      TestamentFilter.ot,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.ot);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.ot);
                    }
                  },
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('New Testament'),
                  selected: (hasQuery ? searchState.testament : _browseTestament) ==
                      TestamentFilter.nt,
                  onSelected: (_) {
                    if (hasQuery) {
                      controller.setTestamentFilter(TestamentFilter.nt);
                    } else {
                      setState(() => _browseTestament = TestamentFilter.nt);
                    }
                  },
                ),
                if (!hasQuery) ...[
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
                ? _buildSearchResults(theme, searchState)
                : _buildBookBrowser(controller),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(ThemeData theme, BibleSearchState state) {
    final parsedRef = state.parsedReference;
    final hits = state.results;

    if (parsedRef == null && hits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No KJV verses matched "${state.query.trim()}".\nTry an exact word, quoted phrase ("in the beginning"), or reference (John 3:16).',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (parsedRef != null) ...[
          Card(
            color: theme.colorScheme.primaryContainer,
            child: ListTile(
              leading: Icon(
                Icons.menu_book,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              title: Text(
                'Go to ${parsedRef.displayLabel}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              subtitle: Text(
                'Direct reference match • Tap to open in Reader',
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              trailing: Icon(
                Icons.arrow_forward,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              onTap: () => _jumpToAnchor(parsedRef),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (hits.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${hits.length}${hits.length == 100 ? '+' : ''} text matches (${state.elapsedMs} ms offline FTS5)',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final hit in hits)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                '${hit.bookName} ${hit.chapter}:${hit.verse}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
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
          ),
      ],
    );
  }

  Widget _buildBookBrowser(BibleSearchController controller) {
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
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 16,
              child: Text(
                '${book.id}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            title: Text(book.name),
            subtitle: Text(
              '${book.testament} • ${book.chapterCount} chapters • ${book.verseCount} verses',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final anchor = await ScripturePickerSheet.show(
                context,
                initialBookId: book.id,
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
