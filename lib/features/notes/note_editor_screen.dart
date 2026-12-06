import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../../core/verse_link/verse_mention_parser.dart';
import '../auth/auth_providers.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../search/scripture_picker_sheet.dart';
import 'notes_controller.dart';
import 'sync/sync_service.dart';
import 'verse_link_text_controller.dart';

class _EditorSnapshot {
  const _EditorSnapshot({
    required this.title,
    required this.body,
    required this.titleSelection,
    required this.bodySelection,
    required this.manualAnchors,
    required this.dismissedAutoAnchors,
    required this.anchors,
  });

  final String title;
  final String body;
  final TextSelection titleSelection;
  final TextSelection bodySelection;
  final List<VerseAnchor> manualAnchors;
  final Set<VerseAnchor> dismissedAutoAnchors;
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
  late bool _isPinned;
  late DateTime _lastUpdatedLocal;
  late List<VerseAnchor> _manualAnchors;
  late Set<VerseAnchor> _dismissedAutoAnchors;
  late List<VerseAnchor> _anchors;

  String? _noteId;
  String _lastTitleText = '';
  String _lastBodyText = '';
  ActiveMention? _activeMention;
  List<VerseMentionSuggestion> _suggestions = const [];
  InlineVerseMatch? _cursorLinkMatch;
  int? _dismissedPlainMentionStart;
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
    final kjvDb = ref.read(activeBibleDatabaseProvider);
    _noteId = existing?.note.id;
    _books = kjvDb.getBooks();
    _category = existing?.note.category ?? noteCategories.first;
    _isPinned = existing?.note.isPinned ?? false;
    _lastUpdatedLocal = (existing?.note.updatedAt ?? DateTime.now()).toLocal();
    _lastTitleText = existing?.note.title ?? '';
    _lastBodyText = existing?.note.body ?? '';

    final seedAnchors = List<VerseAnchor>.from(
      existing?.anchors ?? widget.initialAnchors,
    );
    final initialDetected = _detectAnchorsInFields(
      title: _lastTitleText,
      body: _lastBodyText,
      kjvDb: kjvDb,
    );
    _manualAnchors = [
      for (final a in seedAnchors)
        if (!initialDetected.contains(a)) a,
    ];
    _dismissedAutoAnchors = <VerseAnchor>{};
    _anchors = _mergeAnchors(
      manual: _manualAnchors,
      detected: initialDetected,
      dismissed: _dismissedAutoAnchors,
    );

    _titleController = TextEditingController(text: _lastTitleText);
    _bodyController = VerseLinkTextEditingController(
      text: _lastBodyText,
      books: _books,
      kjvDb: kjvDb,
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

  List<VerseAnchor> _detectAnchorsInFields({
    required String title,
    required String body,
    required KjvDatabase kjvDb,
  }) {
    final detected = <VerseAnchor>[];
    for (final fieldText in [title, body]) {
      if (fieldText.trim().isEmpty) continue;
      final found = VerseMentionParser.extractAnchorsFromText(
        text: fieldText,
        books: _books,
        kjvDb: kjvDb,
      );
      for (final anchor in found) {
        if (!detected.contains(anchor)) {
          detected.add(anchor);
        }
      }
    }
    return detected;
  }

  List<VerseAnchor> _mergeAnchors({
    required List<VerseAnchor> manual,
    required List<VerseAnchor> detected,
    required Set<VerseAnchor> dismissed,
  }) {
    final merged = <VerseAnchor>[];
    for (final a in manual) {
      if (!merged.contains(a)) merged.add(a);
    }
    for (final a in detected) {
      if (!dismissed.contains(a) && !merged.contains(a)) {
        merged.add(a);
      }
    }
    return merged;
  }

  bool _sameAnchorList(List<VerseAnchor> a, List<VerseAnchor> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _refreshAutoAnchors({
    required String title,
    required String body,
    required KjvDatabase kjvDb,
  }) {
    final detected = _detectAnchorsInFields(
      title: title,
      body: body,
      kjvDb: kjvDb,
    );
    final merged = _mergeAnchors(
      manual: _manualAnchors,
      detected: detected,
      dismissed: _dismissedAutoAnchors,
    );
    if (_sameAnchorList(_anchors, merged)) return false;
    _anchors = merged;
    _bodyController.updateAnchors(_anchors, notify: false);
    return true;
  }

  _EditorSnapshot _captureSnapshot() => _EditorSnapshot(
        title: _titleController.text,
        body: _bodyController.text,
        titleSelection: _titleController.selection,
        bodySelection: _bodyController.selection,
        manualAnchors: List<VerseAnchor>.from(_manualAnchors),
        dismissedAutoAnchors: Set<VerseAnchor>.from(_dismissedAutoAnchors),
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
      _manualAnchors = List<VerseAnchor>.from(snapshot.manualAnchors);
      _dismissedAutoAnchors =
          Set<VerseAnchor>.from(snapshot.dismissedAutoAnchors);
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
      final kjvDb = ref.read(activeBibleDatabaseProvider);
      final title = _titleController.text.trim();
      final body = _bodyController.text;
      _refreshAutoAnchors(title: title, body: body, kjvDb: kjvDb);
      final ownerId =
          widget.existingNote?.note.ownerId ??
          ref.read(authSessionProvider)?.userId;
      final savedId = await db.upsertNote(
        id: _noteId,
        ownerId: ownerId,
        title: title,
        body: body,
        category: _category,
        anchors: List<VerseAnchor>.from(_anchors),
        isPinned: _isPinned,
      );
      _noteId = savedId;
      if (widget.linkedBookmarkId != null) {
        await db.linkBookmarkToNote(
          bookmarkId: widget.linkedBookmarkId!,
          noteId: savedId,
        );
      }
      ref.read(syncServiceProvider.notifier).scheduleSync();
      if (mounted) {
        setState(() {
          _hasPersistedDraft = true;
          _lastUpdatedLocal = DateTime.now();
        });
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
    final endsWithBoundary = delta == 1 &&
        text.isNotEmpty &&
        RegExp(r'\s').hasMatch(text[text.length - 1]);
    _lastTitleText = text;
    _hasUserEdited = true;

    _refreshAutoAnchors(
      title: text,
      body: _bodyController.text,
      kjvDb: ref.read(activeBibleDatabaseProvider),
    );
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

    final kjvDb = ref.read(activeBibleDatabaseProvider);
    var anchorsChanged = false;
    if (textChanged) {
      _hasUserEdited = true;
      anchorsChanged = _refreshAutoAnchors(
        title: _titleController.text,
        body: text,
        kjvDb: kjvDb,
      );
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
      if (_activeMention != null ||
          _cursorLinkMatch != null ||
          textChanged ||
          anchorsChanged) {
        setState(() {
          _activeMention = null;
          _suggestions = const [];
          _cursorLinkMatch = null;
        });
      }
      return;
    }

    final cursor = selection.baseOffset;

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

    final active = VerseMentionParser.detectActiveMentionOrPlainText(
      text: text,
      cursorOffset: cursor,
      books: _books,
      kjvDb: kjvDb,
    );
    if (active != null) {
      if (active.hasAtPrefix || active.start != _dismissedPlainMentionStart) {
        if (active.hasAtPrefix) _dismissedPlainMentionStart = null;
        final results = VerseMentionParser.suggest(
          query: active.query,
          books: _books,
          kjvDb: kjvDb,
          maxResults: 3,
          allowFuzzy: active.hasAtPrefix,
        );
        if (results.isNotEmpty) {
          setState(() {
            _activeMention = active;
            _suggestions = results;
            _cursorLinkMatch = null;
          });
          return;
        }
      }
    } else {
      _dismissedPlainMentionStart = null;
    }

    InlineVerseMatch? tappedLink;
    final links = VerseMentionParser.findInlineVerseLinks(
      text: text,
      attachedAnchors: _anchors,
      books: _books,
      kjvDb: kjvDb,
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
        textChanged ||
        anchorsChanged) {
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

    if (!suggestion.isFinalVerse) {
      final token = suggestion.insertionTokenFor(
        includeAtPrefix: active.hasAtPrefix,
      );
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

      final kjvDb = ref.read(activeBibleDatabaseProvider);
      final nextActive = VerseMentionParser.detectActiveMentionOrPlainText(
        text: newText,
        cursorOffset: newCursor,
        books: _books,
        kjvDb: kjvDb,
      );
      final nextSuggestions = nextActive != null
          ? VerseMentionParser.suggest(
              query: nextActive.query,
              books: _books,
              kjvDb: kjvDb,
              maxResults: 3,
              allowFuzzy: nextActive.hasAtPrefix,
            )
          : const <VerseMentionSuggestion>[];

      setState(() {
        _dismissedPlainMentionStart = null;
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
    final kjvDb = ref.read(activeBibleDatabaseProvider);
    _isApplyingProgrammaticEdit = true;
    try {
      _dismissedAutoAnchors.remove(anchor);
      final detected = _detectAnchorsInFields(
        title: _titleController.text,
        body: newText,
        kjvDb: kjvDb,
      );
      if (!detected.contains(anchor) && !_manualAnchors.contains(anchor)) {
        _manualAnchors.add(anchor);
      }
      _anchors = _mergeAnchors(
        manual: _manualAnchors,
        detected: detected,
        dismissed: _dismissedAutoAnchors,
      );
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
      title: 'Attach Verse',
    );
    if (!mounted) return;
    if (anchor != null) {
      final kjvDb = ref.read(activeBibleDatabaseProvider);
      _dismissedAutoAnchors.remove(anchor);
      final alreadyAttached = _anchors.contains(anchor);
      if (!_manualAnchors.contains(anchor)) {
        _manualAnchors.add(anchor);
      }
      final detected = _detectAnchorsInFields(
        title: _titleController.text,
        body: _bodyController.text,
        kjvDb: kjvDb,
      );
      final updated = _mergeAnchors(
        manual: _manualAnchors,
        detected: detected,
        dismissed: _dismissedAutoAnchors,
      );
      if (!alreadyAttached || !_sameAnchorList(_anchors, updated)) {
        _hasUserEdited = true;
        setState(() {
          _anchors = updated;
          _bodyController.updateAnchors(_anchors);
          _hasPersistedDraft = false;
        });
        _recordHistory(field: 'anchor', forceNewCheckpoint: true);
        _scheduleAutoSave();
      }
    }
    if (bodyHadFocus && !_isPreviewMode) {
      _bodyFocusNode.requestFocus();
    } else if (!titleHadFocus) {
      FocusScope.of(context).unfocus();
    }
  }

  Future<void> _pickCategory() async {
    final bodyHadFocus = _bodyFocusNode.hasFocus;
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
                    'Category',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Divider(height: 1),
                for (final cat in noteCategories)
                  ListTile(
                    leading: Icon(
                      _category == cat
                          ? Icons.check_circle
                          : Icons.folder_outlined,
                      size: 20,
                      color: _category == cat
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(cat),
                    onTap: () => Navigator.of(sheetCtx).pop(cat),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (chosen != null && chosen != _category) {
      _hasUserEdited = true;
      setState(() {
        _category = chosen;
        _hasPersistedDraft = false;
      });
      _scheduleAutoSave();
    }
    if (bodyHadFocus && !_isPreviewMode) {
      _bodyFocusNode.requestFocus();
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
    final kjvDb = ref.read(activeBibleDatabaseProvider);
    final resolved = VerseMentionParser.resolveAllMentions(
      text: _bodyController.text,
      books: _books,
      kjvDb: kjvDb,
    );

    final title = _titleController.text.trim();
    final body = resolved.text.trim();
    final detected = _detectAnchorsInFields(
      title: title,
      body: body,
      kjvDb: kjvDb,
    );
    final mergedAnchors = _mergeAnchors(
      manual: _manualAnchors,
      detected: detected,
      dismissed: _dismissedAutoAnchors,
    );
    for (final a in resolved.anchors) {
      if (!mergedAnchors.contains(a)) {
        mergedAnchors.add(a);
      }
    }

    if (title.isEmpty && body.isEmpty && mergedAnchors.isEmpty) {
      if (mounted) Navigator.of(context).pop(_noteId);
      return;
    }

    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final ownerId =
          widget.existingNote?.note.ownerId ??
          ref.read(authSessionProvider)?.userId;
      final savedId = await db.upsertNote(
        id: _noteId,
        ownerId: ownerId,
        title: title,
        body: body,
        category: _category,
        anchors: mergedAnchors,
        isPinned: _isPinned,
      );
      _noteId = savedId;
      if (widget.linkedBookmarkId != null) {
        await db.linkBookmarkToNote(
          bookmarkId: widget.linkedBookmarkId!,
          noteId: savedId,
        );
      }
      ref.read(syncServiceProvider.notifier).scheduleSync(delay: Duration.zero);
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
    ref.read(syncServiceProvider.notifier).scheduleSync(delay: Duration.zero);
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

  static String _formatMetaTime(DateTime local) {
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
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
        elevation: 4,
        color: theme.colorScheme.surfaceContainerLowest,
        child: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                  child: Row(
                    children: [
                      Icon(Icons.link, size: 15, color: linkColor),
                      const SizedBox(width: 6),
                      Text(
                        'Insert Scripture Link',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: linkColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        stageLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        key: const ValueKey('verse_suggestions_dismiss'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            if (_activeMention != null &&
                                !_activeMention!.hasAtPrefix) {
                              _dismissedPlainMentionStart =
                                  _activeMention!.start;
                            }
                            _activeMention = null;
                            _suggestions = const [];
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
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
                            horizontal: 14,
                            vertical: 9,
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
                                        : theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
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
    final surfaceColor = theme.colorScheme.surfaceContainerLowest;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleExitPop();
      },
      child: Scaffold(
        backgroundColor: surfaceColor,
        appBar: AppBar(
          backgroundColor: surfaceColor,
          leading: BackButton(onPressed: _handleExitPop),
          actions: [
            Focus(
              canRequestFocus: false,
              descendantsAreFocusable: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const ValueKey('note_undo_button'),
                    tooltip: 'Undo',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: const Icon(Icons.undo_rounded, size: 21),
                    onPressed: _canUndo ? _undo : null,
                  ),
                  IconButton(
                    key: const ValueKey('note_redo_button'),
                    tooltip: 'Redo',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: const Icon(Icons.redo_rounded, size: 21),
                    onPressed: _canRedo ? _redo : null,
                  ),
                  IconButton(
                    key: const ValueKey('note_pin_button'),
                    tooltip: _isPinned ? 'Unpin' : 'Pin',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: Icon(
                      _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 19,
                      color: _isPinned ? theme.colorScheme.primary : null,
                    ),
                    onPressed: () {
                      _hasUserEdited = true;
                      setState(() {
                        _isPinned = !_isPinned;
                        _hasPersistedDraft = false;
                      });
                      _scheduleAutoSave();
                    },
                  ),
                  IconButton(
                    tooltip: _isPreviewMode ? 'Edit' : 'Read links',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: Icon(
                      _isPreviewMode
                          ? Icons.edit_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                    onPressed: () =>
                        setState(() => _isPreviewMode = !_isPreviewMode),
                  ),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: _saving ? null : _deleteNote,
                    ),
                  IconButton(
                    key: const ValueKey('note_save_button'),
                    tooltip: 'Save',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: const Icon(Icons.check_rounded, size: 23),
                    onPressed: _saving ? null : _saveNote,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ],
        ),
        body: TextFieldTapRegion(
          child: Column(
            children: [
              Expanded(
                child: AdaptiveContent(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      context.isCompactPhone ? 14 : 20,
                      4,
                      context.isCompactPhone ? 14 : 20,
                      32,
                    ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const ValueKey('note_title_field'),
                        controller: _titleController,
                        focusNode: _titleFocusNode,
                        textCapitalization: TextCapitalization.sentences,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Title',
                          hintStyle: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.55),
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Focus(
                        canRequestFocus: false,
                        descendantsAreFocusable: false,
                        child: Row(
                          children: [
                            InkWell(
                              key: const ValueKey('note_category_selector'),
                              borderRadius: BorderRadius.circular(8),
                              onTap: _pickCategory,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme.onSurfaceVariant
                                            .withValues(alpha: 0.6),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _category,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      size: 16,
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '|',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                            ),
                            Text(
                              _hasPersistedDraft
                                  ? 'Saved'
                                  : _formatMetaTime(_lastUpdatedLocal),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Focus(
                        canRequestFocus: false,
                        descendantsAreFocusable: false,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (var i = 0; i < _anchors.length; i++)
                              InputChip(
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                backgroundColor:
                                    theme.colorScheme.primaryContainer,
                                side: BorderSide.none,
                                label: Text(
                                  _anchors[i].displayLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color:
                                        theme.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                deleteIconColor:
                                    theme.colorScheme.onPrimaryContainer,
                                onPressed: () => _jumpToAnchor(_anchors[i]),
                                onDeleted: () {
                                  final removed = _anchors[i];
                                  final kjvDb = ref.read(activeBibleDatabaseProvider);
                                  final detected = _detectAnchorsInFields(
                                    title: _titleController.text,
                                    body: _bodyController.text,
                                    kjvDb: kjvDb,
                                  );
                                  _hasUserEdited = true;
                                  _manualAnchors.remove(removed);
                                  if (detected.contains(removed)) {
                                    _dismissedAutoAnchors.add(removed);
                                  }
                                  setState(() {
                                    _anchors = _mergeAnchors(
                                      manual: _manualAnchors,
                                      detected: detected,
                                      dismissed: _dismissedAutoAnchors,
                                    );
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
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: Icon(
                                Icons.add_link,
                                size: 16,
                                color: linkColor,
                              ),
                              label: Text(
                                'Attach Verse',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: linkColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: _attachVerse,
                            ),
                          ],
                        ),
                      ),
                      Focus(
                        canRequestFocus: false,
                        descendantsAreFocusable: false,
                        child: (!_isPreviewMode && _cursorLinkMatch != null)
                            ? Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: Icon(
                                      Icons.open_in_new,
                                      size: 15,
                                      color: linkColor,
                                    ),
                                    label: Text(
                                      'Open ${_cursorLinkMatch!.anchor.displayLabel}',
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
                      const SizedBox(height: 10),
                      if (_isPreviewMode)
                        Container(
                          key: const ValueKey('note_body_preview'),
                          constraints: const BoxConstraints(minHeight: 300),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: _bodyController.text.trim().isEmpty
                              ? Text(
                                  'Nothing written yet.',
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : VerseLinkRichText(
                                  text: _bodyController.text,
                                  anchors: _anchors,
                                  books: _books,
                                  kjvDb: ref.read(activeBibleDatabaseProvider),
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 16,
                                    height: 1.65,
                                  ),
                                  onAnchorTap: _jumpToAnchor,
                                ),
                        )
                      else
                        TextField(
                          key: const ValueKey('note_body_field'),
                          controller: _bodyController,
                          focusNode: _bodyFocusNode,
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 14,
                          maxLines: null,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            height: 1.65,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Start writing...',
                            hintStyle: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 16,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.only(
                              top: 4,
                              bottom: 48,
                            ),
                          ),
                        ),
                    ],
                  ),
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
