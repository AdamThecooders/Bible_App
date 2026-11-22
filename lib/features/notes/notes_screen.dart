import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/routing/auth_gate.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../bible_reader/bible_reader_controller.dart';
import 'note_editor_screen.dart';
import 'notes_controller.dart';
import 'verse_link_text_controller.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  Future<void> _openAnchorInReader(
    BuildContext context,
    WidgetRef ref,
    VerseAnchor anchor,
  ) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (context.mounted) {
      context.go('/bible');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(activeNotesStreamProvider);
    final selectedCategory = ref.watch(selectedNoteCategoryProvider);
    final books = ref.read(kjvDatabaseProvider).getBooks();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Notes'),
        actions: [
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
      floatingActionButton: FloatingActionButton.extended(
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Filter notes by title, text, or verse...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                filled: true,
              ),
              onChanged: (value) =>
                  ref.read(notesSearchQueryProvider.notifier).state = value,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final category in [
                  'All',
                  'Imported',
                  ...noteCategories,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: selectedCategory == category,
                      onSelected: (_) => ref
                          .read(selectedNoteCategoryProvider.notifier)
                          .state = category,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) =>
                  Center(child: Text('Error loading notes: $err')),
              data: (notesList) {
                if (notesList.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_note_outlined,
                            size: 56,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            selectedCategory == 'Imported'
                                ? 'No imported notes yet'
                                : 'No study notes yet',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            selectedCategory == 'Imported'
                                ? 'Tap the download icon above to import a shared KJV study pack by code.'
                                : 'Create offline notes and link them to KJV passages. Tapping any verse tag jumps straight to the Bible Reader.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: notesList.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = notesList[index];
                    return _NoteCard(
                      item: item,
                      books: books,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                NoteEditorScreen(existingNote: item),
                          ),
                        );
                      },
                      onAnchorTap: (anchor) =>
                          _openAnchorInReader(context, ref, anchor),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.item,
    required this.books,
    required this.onTap,
    required this.onAnchorTap,
  });

  final NoteWithAnchors item;
  final List<BibleBook> books;
  final VoidCallback onTap;
  final ValueChanged<VerseAnchor> onAnchorTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = item.note;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title.trim().isEmpty ? 'Untitled Draft' : note.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontStyle: note.title.trim().isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                        color: note.title.trim().isEmpty
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                  ),
                  if (note.title.trim().isEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Draft',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  if (note.isImported) ...[
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        note.sourceCode != null
                            ? 'Imported • ${note.sourceCode}'
                            : 'Imported',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      note.category,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              if (note.body.isNotEmpty) ...[
                const SizedBox(height: 6),
                VerseLinkRichText(
                  text: note.body,
                  anchors: item.anchors,
                  books: books,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  onAnchorTap: onAnchorTap,
                ),
              ],
              if (item.anchors.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final anchor in item.anchors)
                      ActionChip(
                        avatar: const Icon(Icons.menu_book, size: 15),
                        label: Text(anchor.displayLabel),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onAnchorTap(anchor),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
