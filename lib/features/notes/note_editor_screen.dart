import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../../core/verse_link/verse_mention_parser.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../search/scripture_picker_sheet.dart';
import 'notes_controller.dart';
import 'verse_link_text_controller.dart';

class _EditorSnapshot {
  const _EditorSnapshot({
    required this.title,
    required this.body,
    required this.titleSelection,
    required this.bodySelection,
    required this.anchors,
  });

  final String title;
  final String body;
  final TextSelection titleSelection;
  final TextSelection bodySelection;
  final List<VerseAnchor> anchors;

  bool sameContent(_EditorSnapshot other) {
    if (title != other.title || body != other.body) return false;
    if (anchors.length != other.anchors.length) return false;
    for (var i = 0; i < anchors.length; i++) {
      if (anchors[i] != other.anchors[i]) return false;
    }
    return true;
  }
}

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.initialAnchors = const [],
    this.linkedBookmarkId,
  });

  final NoteWithAnchors? existingNote;
  final List<VerseAnchor> initialAnchors;
  final String? linkedBookmarkId;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  static const int _maxHistoryLength = 100;

  late final TextEditingController _titleController;
  late final VerseLinkTextEditingController _bodyController;
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _bodyFocusNode = FocusNode();
  late final List<BibleBook> _books;
  late String _category;
  late List<VerseAnchor> _anchors;

  String? _noteId;
  String _lastTitleText = '';
  String _lastBodyText = '';
  ActiveMention? _activeMention;
  List<VerseMentionSuggestion> _suggestions = const [];
  InlineVerseMatch? _cursorLinkMatch;
  bool _isPreviewMode = false;
  bool _isApplyingProgrammaticEdit = false;
  bool _saving = false;
  bool _deleted = false;
  bool _isPopping = false;
  bool _hasUserEdited = false;
  bool _hasPersistedDraft = false;

  Timer? _autoSaveTimer;
  Future<void>? _inFlightDraftSave;

  final List<_EditorSnapshot> _undoStack = [];
  final List<_EditorSnapshot> _redoStack = [];
  DateTime _lastHistoryTimestamp = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastEditField;
  int _lastEditDeltaSign = 0;

  bool get _isEditing => _noteId != null;
  bool get _canUndo => _undoStack.length > 1;
  bool get _canRedo => _redoStack.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _noteId = existing?.note.id;
    _books = ref.read(kjvDatabaseProvider).getBooks();
    _category = existing?.note.category ?? noteCategories.first;
    _anchors = List<VerseAnchor>.from(
      existing?.anchors ?? widget.initialAnchors,
    );
    _lastTitleText = existing?.note.title ?? '';
    _lastBodyText = existing?.note.body ?? '';
    _titleController = TextEditingController(text: _lastTitleText);
    _bodyController = VerseLinkTextEditingController(
      text: _lastBodyText,
      books: _books,
      anchors: _anchors,
    );
    _undoStack.add(_captureSnapshot());
    _titleController.addListener(_onTitleChanged);
    _bodyController.addListener(_onBodyChanged);
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.removeListener(_onTitleChanged);
    _bodyController.removeListener(_onBodyChanged);
    _titleFocusNode.dispose();
    _bodyFocusNode.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  _EditorSnapshot _captureSnapshot() => _EditorSnapshot(
        title: _titleController.text,
        body: _bodyController.text,
        titleSelection: _titleController.selection,
        bodySelection: _bodyController.selection,
        anchors: List<VerseAnchor>.from(_anchors),
      );

  void _recordHistory({
    required String field,
    int deltaSign = 0,
    bool forceNewCheckpoint = false,
  }) {
    final current = _captureSnapshot();
    if (_undoStack.isNotEmpty && _undoStack.last.sameContent(current)) {
      _undoStack[_undoStack.length - 1] = current;
      return;
    }

    _redoStack.clear();
    final now = DateTime.now();
    final withinBurst =
        now.difference(_lastHistoryTimestamp).inMilliseconds < 650;
    final canCoalesce = !forceNewCheckpoint &&
        _undoStack.length > 1 &&
        withinBurst &&
        _lastEditField == field &&
        deltaSign != 0 &&
        deltaSign == _lastEditDeltaSign;

    if (canCoalesce) {
      _undoStack[_undoStack.length - 1] = current;
    } else {
      _undoStack.add(current);
      if (_undoStack.length > _maxHistoryLength) {
        _undoStack.removeAt(0);
      }
    }

    _lastHistoryTimestamp = now;
    _lastEditField = field;
    _lastEditDeltaSign = deltaSign;
  }

  void _undo() {
    if (!_canUndo) return;
    final current = _undoStack.removeLast();
    _redoStack.add(current);
    _restoreSnapshot(_undoStack.last);
  }

  void _redo() {
    if (!_canRedo) return;
    final next = _redoStack.removeLast();
    _undoStack.add(next);
    _restoreSnapshot(next);
  }

  void _restoreSnapshot(_EditorSnapshot snapshot) {
    _isApplyingProgrammaticEdit = true;
    try {
      _anchors = List<VerseAnchor>.from(snapshot.anchors);
      _lastTitleText = snapshot.title;
      _lastBodyText = snapshot.body;
      _bodyController.updateAnchors(_anchors, notify: false);
      _titleController.value = TextEditingValue(
        text: snapshot.title,
        selection: _clampSelection(snapshot.titleSelection, snapshot.title),
      );
      _bodyController.value = TextEditingValue(
        text: snapshot.body,
        selection: _clampSelection(snapshot.bodySelection, snapshot.body),
      );
    } finally {
      _isApplyingProgrammaticEdit = false;
    }

    _hasUserEdited = true;
    setState(() {
      _activeMention = null;
      _suggestions = const [];
      _cursorLinkMatch = null;
      _hasPersistedDraft = false;
    });
    _scheduleAutoSave();
  }

  TextSelection _clampSelection(TextSelection sel, String text) {
    if (!sel.isValid) {
      return TextSelection.collapsed(offset: text.length);
    }
    return TextSelection(
      baseOffset: sel.baseOffset.clamp(0, text.length),
      extentOffset: sel.extentOffset.clamp(0, text.length),
    );
  }

  bool _hasAnyContent() {
    return _titleController.text.trim().isNotEmpty ||
        _bodyController.text.trim().isNotEmpty ||
        _anchors.isNotEmpty;
  }

  bool _shouldAutoSave() {
    if (_deleted || !_hasUserEdited) return false;
    return _hasAnyContent();
  }

  void _scheduleAutoSave() {
    _autoSaveTimer?.cancel();
    if (!_shouldAutoSave()) return;
    _autoSaveTimer = Timer(const Duration(milliseconds: 800), () {
      _saveDraftSilently();
    });
  }

  Future<void> _saveDraftSilently() async {
    if (!_shouldAutoSave()) return;
    final previous = _inFlightDraftSave;
    if (previous != null) {
      await previous;
    }
    if (!_shouldAutoSave() || !mounted) return;

    final completer = Completer<void>();
    _inFlightDraftSave = completer.future;
    try {
      final db = ref.read(appDatabaseProvider);
      final savedId = await db.upsertNote(
        id: _noteId,
        ownerId: widget.existingNote?.note.ownerId,
        title: _titleController.text.trim(),
        body: _bodyController.text,
        category: _category,
        anchors: List<VerseAnchor>.from(_anchors),
      );
      _noteId = savedId;
      if (widget.linkedBookmarkId != null) {
        await db.linkBookmarkToNote(
          bookmarkId: widget.linkedBookmarkId!,
          noteId: savedId,
        );
      }
      if (mounted) {
        setState(() => _hasPersistedDraft = true);
      }
    } finally {
      completer.complete();
      if (_inFlightDraftSave == completer.future) {
        _inFlightDraftSave = null;
      }
    }
  }

  void _onTitleChanged() {
    if (_isApplyingProgrammaticEdit) return;
    final text = _titleController.text;
    if (text == _lastTitleText) return;

    final delta = text.length - _lastTitleText.length;
    final endsWithBoundary =
        delta == 1 && text.isNotEmpty && RegExp(r'\s').hasMatch(text[text.length - 1]);
    _lastTitleText = text;
    _hasUserEdited = true;

    _recordHistory(
      field: 'title',
      deltaSign: delta.sign,
      forceNewCheckpoint: delta.abs() > 1 || endsWithBoundary,
    );
    setState(() => _hasPersistedDraft = false);
    _scheduleAutoSave();
  }

  void _onBodyChanged() {
    if (_isApplyingProgrammaticEdit) return;

    final text = _bodyController.text;
    final textChanged = text != _lastBodyText;
    final delta = text.length - _lastBodyText.length;
    final isDeleting = delta < 0;
    _lastBodyText = text;

    if (textChanged) {
      _hasUserEdited = true;
      final endsWithBoundary = delta == 1 &&
          text.isNotEmpty &&
          RegExp(r'[\s\n]').hasMatch(text[text.length - 1]);
      _recordHistory(
        field: 'body',
        deltaSign: delta.sign,
        forceNewCheckpoint: delta.abs() > 1 || endsWithBoundary,
      );
      _hasPersistedDraft = false;
      _scheduleAutoSave();
    }

    final selection = _bodyController.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_activeMention != null || _cursorLinkMatch != null || textChanged) {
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

    // 1. Auto-convert completed `@book ch:verse ` mentions when typing (never while backspacing).
    if (!isDeleting && textChanged) {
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
    }

    // 2. Detect active `@` mention and build 3-step guided suggestions (max 3: Book -> Chapter -> Verse).
    final active = VerseMentionParser.detectActiveMention(text, cursor);
    if (active != null) {
      final results = VerseMentionParser.suggest(
        query: active.query,
        books: _books,
        kjvDb: kjvDb,
        maxResults: 3,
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
        _cursorLinkMatch?.anchor != tappedLink?.anchor ||
        textChanged) {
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
    final after = text.substring(active.end);

    // Stage 1 (Book) -> `@BookName ` (shows Chapters).
    // Stage 2 (Chapter) -> `@BookName Chapter:` (shows Verses).
    if (!suggestion.isFinalVerse) {
      final token = suggestion.insertionToken;
      final newText = text.substring(0, active.start) + token + after;
      final newCursor = active.start + token.length;

      _isApplyingProgrammaticEdit = true;
      try {
        _lastBodyText = newText;
        _bodyController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newCursor),
        );
      } finally {
        _isApplyingProgrammaticEdit = false;
      }

      _hasUserEdited = true;
      _recordHistory(field: 'body', forceNewCheckpoint: true);
      _scheduleAutoSave();

      final kjvDb = ref.read(kjvDatabaseProvider);
      final nextActive =
          VerseMentionParser.detectActiveMention(newText, newCursor);
      final nextSuggestions = nextActive != null
          ? VerseMentionParser.suggest(
              query: nextActive.query,
              books: _books,
              kjvDb: kjvDb,
              maxResults: 3,
            )
          : const <VerseMentionSuggestion>[];

      setState(() {
        _activeMention = nextActive;
        _suggestions = nextSuggestions;
        _cursorLinkMatch = null;
        _hasPersistedDraft = false;
      });

      if (!_isPreviewMode && !_bodyFocusNode.hasFocus) {
        _bodyFocusNode.requestFocus();
      }
      return;
    }

    // Stage 3 (Verse) -> commit linked verse reference and attach anchor.
    final anchor = suggestion.anchor!;
    final label = anchor.displayLabel;
    final needsSpace = after.isEmpty || !RegExp(r'^[\s.,;!?)]').hasMatch(after);
    final insertion = needsSpace ? '$label ' : label;

    final newText = text.substring(0, active.start) + insertion + after;
    final newCursor = active.start + insertion.length;

    _applyCommittedMention(
      newText: newText,
      newCursorOffset: newCursor,
      anchor: anchor,
    );
  }

  void _applyCommittedMention({
    required String newText,
    required int newCursorOffset,
    required VerseAnchor anchor,
  }) {
    _isApplyingProgrammaticEdit = true;
    try {
      if (!_anchors.contains(anchor)) {
        _anchors.add(anchor);
      }
      _lastBodyText = newText;
      _bodyController.updateAnchors(_anchors, notify: false);
      _bodyController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorOffset),
      );
    } finally {
      _isApplyingProgrammaticEdit = false;
    }

    _hasUserEdited = true;
    _recordHistory(field: 'link', forceNewCheckpoint: true);
    _scheduleAutoSave();

    setState(() {
      _activeMention = null;
      _suggestions = const [];
      _cursorLinkMatch = null;
      _hasPersistedDraft = false;
    });

    if (!_isPreviewMode && !_bodyFocusNode.hasFocus) {
      _bodyFocusNode.requestFocus();
    }
  }

  Future<void> _attachVerse() async {
    final bodyHadFocus = _bodyFocusNode.hasFocus;
    final titleHadFocus = _titleFocusNode.hasFocus;
    final anchor = await ScripturePickerSheet.show(
      context,
      allowVerseRange: true,
      title: 'Attach Scripture Anchor',
    );
    if (!mounted) return;
    if (anchor != null && !_anchors.contains(anchor)) {
      _hasUserEdited = true;
      setState(() {
        _anchors.add(anchor);
        _bodyController.updateAnchors(_anchors);
        _hasPersistedDraft = false;
      });
      _recordHistory(field: 'anchor', forceNewCheckpoint: true);
      _scheduleAutoSave();
    }
    if (bodyHadFocus && !_isPreviewMode) {
      _bodyFocusNode.requestFocus();
    } else if (!titleHadFocus) {
      FocusScope.of(context).unfocus();
    }
  }

  Future<void> _jumpToAnchor(VerseAnchor anchor) async {
    _autoSaveTimer?.cancel();
    if (_shouldAutoSave()) {
      await _saveDraftSilently();
    }
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.go('/bible');
  }

  Future<void> _saveNote() async {
    _autoSaveTimer?.cancel();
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
    if (title.isEmpty && body.isEmpty && mergedAnchors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title or note content.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final savedId = await db.upsertNote(
        id: _noteId,
        ownerId: widget.existingNote?.note.ownerId,
        title: title,
        body: body,
        category: _category,
        anchors: mergedAnchors,
      );
      _noteId = savedId;
      if (widget.linkedBookmarkId != null) {
        await db.linkBookmarkToNote(
          bookmarkId: widget.linkedBookmarkId!,
          noteId: savedId,
        );
      }
      _hasUserEdited = false;
      if (mounted) Navigator.of(context).pop(savedId);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteNote() async {
    final id = _noteId;
    if (id == null) return;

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

    _autoSaveTimer?.cancel();
    _deleted = true;
    await ref.read(appDatabaseProvider).softDeleteNote(id);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _handleExitPop() async {
    if (_isPopping) return;
    _isPopping = true;
    _autoSaveTimer?.cancel();
    try {
      if (!_deleted && !_saving && _shouldAutoSave()) {
        await _saveDraftSilently();
      }
    } finally {
      if (mounted) {
        Navigator.of(context).pop(_noteId);
      }
    }
  }

  Widget _buildEditorToolbar(ThemeData theme) {
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        child: Focus(
          canRequestFocus: false,
          descendantsAreFocusable: false,
          child: Row(
            children: [
              IconButton(
                key: const ValueKey('note_undo_button'),
                tooltip: 'Undo',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.undo, size: 20),
                onPressed: _canUndo ? _undo : null,
              ),
              IconButton(
                key: const ValueKey('note_redo_button'),
                tooltip: 'Redo',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.redo, size: 20),
                onPressed: _canRedo ? _redo : null,
              ),
              const Spacer(),
              if (_hasPersistedDraft)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 15,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Draft saved',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                )
              else if (_hasUserEdited && _hasAnyContent())
                Text(
                  'Auto-saving draft...',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSuggestionsBar(ThemeData theme, Color linkColor) {
    if (_isPreviewMode || _suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final stage = _suggestions.first.stage;
    final stageLabel = switch (stage) {
      VerseSuggestionStage.book => '1. Choose Book',
      VerseSuggestionStage.chapter => '2. Choose Chapter',
      VerseSuggestionStage.verse => '3. Choose Verse',
    };

    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: Material(
        key: const ValueKey('verse_suggestions_bottom_bar'),
        elevation: 6,
        color: theme.colorScheme.surfaceContainerLow,
        child: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  child: Row(
                    children: [
                      Icon(Icons.link, size: 15, color: linkColor),
                      const SizedBox(width: 6),
                      Text(
                        'Insert Scripture Link',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: linkColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          stageLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                for (final suggestion in _suggestions.take(3))
                  Builder(
                    builder: (context) {
                      final palette = TestamentPalette.forTestamentCode(
                        context,
                        suggestion.book.testament,
                      );
                      return InkWell(
                        onTap: () => _selectSuggestion(suggestion),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.container,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  suggestion.book.testament,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.onContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  suggestion.label,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: suggestion.isFinalVerse
                                        ? linkColor
                                        : (suggestion.book.testament == 'NT'
                                            ? palette.accent
                                            : theme.colorScheme.onSurface),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (suggestion.subtitle != null)
                                Text(
                                  suggestion.subtitle!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              const SizedBox(width: 4),
                              Icon(
                                suggestion.isFinalVerse
                                    ? Icons.add_link
                                    : Icons.chevron_right,
                                size: 18,
                                color: suggestion.isFinalVerse
                                    ? linkColor
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final linkColor = verseLinkColor(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleExitPop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Study Note' : 'New Study Note'),
          actions: [
            IconButton(
              tooltip: _isPreviewMode
                  ? 'Edit Note'
                  : 'Read with Clickable Links',
              icon: Icon(
                _isPreviewMode
                    ? Icons.edit_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () =>
                  setState(() => _isPreviewMode = !_isPreviewMode),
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
        body: TextFieldTapRegion(
          child: Column(
            children: [
              _buildEditorToolbar(theme),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const ValueKey('note_title_field'),
                        controller: _titleController,
                        focusNode: _titleFocusNode,
                        textCapitalization: TextCapitalization.sentences,
                        style: theme.textTheme.titleLarge,
                        decoration: const InputDecoration(
                          labelText: 'Title (optional — drafts auto-save)',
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
                              onSelected: (_) {
                                _hasUserEdited = true;
                                setState(() {
                                  _category = cat;
                                  _hasPersistedDraft = false;
                                });
                                _scheduleAutoSave();
                              },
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
                            'No Scripture passages attached yet. Tap "Attach Verse" or type @Exodus in your notes.',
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
                                avatar: Icon(
                                  Icons.menu_book,
                                  size: 16,
                                  color: linkColor,
                                ),
                                label: Text(
                                  _anchors[i].displayLabel,
                                  style: TextStyle(
                                    color: linkColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                tooltip: 'Tap to read in KJV Reader',
                                onPressed: () => _jumpToAnchor(_anchors[i]),
                                onDeleted: () {
                                  _hasUserEdited = true;
                                  setState(() {
                                    _anchors.removeAt(i);
                                    _bodyController.updateAnchors(_anchors);
                                    _hasPersistedDraft = false;
                                  });
                                  _recordHistory(
                                    field: 'anchor',
                                    forceNewCheckpoint: true,
                                  );
                                  _scheduleAutoSave();
                                },
                              ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      Focus(
                        canRequestFocus: false,
                        descendantsAreFocusable: false,
                        child: (!_isPreviewMode && _cursorLinkMatch != null)
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ActionChip(
                                    avatar: Icon(
                                      Icons.open_in_new,
                                      size: 16,
                                      color: linkColor,
                                    ),
                                    label: Text(
                                      'Open ${_cursorLinkMatch!.anchor.displayLabel} in KJV Reader',
                                      style: TextStyle(
                                        color: linkColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onPressed: () => _jumpToAnchor(
                                      _cursorLinkMatch!.anchor,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (_isPreviewMode)
                        Container(
                          key: const ValueKey('note_body_preview'),
                          constraints: const BoxConstraints(minHeight: 200),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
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
                                  style: theme.textTheme.bodyLarge
                                      ?.copyWith(height: 1.5),
                                  onAnchorTap: _jumpToAnchor,
                                ),
                        )
                      else
                        TextField(
                          key: const ValueKey('note_body_field'),
                          controller: _bodyController,
                          focusNode: _bodyFocusNode,
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 8,
                          maxLines: null,
                          decoration: const InputDecoration(
                            labelText: 'Study Notes',
                            hintText:
                                'Write reflections... Type @ to choose Book → Chapter → Verse',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              _buildBottomSuggestionsBar(theme, linkColor),
            ],
          ),
        ),
      ),
    );
  }
}
