import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../notes/note_editor_screen.dart';
import '../search/scripture_picker_sheet.dart';
import 'bible_reader_controller.dart';

class BibleReaderScreen extends ConsumerStatefulWidget {
  const BibleReaderScreen({super.key});

  @override
  ConsumerState<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends ConsumerState<BibleReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  int _lastScrolledToken = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToHighlightedVerse(BibleReaderState readerState) {
    final targetVerse = readerState.highlightedVerseStart;
    if (targetVerse == null ||
        targetVerse <= 0 ||
        readerState.highlightToken == _lastScrolledToken) {
      return;
    }

    _lastScrolledToken = readerState.highlightToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final key = _verseKeys[targetVerse];
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          alignment: 0.18,
        );
      }
    });
  }

  Future<void> _openBookPicker(BibleReaderController controller) async {
    final selected = await ScripturePickerSheet.show(
      context,
      initialStep: ScripturePickerStep.book,
      title: 'Select Book',
    );
    if (selected != null) {
      await controller.openAnchor(selected);
    }
  }

  Future<void> _openChapterPicker(
    BibleReaderController controller,
    BibleReaderState readerState,
  ) async {
    final selected = await ScripturePickerSheet.show(
      context,
      initialBookId: readerState.book.id,
      initialChapter: readerState.chapter,
      initialStep: ScripturePickerStep.chapter,
      title: '${readerState.book.name} — Chapters',
    );
    if (selected != null) {
      await controller.openAnchor(selected);
    }
  }

  void _openNoteEditor({
    NoteWithAnchors? existingNote,
    List<VerseAnchor> initialAnchors = const [],
    String? linkedBookmarkId,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen(
          existingNote: existingNote,
          initialAnchors: initialAnchors,
          linkedBookmarkId: linkedBookmarkId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readerState = ref.watch(bibleReaderControllerProvider);
    final settings = ref.watch(readerSettingsProvider);
    final controller = ref.read(bibleReaderControllerProvider.notifier);
    final theme = Theme.of(context);
    final testamentPalette = TestamentPalette.forTestamentCode(
      context,
      readerState.book.testament,
    );

    final chapterKey = (
      bookId: readerState.book.id,
      chapter: readerState.chapter,
    );
    final chapterBookmarks =
        ref.watch(chapterBookmarksProvider(chapterKey)).valueOrNull ?? const [];
    final bookmarkedVerses = <int, VerseBookmark>{
      for (final b in chapterBookmarks) b.verseStart: b,
    };
    final linkedNotesByVerse =
        ref.watch(chapterLinkedNotesProvider(chapterKey)).valueOrNull ??
            const <int, List<NoteWithAnchors>>{};
    final allBookmarks =
        ref.watch(allBookmarksWithNotesProvider).valueOrNull ?? const [];

    _scheduleScrollToHighlightedVerse(readerState);

    final validVerseNumbers = readerState.verses.map((v) => v.verse).toSet();
    _verseKeys.removeWhere((k, _) => !validVerseNumbers.contains(k));
    for (final v in readerState.verses) {
      _verseKeys.putIfAbsent(v.verse, () => GlobalKey());
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InkWell(
                key: const ValueKey('reader_book_button'),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                  right: Radius.circular(6),
                ),
                onTap: () => _openBookPicker(controller),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: testamentPalette.container,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(20),
                      right: Radius.circular(6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          readerState.book.name,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: testamentPalette.onContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: testamentPalette.onContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              key: const ValueKey('reader_chapter_button'),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(6),
                right: Radius.circular(20),
              ),
              onTap: () => _openChapterPicker(controller, readerState),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: testamentPalette.container.withValues(alpha: 0.78),
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(6),
                    right: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ch. ${readerState.chapter}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: testamentPalette.onContainer,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: testamentPalette.onContainer,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Bookmarks',
            icon: Badge(
              isLabelVisible: allBookmarks.isNotEmpty,
              label: Text('${allBookmarks.length}'),
              child: const Icon(Icons.bookmarks_outlined),
            ),
            onPressed: () => _showBookmarksSheet(context, controller),
          ),
          IconButton(
            tooltip: 'Search Bible',
            icon: const Icon(Icons.search),
            onPressed: () => context.go('/search'),
          ),
          IconButton(
            tooltip: 'Reader Display Settings',
            icon: const Icon(Icons.text_fields),
            onPressed: () => _showDisplaySettings(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (readerState.highlightedVerseStart != null)
            Material(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.bookmark,
                      size: 16,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _highlightBannerText(readerState),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: controller.clearHighlight,
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey('${readerState.book.id}_${readerState.chapter}'),
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          '${readerState.book.name} ${readerState.chapter}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: readerState.book.testament == 'NT'
                                ? testamentPalette.accent
                                : null,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: testamentPalette.container,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          readerState.book.testament == 'NT'
                              ? 'New Testament'
                              : 'Old Testament',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: testamentPalette.onContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (final verse in readerState.verses)
                    _VerseTile(
                      key: _verseKeys[verse.verse],
                      verse: verse,
                      fontSize: settings.fontSize,
                      highlighted: readerState.isVerseHighlighted(verse.verse),
                      accentColor: testamentPalette.accent,
                      bookmark: bookmarkedVerses[verse.verse],
                      linkedNotes: linkedNotesByVerse[verse.verse] ?? const [],
                      onTap: () => _showVerseActions(
                        context,
                        readerState.book,
                        verse,
                        chapterVerses: readerState.verses,
                        bookmark: bookmarkedVerses[verse.verse],
                        linkedNotes:
                            linkedNotesByVerse[verse.verse] ?? const [],
                      ),
                      onOpenNote: (note) => _openNoteEditor(existingNote: note),
                    ),
                ],
              ),
            ),
          ),
          _ChapterFooterBar(
            state: readerState,
            onChapterTap: () => _openChapterPicker(controller, readerState),
            onPrevious: () async {
              await controller.previousChapter();
              if (_scrollController.hasClients) {
                _scrollController.jumpTo(0);
              }
            },
            onNext: () async {
              await controller.nextChapter();
              if (_scrollController.hasClients) {
                _scrollController.jumpTo(0);
              }
            },
          ),
        ],
      ),
    );
  }

  String _highlightBannerText(BibleReaderState state) {
    final start = state.highlightedVerseStart!;
    final end = state.highlightedVerseEnd;
    if (end != null && end > start) {
      return 'Highlighted ${state.book.name} ${state.chapter}:$start-$end';
    }
    return 'Highlighted ${state.book.name} ${state.chapter}:$start';
  }

  void _showVerseActions(
    BuildContext context,
    BibleBook book,
    BibleVerse verse, {
    required List<BibleVerse> chapterVerses,
    VerseBookmark? bookmark,
    List<NoteWithAnchors> linkedNotes = const [],
  }) {
    final db = ref.read(appDatabaseProvider);
    final palette = TestamentPalette.forTestamentCode(context, book.testament);
    final maxVerse =
        chapterVerses.isNotEmpty ? chapterVerses.last.verse : verse.verse;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        var currentBookmark = bookmark;
        var rangeEnd = verse.verse;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final currentAnchor = VerseAnchor(
              bookId: book.id,
              bookName: book.name,
              chapter: verse.chapter,
              verseStart: verse.verse,
              verseEnd: rangeEnd > verse.verse ? rangeEnd : null,
            );
            final selectedVerses = chapterVerses
                .where((v) => v.verse >= verse.verse && v.verse <= rangeEnd)
                .toList(growable: false);
            final previewText = selectedVerses.length <= 1
                ? verse.text
                : selectedVerses
                    .map((v) => '${v.verse} ${v.text}')
                    .join(' ');

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            currentAnchor.displayLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: currentBookmark != null
                              ? 'Remove Bookmark'
                              : 'Bookmark Verse',
                          icon: Icon(
                            currentBookmark != null
                                ? Icons.bookmark
                                : Icons.bookmark_add_outlined,
                            color: palette.accent,
                          ),
                          onPressed: () async {
                            if (currentBookmark != null) {
                              await db.removeBookmark(currentBookmark!.id);
                              setSheetState(() => currentBookmark = null);
                            } else {
                              final saved = await db.upsertBookmark(
                                anchor: currentAnchor,
                                noteId: linkedNotes.isNotEmpty
                                    ? linkedNotes.first.note.id
                                    : null,
                              );
                              setSheetState(() => currentBookmark = saved);
                            }
                          },
                        ),
                      ],
                    ),
                    if (verse.verse < maxVerse) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'Connected verses:',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            key: const ValueKey('reader_range_minus'),
                            visualDensity: VisualDensity.compact,
                            iconSize: 16,
                            tooltip: 'Remove last verse from range',
                            onPressed: rangeEnd > verse.verse
                                ? () => setSheetState(() => rangeEnd--)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              rangeEnd > verse.verse
                                  ? 'v.${verse.verse}–$rangeEnd'
                                  : 'v.${verse.verse}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.accent,
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            key: const ValueKey('reader_range_plus'),
                            visualDensity: VisualDensity.compact,
                            iconSize: 16,
                            tooltip: 'Include next verse in range',
                            onPressed: rangeEnd < maxVerse
                                ? () => setSheetState(() => rangeEnd++)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160),
                      child: SingleChildScrollView(
                        child: Text(
                          previewText,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    if (linkedNotes.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Linked Study Notes',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final note in linkedNotes)
                            ActionChip(
                              avatar: const Icon(
                                Icons.sticky_note_2_outlined,
                                size: 16,
                              ),
                              label: Text(
                                note.note.title.trim().isEmpty
                                    ? 'Untitled Draft'
                                    : note.note.title,
                              ),
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                _openNoteEditor(existingNote: note);
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          icon: const Icon(Icons.note_add_outlined),
                          label: const Text('Add Note'),
                          onPressed: () async {
                            final bm = currentBookmark ??
                                await db.upsertBookmark(anchor: currentAnchor);
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            if (mounted) {
                              _openNoteEditor(
                                initialAnchors: [currentAnchor],
                                linkedBookmarkId: bm.id,
                              );
                            }
                          },
                        ),
                        FilledButton.tonalIcon(
                          icon: Icon(
                            currentBookmark != null
                                ? Icons.bookmark_remove_outlined
                                : Icons.bookmark_add_outlined,
                          ),
                          label: Text(
                            currentBookmark != null
                                ? 'Bookmarked'
                                : 'Bookmark',
                          ),
                          onPressed: () async {
                            if (currentBookmark != null) {
                              await db.removeBookmark(currentBookmark!.id);
                              setSheetState(() => currentBookmark = null);
                            } else {
                              final saved = await db.upsertBookmark(
                                anchor: currentAnchor,
                                noteId: linkedNotes.isNotEmpty
                                    ? linkedNotes.first.note.id
                                    : null,
                              );
                              setSheetState(() => currentBookmark = saved);
                            }
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy_outlined),
                          label: const Text('Copy Verse'),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text:
                                    '${currentAnchor.displayLabel} (KJV) — $previewText',
                              ),
                            );
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Copied ${currentAnchor.displayLabel}',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showBookmarksSheet(
    BuildContext context,
    BibleReaderController controller,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        return FractionallySizedBox(
          heightFactor: 0.78,
          child: Consumer(
            builder: (ctx, ref, _) {
              final theme = Theme.of(ctx);
              final bookmarksAsync = ref.watch(allBookmarksWithNotesProvider);
              final kjvDb = ref.read(kjvDatabaseProvider);
              final appDb = ref.read(appDatabaseProvider);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.bookmarks_outlined),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Bookmarked Verses & Notes',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: bookmarksAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) =>
                          Center(child: Text('Error loading bookmarks: $e')),
                      data: (items) {
                        if (items.isEmpty) {
                          return Center(
                            child: Text(
                              'No bookmarks yet',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final bm = item.bookmark;
                            final anchor = item.anchor;
                            final palette = TestamentPalette.forBookId(
                              context,
                              bm.bookId,
                            );
                            final verses = kjvDb.getChapterVerses(
                              bm.bookId,
                              bm.chapter,
                            );
                            String? snippet;
                            for (final v in verses) {
                              if (v.verse == bm.verseStart) {
                                snippet = v.text;
                                break;
                              }
                            }

                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            onTap: () async {
                                              Navigator.of(sheetCtx).pop();
                                              await controller
                                                  .openAnchor(anchor);
                                            },
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.bookmark,
                                                  size: 18,
                                                  color: palette.accent,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  anchor.displayLabel,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    color: palette.accent,
                                                    fontWeight: FontWeight.w700,
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Remove Bookmark',
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              appDb.removeBookmark(bm.id),
                                        ),
                                      ],
                                    ),
                                    if (snippet != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        snippet,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        for (final note in item.linkedNotes)
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.sticky_note_2_outlined,
                                              size: 15,
                                            ),
                                            label: Text(
                                              'Note: ${note.note.title.trim().isEmpty ? 'Untitled Draft' : note.note.title}',
                                            ),
                                            onPressed: () {
                                              Navigator.of(sheetCtx).pop();
                                              _openNoteEditor(
                                                existingNote: note,
                                              );
                                            },
                                          ),
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.add_comment_outlined,
                                            size: 15,
                                          ),
                                          label: const Text('Add Linked Note'),
                                          onPressed: () {
                                            Navigator.of(sheetCtx).pop();
                                            _openNoteEditor(
                                              initialAnchors: [anchor],
                                              linkedBookmarkId: bm.id,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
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
            },
          ),
        );
      },
    );
  }

  void _showDisplaySettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final settings = ref.watch(readerSettingsProvider);
            final notifier = ref.read(readerSettingsProvider.notifier);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reader Display',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        settings.isDarkMode
                            ? Icons.dark_mode
                            : Icons.light_mode,
                      ),
                      title: const Text('Dark Reading Theme'),
                      value: settings.isDarkMode,
                      onChanged: notifier.setDarkMode,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Font Size'),
                        Text('${settings.fontSize.round()} pt'),
                      ],
                    ),
                    Slider(
                      min: 14,
                      max: 28,
                      divisions: 14,
                      value: settings.fontSize,
                      label: '${settings.fontSize.round()} pt',
                      onChanged: notifier.setFontSize,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _VerseTile extends StatelessWidget {
  const _VerseTile({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.highlighted,
    required this.accentColor,
    required this.bookmark,
    required this.linkedNotes,
    required this.onTap,
    required this.onOpenNote,
  });

  final BibleVerse verse;
  final double fontSize;
  final bool highlighted;
  final Color accentColor;
  final VerseBookmark? bookmark;
  final List<NoteWithAnchors> linkedNotes;
  final VoidCallback onTap;
  final ValueChanged<NoteWithAnchors> onOpenNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBookmarked = bookmark != null;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: highlighted
              ? theme.colorScheme.tertiaryContainer.withValues(alpha: 0.72)
              : (isBookmarked
                  ? accentColor.withValues(alpha: 0.08)
                  : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
          border: highlighted
              ? Border.all(
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.6),
                )
              : (isBookmarked
                  ? Border.all(color: accentColor.withValues(alpha: 0.32))
                  : null),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  if (isBookmarked)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.bookmark,
                          size: 14,
                          color: accentColor,
                        ),
                      ),
                    ),
                  TextSpan(
                    text: '${verse.verse}  ',
                    style: TextStyle(
                      fontSize: (fontSize * 0.72).clamp(11.0, 18.0),
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  TextSpan(
                    text: verse.text,
                    style: TextStyle(
                      fontSize: fontSize,
                      height: 1.55,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (linkedNotes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final note in linkedNotes)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onOpenNote(note),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sticky_note_2_outlined,
                              size: 13,
                              color: accentColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              note.note.title.trim().isEmpty
                                  ? 'Untitled Draft'
                                  : note.note.title,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChapterFooterBar extends StatelessWidget {
  const _ChapterFooterBar({
    required this.state,
    required this.onChapterTap,
    required this.onPrevious,
    required this.onNext,
  });

  final BibleReaderState state;
  final VoidCallback onChapterTap;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: state.hasPreviousChapter ? onPrevious : null,
              icon: const Icon(Icons.chevron_left),
              label: const Text('Prev'),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onChapterTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  'Ch. ${state.chapter} / ${state.book.chapterCount}',
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: state.hasNextChapter ? onNext : null,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right),
              label: const Text('Next'),
            ),
          ],
        ),
      ),
    );
  }
}
