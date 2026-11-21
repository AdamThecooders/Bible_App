import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../../core/verse_link/verse_mention_parser.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../search/scripture_picker_sheet.dart';
import 'notes_controller.dart';
import 'verse_link_text_controller.dart';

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
  late final VerseLinkTextEditingController _bodyController;
  late final List<BibleBook> _books;
  late String _category;
  late List<VerseAnchor> _anchors;

  ActiveMention? _activeMention;
  List<VerseMentionSuggestion> _suggestions = const [];
  InlineVerseMatch? _cursorLinkMatch;
  bool _isPreviewMode = false;
  bool _isApplyingMention = false;
  bool _saving = false;

  bool get _isEditing => widget.existingNote != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _books = ref.read(kjvDatabaseProvider).getBooks();
    _category = existing?.note.category ?? noteCategories.first;
    _anchors = List<VerseAnchor>.from(
      existing?.anchors ?? widget.initialAnchors,
    );
    _titleController = TextEditingController(text: existing?.note.title ?? '');
    _bodyController = VerseLinkTextEditingController(
      text: existing?.note.body ?? '',
      books: _books,
      anchors: _anchors,
    );
    _bodyController.addListener(_onBodyChanged);
  }

  @override
  void dispose() {
    _bodyController.removeListener(_onBodyChanged);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _onBodyChanged() {
    if (_isApplyingMention) return;

    final text = _bodyController.text;
    final selection = _bodyController.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_activeMention != null || _cursorLinkMatch != null) {
        setState(() {
          _activeMention = null;
          _suggestions = const [];
          _cursorLinkMatch = null;
        });
      }
      return;
    }

    final cursor = selection.baseOffset;
    final kjvDb = ref.read(kjvDatabaseProvider);

    // 1. Auto-convert completed `@` mentions when the user presses space,
    // newline, punctuation, or continues typing another word.
    final autoCommit = VerseMentionParser.tryAutoCommit(
      text: text,
      cursorOffset: cursor,
      books: _books,
      kjvDb: kjvDb,
    );
    if (autoCommit != null) {
      _applyCommittedMention(
        newText: autoCommit.newText,
        newCursorOffset: autoCommit.newCursorOffset,
        anchor: autoCommit.anchor,
      );
      return;
    }

    // 2. Detect active `@` mention and build offline suggestions.
    final active = VerseMentionParser.detectActiveMention(text, cursor);
    if (active != null) {
      final results = VerseMentionParser.suggest(
        query: active.query,
        books: _books,
        kjvDb: kjvDb,
      );
      setState(() {
        _activeMention = active;
        _suggestions = results;
        _cursorLinkMatch = null;
      });
      return;
    }

    // 3. If cursor sits inside a colored inline verse link, offer one-tap jump.
    InlineVerseMatch? tappedLink;
    final links = VerseMentionParser.findInlineVerseLinks(
      text: text,
      attachedAnchors: _anchors,
      books: _books,
    );
    for (final link in links) {
      if (cursor >= link.start && cursor <= link.end) {
        tappedLink = link;
        break;
      }
    }

    if (_activeMention != null ||
        _suggestions.isNotEmpty ||
        _cursorLinkMatch?.anchor != tappedLink?.anchor) {
      setState(() {
        _activeMention = null;
        _suggestions = const [];
        _cursorLinkMatch = tappedLink;
      });
    }
  }

  void _selectSuggestion(VerseMentionSuggestion suggestion) {
    final active = _activeMention;
    if (active == null) return;

    final text = _bodyController.text;
    final label = suggestion.anchor.displayLabel;
    final after = text.substring(active.end);
    final needsSpace = after.isEmpty || !RegExp(r'^[\s.,;!?)]').hasMatch(after);
    final insertion = needsSpace ? '$label ' : label;

    final newText = text.substring(0, active.start) + insertion + after;
    final newCursor = active.start + insertion.length;

    _applyCommittedMention(
      newText: newText,
      newCursorOffset: newCursor,
      anchor: suggestion.anchor,
    );
  }

  void _applyCommittedMention({
    required String newText,
    required int newCursorOffset,
    required VerseAnchor anchor,
  }) {
    _isApplyingMention = true;
    try {
      if (!_anchors.contains(anchor)) {
        _anchors.add(anchor);
      }
      _bodyController.updateAnchors(_anchors);
      _bodyController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorOffset),
      );
    } finally {
      _isApplyingMention = false;
    }

    setState(() {
      _activeMention = null;
      _suggestions = const [];
      _cursorLinkMatch = null;
    });
  }

  Future<void> _attachVerse() async {
    final anchor = await ScripturePickerSheet.show(
      context,
      allowVerseRange: true,
      title: 'Attach Scripture Anchor',
    );
    if (anchor == null) return;
    if (!_anchors.contains(anchor)) {
      setState(() {
        _anchors.add(anchor);
        _bodyController.updateAnchors(_anchors);
      });
    }
  }

  Future<void> _jumpToAnchor(VerseAnchor anchor) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.go('/bible');
  }

  Future<void> _saveNote() async {
    final kjvDb = ref.read(kjvDatabaseProvider);
    final resolved = VerseMentionParser.resolveAllMentions(
      text: _bodyController.text,
      books: _books,
      kjvDb: kjvDb,
    );

    final mergedAnchors = List<VerseAnchor>.from(_anchors);
    for (final a in resolved.anchors) {
      if (!mergedAnchors.contains(a)) {
        mergedAnchors.add(a);
      }
    }

    final title = _titleController.text.trim();
    final body = resolved.text.trim();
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
        anchors: mergedAnchors,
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
    final linkColor = verseLinkColor(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Study Note' : 'New Study Note'),
        actions: [
          IconButton(
            tooltip: _isPreviewMode ? 'Edit Note' : 'Read with Clickable Links',
            icon: Icon(_isPreviewMode ? Icons.edit_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _isPreviewMode = !_isPreviewMode),
          ),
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
                'No Scripture passages attached yet. Tap "Attach Verse" or type @Exodus 3:14 in your notes.',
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
                    avatar: Icon(Icons.menu_book, size: 16, color: linkColor),
                    label: Text(
                      _anchors[i].displayLabel,
                      style: TextStyle(
                        color: linkColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    tooltip: 'Tap to read in KJV Reader',
                    onPressed: () => _jumpToAnchor(_anchors[i]),
                    onDeleted: () => setState(() {
                      _anchors.removeAt(i);
                      _bodyController.updateAnchors(_anchors);
                    }),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          if (!_isPreviewMode && _suggestions.isNotEmpty) ...[
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Row(
                      children: [
                        Icon(Icons.link, size: 16, color: linkColor),
                        const SizedBox(width: 6),
                        Text(
                          'Insert Scripture Link',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: linkColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  for (final suggestion in _suggestions)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.menu_book_outlined,
                        size: 18,
                        color: linkColor,
                      ),
                      title: Text(
                        suggestion.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: linkColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: suggestion.previewText != null
                          ? Text(
                              suggestion.previewText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () => _selectSuggestion(suggestion),
                    ),
                ],
              ),
            ),
          ],
          if (!_isPreviewMode && _cursorLinkMatch != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  avatar: Icon(Icons.open_in_new, size: 16, color: linkColor),
                  label: Text(
                    'Open ${_cursorLinkMatch!.anchor.displayLabel} in KJV Reader',
                    style: TextStyle(
                      color: linkColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => _jumpToAnchor(_cursorLinkMatch!.anchor),
                ),
              ),
            ),
          ],
          if (_isPreviewMode)
            Container(
              constraints: const BoxConstraints(minHeight: 200),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                color: theme.colorScheme.surface,
              ),
              child: _bodyController.text.trim().isEmpty
                  ? Text(
                      'No note content yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : VerseLinkRichText(
                      text: _bodyController.text,
                      anchors: _anchors,
                      books: _books,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                      onAnchorTap: _jumpToAnchor,
                    ),
            )
          else
            TextField(
              controller: _bodyController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 8,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Study Notes',
                hintText:
                    'Write reflections... Type @Exodus 3:14 or @1peter to insert a verse link',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
        ],
      ),
    );
  }
}
