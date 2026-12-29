import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/routing/auth_gate.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../auth/auth_providers.dart';
import '../bible_reader/bible_reader_controller.dart';
import 'note_editor_screen.dart';
import 'notes_controller.dart';
import 'sync/sync_service.dart';
import 'verse_link_text_controller.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = <String>{};

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncSelectionBarVisibility() {
    ref.read(notesSelectionActiveProvider.notifier).state =
        _selectedIds.isNotEmpty;
  }

  void _clearSelection() {
    if (_selectedIds.isEmpty) return;
    setState(_selectedIds.clear);
    _syncSelectionBarVisibility();
  }

  void _toggleSelection(String noteId) {
    setState(() {
      if (!_selectedIds.add(noteId)) {
        _selectedIds.remove(noteId);
      }
    });
    _syncSelectionBarVisibility();
  }

  void _startSelection(String noteId) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() {
      _selectedIds.add(noteId);
    });
    _syncSelectionBarVisibility();
  }

  Future<void> _openAnchorInReader(VerseAnchor anchor) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (mounted) {
      context.go('/bible');
    }
  }

  Future<void> _togglePinSelected(
    List<NoteWithAnchors> selectedNotes,
    bool shouldPin,
  ) async {
    if (selectedNotes.isEmpty) return;
    final ids = selectedNotes.map((n) => n.note.id).toList(growable: false);
    await ref.read(appDatabaseProvider).setNotesPinned(ids, shouldPin);
    ref.read(syncServiceProvider.notifier).scheduleSync(delay: Duration.zero);
    if (!mounted) return;
    _clearSelection();
    final label = ids.length == 1 ? '1 note' : '${ids.length} notes';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(shouldPin ? 'Pinned $label' : 'Unpinned $label'),
      ),
    );
  }

  Future<void> _showBulkCategorySheet(
    List<NoteWithAnchors> selectedNotes,
  ) async {
    if (selectedNotes.isEmpty) return;
    final sharedCategory =
        selectedNotes.map((n) => n.note.category).toSet().length == 1
            ? selectedNotes.first.note.category
            : null;
    final countLabel = selectedNotes.length == 1
        ? '1 note'
        : '${selectedNotes.length} notes';

    final chosen = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    'Move to Category',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Divider(height: 1),
                for (final category in noteCategories)
                  ListTile(
                    leading: Icon(
                      sharedCategory == category
                          ? Icons.check_circle
                          : Icons.folder_outlined,
                      size: 20,
                      color: sharedCategory == category
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(category),
                    onTap: () => Navigator.of(sheetCtx).pop(category),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    final ids = selectedNotes.map((n) => n.note.id).toList(growable: false);
    await ref.read(appDatabaseProvider).setNotesCategory(ids, chosen);
    ref.read(syncServiceProvider.notifier).scheduleSync(delay: Duration.zero);
    if (!mounted) return;
    _clearSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Moved $countLabel to $chosen')),
    );
  }

  Future<void> _confirmBulkDelete(List<NoteWithAnchors> selectedNotes) async {
    if (selectedNotes.isEmpty) return;
    final count = selectedNotes.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(count == 1 ? 'Delete Note?' : 'Delete $count Notes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ids = selectedNotes.map((n) => n.note.id).toList(growable: false);
    await ref.read(appDatabaseProvider).softDeleteNotes(ids);
    ref.read(syncServiceProvider.notifier).scheduleSync(delay: Duration.zero);
    if (!mounted) return;
    _clearSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(count == 1 ? 'Deleted 1 note' : 'Deleted $count notes'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(activeNotesStreamProvider);
    final selectedCategory = ref.watch(selectedNoteCategoryProvider);
    final searchQuery = ref.watch(notesSearchQueryProvider);
    final kjvDb = ref.watch(activeBibleDatabaseProvider);
    final books = kjvDb.getBooks();
    final theme = Theme.of(context);

    final visibleNotes = notesAsync.valueOrNull ?? const <NoteWithAnchors>[];
    final selectedNotes = visibleNotes
        .where((n) => _selectedIds.contains(n.note.id))
        .toList(growable: false);
    final inSelectionMode = selectedNotes.isNotEmpty;
    final allSelectedPinned =
        inSelectionMode && selectedNotes.every((n) => n.note.isPinned);
    final allVisibleSelected =
        inSelectionMode &&
        visibleNotes.isNotEmpty &&
        selectedNotes.length == visibleNotes.length;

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
                key: const ValueKey('notes_selection_appbar'),
                leading: IconButton(
                  key: const ValueKey('notes_selection_close'),
                  tooltip: 'Cancel Selection',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: _clearSelection,
                ),
                title: Text('${selectedNotes.length} selected'),
                actions: [
                  IconButton(
                    key: const ValueKey('notes_bulk_select_all_button'),
                    tooltip: allVisibleSelected ? 'Deselect All' : 'Select All',
                    icon: Icon(
                      allVisibleSelected
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                      color: allVisibleSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                    onPressed: () {
                      setState(() {
                        if (allVisibleSelected) {
                          _selectedIds.clear();
                        } else {
                          _selectedIds
                            ..clear()
                            ..addAll(visibleNotes.map((n) => n.note.id));
                        }
                      });
                      _syncSelectionBarVisibility();
                    },
                  ),
                  const SizedBox(width: 4),
                ],
              )
            : AppBar(
                title: const Text('Notes'),
                actions: [
                  if (ref.watch(isAuthenticatedProvider))
                    Builder(
                      builder: (context) {
                        final syncState = ref.watch(syncServiceProvider);
                        final pending =
                            ref.watch(pendingSyncCountProvider).valueOrNull ??
                                0;
                        return IconButton(
                          key: const ValueKey('notes_sync_status_button'),
                          tooltip: syncState.isSyncing
                              ? 'Syncing notes...'
                              : (pending > 0
                                  ? 'Upload $pending pending note(s)'
                                  : 'Notes synced to account'),
                          icon: syncState.isSyncing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  pending > 0
                                      ? Icons.cloud_upload_outlined
                                      : Icons.cloud_done_outlined,
                                  color: pending > 0
                                      ? theme.colorScheme.secondary
                                      : theme.colorScheme.primary,
                                ),
                          onPressed: syncState.isSyncing
                              ? null
                              : () => ref
                                  .read(syncServiceProvider.notifier)
                                  .syncNow(),
                        );
                      },
                    ),
                  IconButton(
                    tooltip: 'Import Note Code',
                    icon: const Icon(Icons.download_for_offline_outlined),
                    onPressed: () {
                      if (guardOnlineAction(
                        context,
                        ref,
                        intendedRoute: '/import-code',
                        featureName: 'Note Code Import',
                      )) {
                        context.push('/import-code');
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Share Notes',
                    icon: const Icon(Icons.ios_share_outlined),
                    onPressed: () {
                      if (guardOnlineAction(
                        context,
                        ref,
                        intendedRoute: '/share',
                        featureName: 'Note Sharing',
                      )) {
                        context.push('/share');
                      }
                    },
                  ),
                ],
              ),
        floatingActionButton: inSelectionMode
            ? null
            : FloatingActionButton.extended(
                elevation: 1,
                icon: const Icon(Icons.add),
                label: const Text('New Note'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NoteEditorScreen(),
                    ),
                  );
                },
              ),
        bottomNavigationBar: inSelectionMode
            ? _SelectionBottomBar(
                allPinned: allSelectedPinned,
                onPinToggle: () =>
                    _togglePinSelected(selectedNotes, !allSelectedPinned),
                onMove: () => _showBulkCategorySheet(selectedNotes),
                onDelete: () => _confirmBulkDelete(selectedNotes),
              )
            : null,
        body: AdaptiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.pagePadding,
                  4,
                  context.pagePadding,
                  8,
                ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search notes',
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            if (_isSelectionMode) _clearSelection();
                            ref.read(notesSearchQueryProvider.notifier).state =
                                '';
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
                onChanged: (value) {
                  if (_isSelectionMode) _clearSelection();
                  ref.read(notesSearchQueryProvider.notifier).state = value;
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pagePadding,
                2,
                context.pagePadding,
                8,
              ),
              child: PopupMenuButton<String>(
                key: const ValueKey('notes_category_dropdown'),
                initialValue: selectedCategory,
                onSelected: (category) {
                  if (_isSelectionMode) _clearSelection();
                  ref.read(selectedNoteCategoryProvider.notifier).state =
                      category;
                },
                itemBuilder: (_) => [
                  for (final category in [
                    'All',
                    'Imported',
                    ...noteCategories,
                  ])
                    PopupMenuItem<String>(
                      value: category,
                      child: Row(
                        children: [
                          Expanded(child: Text(category)),
                          if (selectedCategory == category)
                            Icon(
                              Icons.check,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        selectedCategory,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_drop_down,
                        color: theme.colorScheme.onSurface,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: notesAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Error loading notes: $err')),
                data: (notesList) {
                  if (notesList.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_note_outlined,
                            size: 44,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            selectedCategory == 'Imported'
                                ? 'No imported notes'
                                : 'No notes yet',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 92),
                    itemCount: notesList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = notesList[index];
                      final isSelected = _selectedIds.contains(item.note.id);
                      return _NoteCard(
                        item: item,
                        books: books,
                        kjvDb: kjvDb,
                        isSelectionMode: inSelectionMode,
                        isSelected: isSelected,
                        onTap: () {
                          if (inSelectionMode) {
                            _toggleSelection(item.note.id);
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  NoteEditorScreen(existingNote: item),
                            ),
                          );
                        },
                        onLongPress: () {
                          if (inSelectionMode) {
                            _toggleSelection(item.note.id);
                          } else {
                            _startSelection(item.note.id);
                          }
                        },
                        onAnchorTap: (anchor) {
                          if (inSelectionMode) {
                            _toggleSelection(item.note.id);
                            return;
                          }
                          _openAnchorInReader(anchor);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _SelectionBottomBar extends StatelessWidget {
  const _SelectionBottomBar({
    required this.allPinned,
    required this.onPinToggle,
    required this.onMove,
    required this.onDelete,
  });

  final bool allPinned;
  final VoidCallback onPinToggle;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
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
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                _BottomActionItem(
                  key: const ValueKey('notes_bulk_pin_button'),
                  icon: allPinned
                      ? Icons.push_pin
                      : Icons.vertical_align_top_rounded,
                  label: allPinned ? 'Unpin' : 'Pin',
                  onTap: onPinToggle,
                ),
                _BottomActionItem(
                  key: const ValueKey('notes_bulk_category_button'),
                  icon: Icons.drive_file_move_outlined,
                  label: 'Move',
                  onTap: onMove,
                ),
                _BottomActionItem(
                  key: const ValueKey('notes_bulk_delete_button'),
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete',
                  onTap: onDelete,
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

class _BottomActionItem extends StatelessWidget {
  const _BottomActionItem({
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: theme.colorScheme.onSurface),
            const SizedBox(height: 3),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.item,
    required this.books,
    required this.kjvDb,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    required this.onAnchorTap,
  });

  final NoteWithAnchors item;
  final List<BibleBook> books;
  final KjvDatabase kjvDb;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<VerseAnchor> onAnchorTap;

  static String _formatTimestamp(DateTime utc) {
    final local = utc.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
      final minute = local.minute.toString().padLeft(2, '0');
      final period = local.hour >= 12 ? 'PM' : 'AM';
      return '$hour12:$minute $period';
    }
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '${local.year}/$m/$d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = item.note;
    final isUntitled = note.title.trim().isEmpty;

    return Card(
      key: ValueKey('note_card_${note.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (note.isPinned)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.push_pin,
                              key: ValueKey('note_pinned_icon_${note.id}'),
                              size: 14,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            isUntitled ? 'Untitled Draft' : note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontStyle: isUntitled
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              color: isUntitled
                                  ? theme.colorScheme.onSurfaceVariant
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (note.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      VerseLinkRichText(
                        text: note.body,
                        anchors: item.anchors,
                        books: books,
                        kjvDb: kjvDb,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        onAnchorTap: onAnchorTap,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.6),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              note.category,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (isUntitled)
                          Text(
                            'Draft',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (note.isImported)
                          Text(
                            'Imported',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        Text(
                          _formatTimestamp(note.updatedAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                    if (item.anchors.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final anchor in item.anchors)
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => onAnchorTap(anchor),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  anchor.displayLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelectionMode) ...[
                const SizedBox(width: 12),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      width: 1.6,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check,
                          size: 16,
                          color: theme.colorScheme.onPrimary,
                        )
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
