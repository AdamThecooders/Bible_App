import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/kjv_database.dart';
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

  @override
  Widget build(BuildContext context) {
    final readerState = ref.watch(bibleReaderControllerProvider);
    final settings = ref.watch(readerSettingsProvider);
    final controller = ref.read(bibleReaderControllerProvider.notifier);
    final theme = Theme.of(context);

    _scheduleScrollToHighlightedVerse(readerState);

    final validVerseNumbers = readerState.verses.map((v) => v.verse).toSet();
    _verseKeys.removeWhere((k, _) => !validVerseNumbers.contains(k));
    for (final v in readerState.verses) {
      _verseKeys.putIfAbsent(v.verse, () => GlobalKey());
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            final selected = await ScripturePickerSheet.show(
              context,
              initialBookId: readerState.book.id,
              initialChapter: readerState.chapter,
              title: 'Go to Passage',
            );
            if (selected != null) {
              await controller.openAnchor(selected);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.65,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${readerState.book.name} ${readerState.chapter}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down, size: 20),
              ],
            ),
          ),
        ),
        actions: [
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
                  Text(
                    '${readerState.book.name} — Chapter ${readerState.chapter}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'King James Version (KJV)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final verse in readerState.verses)
                    _VerseTile(
                      key: _verseKeys[verse.verse],
                      verse: verse,
                      fontSize: settings.fontSize,
                      highlighted: readerState.isVerseHighlighted(verse.verse),
                      onTap: () => _showVerseActions(
                        context,
                        readerState.book,
                        verse,
                      ),
                    ),
                ],
              ),
            ),
          ),
          _ChapterFooterBar(
            state: readerState,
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
    BibleVerse verse,
  ) {
    final anchor = VerseAnchor(
      bookId: book.id,
      bookName: book.name,
      chapter: verse.chapter,
      verseStart: verse.verse,
    );

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${anchor.displayLabel} (KJV)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  verse.text,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Add Note'),
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NoteEditorScreen(
                                initialAnchors: [anchor],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Copy Verse'),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text: '${anchor.displayLabel} (KJV) — ${verse.text}',
                            ),
                          );
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Copied ${anchor.displayLabel}'),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
    required this.onTap,
  });

  final BibleVerse verse;
  final double fontSize;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: highlighted
              ? Border.all(
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.6),
                )
              : null,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${verse.verse}  ',
                style: TextStyle(
                  fontSize: (fontSize * 0.72).clamp(11.0, 18.0),
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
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
      ),
    );
  }
}

class _ChapterFooterBar extends StatelessWidget {
  const _ChapterFooterBar({
    required this.state,
    required this.onPrevious,
    required this.onNext,
  });

  final BibleReaderState state;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 2,
      color: theme.colorScheme.surface,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: state.hasPreviousChapter ? onPrevious : null,
              icon: const Icon(Icons.chevron_left),
              label: const Text('Previous'),
            ),
            Text(
              'Ch. ${state.chapter} of ${state.book.chapterCount}',
              style: theme.textTheme.labelLarge,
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
