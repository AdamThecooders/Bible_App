import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../search/scripture_picker_sheet.dart';
import 'notes_controller.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.initialAnchors = const [],
  });

  final NoteWithAnchors? existingNote;
  final List<VerseAnchor> initialAnchors;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late String _category;
  late List<VerseAnchor> _anchors;
  bool _saving = false;

  bool get _isEditing => widget.existingNote != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _titleController = TextEditingController(text: existing?.note.title ?? '');
    _bodyController = TextEditingController(text: existing?.note.body ?? '');
    _category = existing?.note.category ?? noteCategories.first;
    _anchors = List<VerseAnchor>.from(
      existing?.anchors ?? widget.initialAnchors,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _attachVerse() async {
    final anchor = await ScripturePickerSheet.show(
      context,
      allowVerseRange: true,
      title: 'Attach Scripture Anchor',
    );
    if (anchor == null) return;
    if (!_anchors.contains(anchor)) {
      setState(() => _anchors.add(anchor));
    }
  }

  Future<void> _jumpToAnchor(VerseAnchor anchor) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.go('/bible');
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty && body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title or note content.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      await db.upsertNote(
        id: widget.existingNote?.note.id,
        ownerId: widget.existingNote?.note.ownerId,
        title: title.isEmpty ? 'Untitled Note' : title,
        body: body,
        category: _category,
        anchors: _anchors,
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteNote() async {
    final existing = widget.existingNote;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Note?'),
        content: const Text(
          'This note will be removed locally and marked for deletion when synced.',
        ),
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
    if (confirmed != true) return;

    await ref.read(appDatabaseProvider).softDeleteNote(existing.note.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Study Note' : 'New Study Note'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Note',
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _deleteNote,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _saving ? null : _saveNote,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.titleLarge,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'e.g., The Good Shepherd',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Text('Category', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final cat in noteCategories)
                ChoiceChip(
                  label: Text(cat),
                  selected: _category == cat,
                  onSelected: (_) => setState(() => _category = cat),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Linked Scripture Passages',
                style: theme.textTheme.labelLarge,
              ),
              TextButton.icon(
                icon: const Icon(Icons.add_link),
                label: const Text('Attach Verse'),
                onPressed: _attachVerse,
              ),
            ],
          ),
          if (_anchors.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                'No Scripture passages attached yet. Tap "Attach Verse" to link a Book, Chapter, or Verse.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _anchors.length; i++)
                  InputChip(
                    avatar: const Icon(Icons.menu_book, size: 16),
                    label: Text(_anchors[i].displayLabel),
                    tooltip: 'Tap to read in KJV Reader',
                    onPressed: () => _jumpToAnchor(_anchors[i]),
                    onDeleted: () => setState(() => _anchors.removeAt(i)),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _bodyController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 8,
            maxLines: null,
            decoration: const InputDecoration(
              labelText: 'Study Notes',
              hintText: 'Write reflections, cross-references, or prayer notes...',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
