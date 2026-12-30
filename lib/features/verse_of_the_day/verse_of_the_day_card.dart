import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../notes/note_editor_screen.dart';
import 'verse_of_the_day_provider.dart';

String formatShortCalendarDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}

class VerseOfTheDayCard extends ConsumerWidget {
  const VerseOfTheDayCard({
    super.key,
    this.onOpenAnchor,
  });

  /// Optional override when used outside the Bible Reader tab (e.g. Plans Hub).
  final Future<void> Function(VerseAnchor anchor)? onOpenAnchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vod = ref.watch(verseOfTheDayProvider);
    final settings = ref.watch(readerSettingsProvider);
    final theme = Theme.of(context);
    final isCompact = context.isCompactPhone;
    final palette = TestamentPalette.of(
      context,
      isNewTestament: vod.isNewTestament,
    );

    final bookmarkId = AppDatabase.bookmarkIdFor(
      vod.anchor.bookId,
      vod.anchor.chapter,
      vod.anchor.verseStart,
    );
    final bookmarksAsync = ref.watch(allBookmarksWithNotesProvider);
    final isBookmarked = bookmarksAsync.valueOrNull
            ?.any((b) => b.bookmark.id == bookmarkId) ??
        false;

    if (!settings.showVerseOfTheDay) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          key: const ValueKey('vod_collapsed_pill'),
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            ref
                .read(readerSettingsProvider.notifier)
                .setShowVerseOfTheDay(true);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.wb_sunny_outlined,
                  size: 16,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Verse of the Day · ${vod.reference}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      );
    }

    Future<void> jumpToPassage() async {
      if (onOpenAnchor != null) {
        await onOpenAnchor!(vod.anchor);
      } else {
        await ref
            .read(bibleReaderControllerProvider.notifier)
            .openAnchor(vod.anchor);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        key: const ValueKey('vod_expanded_card'),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: jumpToPassage,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 12 : 16,
              12,
              isCompact ? 10 : 14,
              10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.container,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.wb_sunny_outlined,
                                  size: 13,
                                  color: palette.onContainer,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Verse of the Day',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: palette.onContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${formatShortCalendarDate(vod.date)} · ${vod.entry.theme}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      key: const ValueKey('vod_collapse_button'),
                      tooltip: 'Collapse Verse of the Day',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.keyboard_arrow_up,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        ref
                            .read(readerSettingsProvider.notifier)
                            .setShowVerseOfTheDay(false);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '“${vod.verseText}”',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: isCompact ? 14.5 : 15.5,
                    height: 1.48,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${vod.reference} · ${settings.translation.citationTag}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _VodActionButton(
                      key: const ValueKey('vod_read_button'),
                      icon: Icons.menu_book_outlined,
                      label: 'Read',
                      onTap: jumpToPassage,
                    ),
                    _VodActionButton(
                      key: const ValueKey('vod_bookmark_button'),
                      icon: isBookmarked
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      label: isBookmarked ? 'Saved' : 'Save',
                      active: isBookmarked,
                      onTap: () async {
                        final db = ref.read(appDatabaseProvider);
                        if (isBookmarked) {
                          await db.removeBookmark(bookmarkId);
                        } else {
                          await db.upsertBookmark(anchor: vod.anchor);
                        }
                      },
                    ),
                    _VodActionButton(
                      key: const ValueKey('vod_note_button'),
                      icon: Icons.edit_note_outlined,
                      label: 'Note',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NoteEditorScreen(
                              initialAnchors: [vod.anchor],
                            ),
                          ),
                        );
                      },
                    ),
                    _VodActionButton(
                      key: const ValueKey('vod_card_button'),
                      icon: Icons.style_outlined,
                      label: 'Card',
                      onTap: () => showVerseOfTheDayCardSheet(context, ref),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VodActionButton extends StatelessWidget {
  const _VodActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = active
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _VodCardStyle { alabaster, calmBlue, warmBronze, nightSlate }

Future<void> showVerseOfTheDayCardSheet(
  BuildContext context,
  WidgetRef ref, {
  Future<void> Function(VerseAnchor anchor)? onOpenAnchor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) {
      return _VerseOfTheDaySheet(
        parentContext: context,
        onOpenAnchor: onOpenAnchor,
      );
    },
  );
}

class _VerseOfTheDaySheet extends ConsumerStatefulWidget {
  const _VerseOfTheDaySheet({
    required this.parentContext,
    this.onOpenAnchor,
  });

  final BuildContext parentContext;
  final Future<void> Function(VerseAnchor anchor)? onOpenAnchor;

  @override
  ConsumerState<_VerseOfTheDaySheet> createState() =>
      _VerseOfTheDaySheetState();
}

class _VerseOfTheDaySheetState extends ConsumerState<_VerseOfTheDaySheet> {
  int _selectedDayOffset = 0;
  _VodCardStyle _style = _VodCardStyle.calmBlue;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(recentVersesOfTheDayProvider);
    final settings = ref.watch(readerSettingsProvider);
    final theme = Theme.of(context);
    final safeIdx = _selectedDayOffset.clamp(0, history.length - 1);
    final current = history[safeIdx];

    final (bg, fg, accent) = switch (_style) {
      _VodCardStyle.alabaster => (
          const Color(0xFFF9F8F5),
          const Color(0xFF1A1C1E),
          AppColors.lightSub,
        ),
      _VodCardStyle.calmBlue => (
          const Color(0xFF164A9E),
          Colors.white,
          const Color(0xFFD8B27A),
        ),
      _VodCardStyle.warmBronze => (
          const Color(0xFF5C3D14),
          const Color(0xFFFFFBF5),
          const Color(0xFFEBD1A7),
        ),
      _VodCardStyle.nightSlate => (
          const Color(0xFF181B22),
          const Color(0xFFF1F3F5),
          AppColors.darkPrimary,
        ),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: AdaptiveContent(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Verse of the Day',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, idx) {
                  final item = history[idx];
                  final selected = idx == safeIdx;
                  final label = idx == 0
                      ? 'Today'
                      : idx == 1
                          ? 'Yesterday'
                          : formatShortCalendarDate(item.date);
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _selectedDayOffset = idx),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: fg.withValues(alpha: 0.12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatShortCalendarDate(current.date).toUpperCase()} · ${current.entry.theme.toUpperCase()}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '“${current.verseText}”',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: fg,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${current.reference} (${settings.translation.citationTag})',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        'EBible',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: fg.withValues(alpha: 0.6),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final style in _VodCardStyle.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => setState(() => _style = style),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (style) {
                            _VodCardStyle.alabaster => const Color(0xFFF9F8F5),
                            _VodCardStyle.calmBlue => const Color(0xFF164A9E),
                            _VodCardStyle.warmBronze => const Color(0xFF5C3D14),
                            _VodCardStyle.nightSlate => const Color(0xFF181B22),
                          },
                          border: Border.all(
                            color: _style == style
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline,
                            width: _style == style ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 17),
                  label: const Text('Copy Verse'),
                  onPressed: () async {
                    final formatted =
                        '“${current.verseText}”\n— ${current.reference} (${settings.translation.citationTag})';
                    await Clipboard.setData(ClipboardData(text: formatted));
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(widget.parentContext).showSnackBar(
                      SnackBar(content: Text('Copied ${current.reference}')),
                    );
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.share_outlined, size: 17),
                  label: const Text('Share'),
                  onPressed: () async {
                    final formatted =
                        '“${current.verseText}”\n— ${current.reference} (${settings.translation.citationTag})';
                    await SharePlus.instance.share(ShareParams(text: formatted));
                  },
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.menu_book_outlined, size: 17),
                  label: const Text('Read Chapter'),
                  onPressed: () async {
                    Navigator.of(context).pop();
                    if (widget.onOpenAnchor != null) {
                      await widget.onOpenAnchor!(current.anchor);
                    } else {
                      await ref
                          .read(bibleReaderControllerProvider.notifier)
                          .openAnchor(current.anchor);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
