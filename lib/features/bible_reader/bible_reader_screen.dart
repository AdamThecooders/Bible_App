import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/bible_translation.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../auth/auth_providers.dart';
import '../notes/note_editor_screen.dart';
import '../notes/sync/sync_service.dart';
import '../reading_plans/reading_plans_provider.dart';
import '../search/scripture_picker_sheet.dart';
import '../verse_of_the_day/verse_of_the_day_card.dart';
import 'bible_reader_controller.dart';

class BibleReaderScreen extends ConsumerStatefulWidget {
  const BibleReaderScreen({super.key});

  @override
  ConsumerState<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends ConsumerState<BibleReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  final Set<int> _selectedVerses = <int>{};
  String _selectionChapterKey = '';
  int _lastScrolledToken = -1;

  bool get _isSelectionMode => _selectedVerses.isNotEmpty;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _syncSelectionBarVisibility() {
    ref.read(readerSelectionActiveProvider.notifier).state =
        _selectedVerses.isNotEmpty;
  }

  void _clearSelection() {
    if (_selectedVerses.isEmpty) return;
    setState(_selectedVerses.clear);
    _syncSelectionBarVisibility();
  }

  void _startVerseSelection(Iterable<int> verses) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() {
      _selectedVerses.addAll(verses);
    });
    _syncSelectionBarVisibility();
  }

  void _toggleVerseSelection(int verseNumber) {
    setState(() {
      if (!_selectedVerses.add(verseNumber)) {
        _selectedVerses.remove(verseNumber);
      }
    });
    _syncSelectionBarVisibility();
  }

  Future<void> _copyAnchorsAsLink(List<VerseAnchor> anchors) async {
    if (anchors.isEmpty) return;
    final linkText = VerseAnchor.formatAsLinkText(anchors);
    await Clipboard.setData(ClipboardData(text: linkText));
    _clearSelection();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied link: $linkText')),
    );
  }

  Future<void> _copySelectedVersesText(
    BibleReaderState readerState,
    List<VerseAnchor> anchors,
    Set<int> selectedVerses,
  ) async {
    if (anchors.isEmpty) return;
    final sortedNums = selectedVerses.toList()..sort();
    final verseMap = {for (final v in readerState.verses) v.verse: v.text};
    final body = sortedNums.length == 1
        ? (verseMap[sortedNums.first] ?? '')
        : sortedNums
            .map((vNum) => '$vNum ${verseMap[vNum] ?? ''}')
            .join(' ');
    final label = VerseAnchor.formatAsLinkText(anchors);
    final tag = ref.read(readerSettingsProvider).translation.citationTag;
    await Clipboard.setData(ClipboardData(text: '$label ($tag) — $body'));
    _clearSelection();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied $label')),
    );
  }

  Future<void> _showLinkToNoteSheet(
    BuildContext context,
    List<VerseAnchor> anchors,
  ) async {
    if (anchors.isEmpty) return;
    final linkLabel = VerseAnchor.formatAsLinkText(anchors);
    final appDb = ref.read(appDatabaseProvider);
    final currentUserId = ref.read(authSessionProvider)?.userId;
    final notesList = await appDb.getAllActiveNotes(ownerId: currentUserId);
    if (!context.mounted) return;

    final chosen = await showModalBottomSheet<NoteWithAnchors?>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        var searchQuery = '';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final q = searchQuery.trim().toLowerCase();
            final filtered = q.isEmpty
                ? notesList
                : notesList
                    .where(
                      (item) =>
                          item.note.title.toLowerCase().contains(q) ||
                          item.note.body.toLowerCase().contains(q) ||
                          item.note.category.toLowerCase().contains(q),
                    )
                    .toList(growable: false);

            return FractionallySizedBox(
              heightFactor: 0.72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_link,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Link to Note',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                linkLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                  ),
                  if (notesList.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search notes',
                          prefixIcon: Icon(Icons.search, size: 19),
                          isDense: true,
                        ),
                        onChanged: (v) => setSheetState(() => searchQuery = v),
                      ),
                    ),
                  const Divider(height: 1),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    notesList.isEmpty
                                        ? 'No existing notes yet'
                                        : 'No matching notes',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    icon: const Icon(Icons.note_add_outlined),
                                    label: const Text('Create New Note'),
                                    onPressed: () {
                                      Navigator.of(sheetCtx).pop();
                                      _clearSelection();
                                      _openNoteEditor(initialAnchors: anchors);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 4),
                            itemBuilder: (_, index) {
                              final item = filtered[index];
                              final title = item.note.title.trim().isEmpty
                                  ? 'Untitled Draft'
                                  : item.note.title;
                              return Card(
                                child: ListTile(
                                  key: ValueKey('link_note_item_${item.note.id}'),
                                  leading: Icon(
                                    Icons.sticky_note_2_outlined,
                                    color: theme.colorScheme.primary,
                                  ),
                                  title: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    item.note.body.isEmpty
                                        ? item.note.category
                                        : '${item.note.category} • ${item.note.body}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: const Icon(Icons.add_link),
                                  onTap: () => Navigator.of(sheetCtx).pop(item),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (chosen == null || !mounted) return;
    final ownerId = ref.read(authSessionProvider)?.userId;
    final updated = await appDb.appendAnchorsToNote(
      noteId: chosen.note.id,
      newAnchors: anchors,
      ownerId: ownerId,
    );
    _clearSelection();
    // Auto-upload in background if signed in & online.
    ref.read(syncServiceProvider.notifier).scheduleSync();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(this.context);
    final noteTitle = chosen.note.title.trim().isEmpty
        ? 'Untitled Draft'
        : chosen.note.title;
    messenger.showSnackBar(
      SnackBar(
        content: Text('Linked $linkLabel to $noteTitle'),
        action: updated != null
            ? SnackBarAction(
                label: 'Open',
                onPressed: () => _openNoteEditor(existingNote: updated),
              )
            : null,
      ),
    );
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
    final currentChapterKey = '${readerState.book.id}_${readerState.chapter}';
    if (_selectionChapterKey != currentChapterKey) {
      _selectionChapterKey = currentChapterKey;
      if (_selectedVerses.isNotEmpty) {
        _selectedVerses.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncSelectionBarVisibility();
        });
      }
    }
    _verseKeys.removeWhere((k, _) => !validVerseNumbers.contains(k));
    for (final v in readerState.verses) {
      _verseKeys.putIfAbsent(v.verse, () => GlobalKey());
    }

    final isCompact = context.isCompactPhone;
    final scaledFontSize = context.scaledReaderFontSize(settings.fontSize);
    final horizPad = context.readerHorizontalPadding;
    final inSelectionMode = _isSelectionMode;
    final selectedAnchors = inSelectionMode
        ? VerseAnchor.collapseVersesToAnchors(
            book: readerState.book,
            chapter: readerState.chapter,
            verseNumbers: _selectedVerses,
          )
        : const <VerseAnchor>[];
    final selectedLinkPreview = VerseAnchor.formatAsLinkText(selectedAnchors);
    final allVersesSelected = inSelectionMode &&
        validVerseNumbers.isNotEmpty &&
        _selectedVerses.length == validVerseNumbers.length;

    return PopScope(
      canPop: !inSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && inSelectionMode) {
          _clearSelection();
        }
      },
      child: Scaffold(
      appBar: inSelectionMode
          ? AppBar(
              key: const ValueKey('reader_selection_appbar'),
              leading: IconButton(
                key: const ValueKey('reader_selection_close'),
                tooltip: 'Cancel Selection',
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedVerses.length} selected',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (selectedLinkPreview.isNotEmpty)
                    Text(
                      selectedLinkPreview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              actions: [
                IconButton(
                  key: const ValueKey('reader_selection_select_all'),
                  tooltip: allVersesSelected ? 'Deselect All' : 'Select All',
                  icon: Icon(
                    allVersesSelected
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                    color: allVersesSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                  onPressed: () {
                    setState(() {
                      if (allVersesSelected) {
                        _selectedVerses.clear();
                      } else {
                        _selectedVerses
                          ..clear()
                          ..addAll(validVerseNumbers);
                      }
                    });
                    _syncSelectionBarVisibility();
                  },
                ),
                const SizedBox(width: 4),
              ],
            )
          : AppBar(
        titleSpacing: isCompact ? 6 : 12,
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
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 7 : 12,
                    vertical: 6,
                  ),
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
                          maxLines: 1,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: isCompact ? 13 : null,
                            fontWeight: FontWeight.w700,
                            color: testamentPalette.onContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: isCompact ? 15 : 18,
                        color: testamentPalette.onContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 3),
            InkWell(
              key: const ValueKey('reader_chapter_button'),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(6),
                right: Radius.circular(20),
              ),
              onTap: () => _openChapterPicker(controller, readerState),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 6 : 10,
                  vertical: 6,
                ),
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
                      isCompact
                          ? '${readerState.chapter}'
                          : 'Ch. ${readerState.chapter}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: isCompact ? 13 : null,
                        fontWeight: FontWeight.w700,
                        color: testamentPalette.onContainer,
                      ),
                    ),
                    const SizedBox(width: 1),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: isCompact ? 15 : 18,
                      color: testamentPalette.onContainer,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              key: const ValueKey('reader_translation_toggle'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                ref
                    .read(readerSettingsProvider.notifier)
                    .setTranslation(settings.translation.next);
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 6 : 8,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  settings.translation.shortLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const ValueKey('reader_plans_button'),
            tooltip: 'Reading Plans',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: BoxConstraints(
              minWidth: isCompact ? 28 : 36,
              minHeight: 36,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            icon: const Icon(Icons.calendar_today_outlined, size: 19),
            onPressed: () => context.push('/plans'),
          ),
          IconButton(
            tooltip: 'Bookmarks',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: BoxConstraints(
              minWidth: isCompact ? 28 : 36,
              minHeight: 36,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            icon: Badge(
              isLabelVisible: allBookmarks.isNotEmpty,
              label: Text('${allBookmarks.length}'),
              child: const Icon(Icons.bookmarks_outlined, size: 20),
            ),
            onPressed: () => _showBookmarksSheet(context, controller),
          ),
          if (!isCompact)
            IconButton(
              tooltip: 'Search Bible',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              icon: const Icon(Icons.search, size: 20),
              onPressed: () => context.go('/search'),
            ),
          IconButton(
            tooltip: 'Reader Display Settings',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: BoxConstraints(
              minWidth: isCompact ? 28 : 36,
              minHeight: 36,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            icon: const Icon(Icons.text_fields, size: 20),
            onPressed: () => _showDisplaySettings(context),
          ),
          const SizedBox(width: 2),
        ],
      ),
      bottomNavigationBar: inSelectionMode
          ? _VerseSelectionBottomBar(
              onAddNote: () {
                final anchors = List<VerseAnchor>.from(selectedAnchors);
                _clearSelection();
                _openNoteEditor(initialAnchors: anchors);
              },
              onLinkToNote: () => _showLinkToNoteSheet(context, selectedAnchors),
              onCopyLink: () => _copyAnchorsAsLink(selectedAnchors),
              onCopyText: () => _copySelectedVersesText(
                readerState,
                selectedAnchors,
                Set<int>.from(_selectedVerses),
              ),
            )
          : null,
      body: Column(
        children: [
          if (ref.watch(activePlanReadingContextProvider) != null)
            _PlanSessionBanner(),
          if (readerState.highlightedVerseStart != null)
            Material(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizPad,
                  vertical: 6,
                ),
                child: AdaptiveContent(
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
            ),
          Expanded(
            child: Stack(
              children: [
                AdaptiveContent(
                  child: SingleChildScrollView(
                    key: ValueKey(
                      '${settings.translation.code}_${readerState.book.id}_${readerState.chapter}',
                    ),
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(horizPad, 12, horizPad, 68),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const VerseOfTheDayCard(),
                        const _ActivePlanQuickStrip(),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${readerState.book.name} ${readerState.chapter}',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontSize: isCompact ? 20 : null,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: readerState.book.testament == 'NT'
                                    ? testamentPalette.accent
                                    : null,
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
                        const SizedBox(height: 12),
                        for (final verse in readerState.verses)
                          _VerseTile(
                            key: _verseKeys[verse.verse],
                            verse: verse,
                            fontSize: scaledFontSize,
                            highlighted:
                                readerState.isVerseHighlighted(verse.verse),
                            isSelectionMode: inSelectionMode,
                            isSelected: _selectedVerses.contains(verse.verse),
                            accentColor: testamentPalette.accent,
                            bookmark: bookmarkedVerses[verse.verse],
                            linkedNotes:
                                linkedNotesByVerse[verse.verse] ?? const [],
                            onTap: () {
                              if (inSelectionMode) {
                                _toggleVerseSelection(verse.verse);
                                return;
                              }
                              _showVerseActions(
                                context,
                                readerState.book,
                                verse,
                                chapterVerses: readerState.verses,
                                bookmark: bookmarkedVerses[verse.verse],
                                linkedNotes:
                                    linkedNotesByVerse[verse.verse] ?? const [],
                              );
                            },
                            onLongPress: () {
                              if (inSelectionMode) {
                                _toggleVerseSelection(verse.verse);
                              } else {
                                _startVerseSelection([verse.verse]);
                              }
                            },
                            onOpenNote: (note) {
                              if (inSelectionMode) {
                                _toggleVerseSelection(verse.verse);
                                return;
                              }
                              _openNoteEditor(existingNote: note);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                if (!inSelectionMode)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Center(
                      child: _ChapterFooterBar(
                        state: readerState,
                        onChapterTap: () =>
                            _openChapterPicker(controller, readerState),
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
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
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
                          key: const ValueKey('verse_sheet_multi_select'),
                          tooltip: 'Select multiple verses',
                          icon: Icon(
                            Icons.checklist_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          onPressed: () {
                            final range = [
                              for (var v = verse.verse; v <= rangeEnd; v++) v,
                            ];
                            Navigator.of(sheetCtx).pop();
                            _startVerseSelection(range);
                          },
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
                          key: const ValueKey('verse_sheet_link_note'),
                          icon: const Icon(Icons.add_link),
                          label: const Text('Link to Note'),
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            if (mounted) {
                              _showLinkToNoteSheet(context, [currentAnchor]);
                            }
                          },
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('verse_sheet_copy_link'),
                          icon: const Icon(Icons.link),
                          label: const Text('Copy Link'),
                          onPressed: () async {
                            Navigator.of(sheetCtx).pop();
                            await _copyAnchorsAsLink([currentAnchor]);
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
                                    '${currentAnchor.displayLabel} (${ref.read(readerSettingsProvider).translation.citationTag}) — $previewText',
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
              final kjvDb = ref.watch(activeBibleDatabaseProvider);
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
                    Text(
                      'Bible Version',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<BibleTranslation>(
                        key: const ValueKey('display_translation_selector'),
                        segments: const [
                          ButtonSegment<BibleTranslation>(
                            value: BibleTranslation.kjv,
                            label: Text('KJV (English)'),
                          ),
                          ButtonSegment<BibleTranslation>(
                            value: BibleTranslation.tagalog,
                            label: Text('Tagalog'),
                          ),
                        ],
                        selected: {settings.translation},
                        onSelectionChanged: (selection) {
                          if (selection.isNotEmpty) {
                            notifier.setTranslation(selection.first);
                          }
                        },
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
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.wb_sunny_outlined),
                      title: const Text('Show Verse of the Day'),
                      value: settings.showVerseOfTheDay,
                      onChanged: notifier.setShowVerseOfTheDay,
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
    required this.isSelectionMode,
    required this.isSelected,
    required this.accentColor,
    required this.bookmark,
    required this.linkedNotes,
    required this.onTap,
    required this.onLongPress,
    required this.onOpenNote,
  });

  final BibleVerse verse;
  final double fontSize;
  final bool highlighted;
  final bool isSelectionMode;
  final bool isSelected;
  final Color accentColor;
  final VerseBookmark? bookmark;
  final List<NoteWithAnchors> linkedNotes;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<NoteWithAnchors> onOpenNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBookmarked = bookmark != null;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.72)
              : (highlighted
                  ? theme.colorScheme.tertiaryContainer.withValues(alpha: 0.72)
                  : (isBookmarked
                      ? accentColor.withValues(alpha: 0.08)
                      : Colors.transparent)),
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.75),
                  width: 1.2,
                )
              : (highlighted
                  ? Border.all(
                      color: theme.colorScheme.tertiary.withValues(alpha: 0.6),
                    )
                  : (isBookmarked
                      ? Border.all(color: accentColor.withValues(alpha: 0.32))
                      : null)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(top: 3, right: 8),
                child: Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 19,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
              ),
            Expanded(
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
          ],
        ),
      ),
    );
  }
}

class _VerseSelectionBottomBar extends StatelessWidget {
  const _VerseSelectionBottomBar({
    required this.onAddNote,
    required this.onLinkToNote,
    required this.onCopyLink,
    required this.onCopyText,
  });

  final VoidCallback onAddNote;
  final VoidCallback onLinkToNote;
  final VoidCallback onCopyLink;
  final VoidCallback onCopyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const ValueKey('reader_selection_bottom_bar'),
      color: theme.colorScheme.surfaceContainerLowest,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          top: false,
          child: AdaptiveContent(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _VerseBarAction(
                      key: const ValueKey('reader_multi_add_note'),
                      icon: Icons.note_add_outlined,
                      label: 'Add Note',
                      onTap: onAddNote,
                    ),
                  ),
                  Expanded(
                    child: _VerseBarAction(
                      key: const ValueKey('reader_multi_link_note'),
                      icon: Icons.add_link,
                      label: 'Link Note',
                      onTap: onLinkToNote,
                    ),
                  ),
                  Expanded(
                    child: _VerseBarAction(
                      key: const ValueKey('reader_multi_copy_link'),
                      icon: Icons.link,
                      label: 'Copy Link',
                      onTap: onCopyLink,
                    ),
                  ),
                  Expanded(
                    child: _VerseBarAction(
                      key: const ValueKey('reader_multi_copy_text'),
                      icon: Icons.copy_outlined,
                      label: 'Copy Text',
                      onTap: onCopyText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseBarAction extends StatelessWidget {
  const _VerseBarAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: theme.colorScheme.primary),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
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
    final enabledColor = theme.colorScheme.onSurface;
    final disabledColor =
        theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35);

    final maxCapsuleWidth = (MediaQuery.sizeOf(context).width - 24).clamp(
      180.0,
      420.0,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxCapsuleWidth),
      child: Material(
        key: const ValueKey('reader_chapter_capsule'),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        color: theme.colorScheme.surfaceContainerLowest.withValues(alpha: 0.96),
        shape: StadiumBorder(
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
          InkWell(
            key: const ValueKey('reader_prev_chapter'),
            onTap: state.hasPreviousChapter ? onPrevious : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chevron_left,
                    size: 18,
                    color: state.hasPreviousChapter
                        ? enabledColor
                        : disabledColor,
                  ),
                  Text(
                    'Prev',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: state.hasPreviousChapter
                          ? enabledColor
                          : disabledColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 18,
            color: theme.colorScheme.outlineVariant,
          ),
          InkWell(
            key: const ValueKey('reader_footer_chapter'),
            onTap: onChapterTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              child: Text(
                '${state.chapter} / ${state.book.chapterCount}',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: 18,
            color: theme.colorScheme.outlineVariant,
          ),
          InkWell(
            key: const ValueKey('reader_next_chapter'),
            onTap: state.hasNextChapter ? onNext : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Next',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color:
                          state.hasNextChapter ? enabledColor : disabledColor,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: state.hasNextChapter ? enabledColor : disabledColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _PlanSessionBanner extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(activePlanReadingContextProvider);
    if (ctx == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final horizPad = context.readerHorizontalPadding;
    final progress = ref.watch(planProgressByIdProvider(ctx.planId));
    final isDone = progress?.completedDays.contains(ctx.dayNumber) ?? false;

    return Material(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizPad, vertical: 6),
        child: AdaptiveContent(
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => context.push('/plans/${ctx.planId}'),
                  child: Text(
                    '${ctx.planTitle} · Day ${ctx.dayNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                key: const ValueKey('plan_banner_toggle_done'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                ),
                icon: Icon(
                  isDone ? Icons.check_circle : Icons.check_circle_outline,
                  size: 16,
                ),
                label: Text(isDone ? 'Done' : 'Complete'),
                onPressed: () async {
                  await ref.read(appDatabaseProvider).toggleDayCompletion(
                        enrollmentId: ctx.enrollmentId,
                        dayNumber: ctx.dayNumber,
                      );
                },
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                color: theme.colorScheme.onPrimaryContainer,
                icon: const Icon(Icons.close),
                onPressed: () {
                  ref.read(activePlanReadingContextProvider.notifier).state =
                      null;
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivePlanQuickStrip extends ConsumerWidget {
  const _ActivePlanQuickStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(activePlanProgressProvider);
    if (progress == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final dayNum = progress.nextIncompleteDayNumber;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: const ValueKey('reader_active_plan_strip'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/plans'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                Icons.auto_stories_outlined,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  progress.isCompleted
                      ? '${progress.plan.title} · Completed'
                      : '${progress.plan.title} · Day $dayNum of ${progress.totalDays}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (progress.streakDays > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '${progress.streakDays}d',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
