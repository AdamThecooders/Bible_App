import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_providers.dart';
import 'share_code_models.dart';
import 'share_code_repository.dart';

class ShareNotesScreen extends ConsumerStatefulWidget {
  const ShareNotesScreen({super.key});

  @override
  ConsumerState<ShareNotesScreen> createState() => _ShareNotesScreenState();
}

class _ShareNotesScreenState extends ConsumerState<ShareNotesScreen> {
  final _titleController = TextEditingController();
  final Set<String> _selectedIds = {};
  List<NoteWithAnchors>? _notes;
  List<ShareCodeSummary> _existingCodes = const [];
  bool _isPublic = false;
  bool _loadingNotes = true;
  bool _generating = false;
  ShareCodeSummary? _generated;
  bool _viewingExisting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final session = ref.read(authSessionProvider);
    final notesFuture = ref.read(appDatabaseProvider).getAllActiveNotes();
    final codesFuture = session == null
        ? Future.value(const <ShareCodeSummary>[])
        : ref
            .read(shareCodeRepositoryProvider)
            .listMyCodes(session.userId)
            .catchError((_) => const <ShareCodeSummary>[]);

    final notes = await notesFuture;
    final codes = await codesFuture;
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _existingCodes = codes;
      _selectedIds.removeWhere(
        (id) => notes.every((n) => n.note.id != id) ||
            _existingPackFor(notes.firstWhere((n) => n.note.id == id)) != null,
      );
      _loadingNotes = false;
    });
  }

  ShareCodeSummary? _existingPackFor(NoteWithAnchors item) {
    final sig = noteContentSignature(
      title: item.note.title,
      body: item.note.body,
      category: item.note.category,
    );
    for (final pack in _existingCodes) {
      if (pack.containsNote(item.note.id, contentSignature: sig)) {
        return pack;
      }
    }
    return null;
  }

  Future<void> _generate() async {
    final session = ref.read(authSessionProvider);
    if (session == null || _notes == null) return;

    final selected = _notes!
        .where(
          (n) =>
              _selectedIds.contains(n.note.id) && _existingPackFor(n) == null,
        )
        .toList();
    if (selected.isEmpty) {
      setState(() => _error = 'Select at least one unshared note to package.');
      return;
    }

    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final created = await ref.read(shareCodeRepositoryProvider).generateCode(
            ownerId: session.userId,
            notes: selected,
            title: _titleController.text.trim().isEmpty
                ? (selected.length == 1
                    ? (selected.first.note.title.trim().isEmpty
                        ? 'Untitled Draft'
                        : selected.first.note.title)
                    : 'Study Pack (${selected.length} notes)')
                : _titleController.text.trim(),
            isPublic: _isPublic,
          );
      ref.invalidate(myShareCodesProvider);
      if (mounted) {
        setState(() {
          _existingCodes = [created, ..._existingCodes];
          _selectedIds.clear();
          _generated = created;
          _viewingExisting = false;
        });
      }
    } on ShareCodeException catch (e) {
      await _loadNotes();
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to generate code: $e');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _shareViaOs(ShareCodeSummary summary) async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Import my KJV Bible study notes ("${summary.title}") with code: ${summary.code}',
        subject: 'KJV Bible Study Notes Code',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Share Notes via Code')),
      body: _loadingNotes
          ? const Center(child: CircularProgressIndicator())
          : _generated != null
              ? _buildGeneratedView(theme, _generated!)
              : _buildSelectionView(theme),
    );
  }

  Widget _buildGeneratedView(ThemeData theme, ShareCodeSummary summary) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_viewingExisting) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Existing share code — each note can only have one share code. Manage or delete codes in Profile.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  Icons.qr_code_2_rounded,
                  size: 48,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(height: 10),
                Text(
                  summary.code,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${summary.title} • ${summary.noteCount} note(s) • ${summary.isPublic ? "Public" : "Private"}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy Code'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: summary.code));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Copied ${summary.code}')),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('Share'),
                onPressed: () => _shareViaOs(summary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: () {
            setState(() {
              _generated = null;
              _viewingExisting = false;
              _selectedIds.clear();
              _titleController.clear();
              _error = null;
            });
            _loadNotes();
          },
          child: Text(
            _viewingExisting ? 'Back to Notes' : 'Share Other Notes',
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionView(ThemeData theme) {
    final notes = _notes ?? const <NoteWithAnchors>[];
    if (notes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'You have no notes to share yet. Create a study note first.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    final hasUnsharedNotes = notes.any((n) => _existingPackFor(n) == null);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleController,
                enabled: hasUnsharedNotes,
                decoration: const InputDecoration(
                  labelText: 'Pack Title (optional)',
                  hintText: 'e.g., Psalms of Comfort',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Public Visibility'),
                subtitle: Text(
                  _isPublic
                      ? 'Visible on your profile to friends (Rule 5).'
                      : 'Private — only people with the exact code can import.',
                ),
                value: _isPublic,
                onChanged: hasUnsharedNotes
                    ? (v) => setState(() => _isPublic = v)
                    : null,
              ),
              if (!hasUnsharedNotes)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Every note already has a share code. Tap a note below to view or copy its code, or manage codes in Profile.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final item = notes[index];
              final existingPack = _existingPackFor(item);
              if (existingPack != null) {
                final displayTitle = item.note.title.trim().isEmpty
                    ? 'Untitled Draft'
                    : item.note.title;
                return ListTile(
                  leading: Icon(
                    Icons.qr_code_2,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(displayTitle),
                  subtitle: Text(
                    'Code: ${existingPack.code} • ${existingPack.isPublic ? "Public" : "Private"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: TextButton(
                    onPressed: () => setState(() {
                      _generated = existingPack;
                      _viewingExisting = true;
                      _error = null;
                    }),
                    child: const Text('View Code'),
                  ),
                  onTap: () => setState(() {
                    _generated = existingPack;
                    _viewingExisting = true;
                    _error = null;
                  }),
                );
              }

              final checked = _selectedIds.contains(item.note.id);
              final displayTitle = item.note.title.trim().isEmpty
                  ? 'Untitled Draft'
                  : item.note.title;
              return CheckboxListTile(
                value: checked,
                title: Text(displayTitle),
                subtitle: Text(
                  item.anchors.isEmpty
                      ? item.note.category
                      : '${item.note.category} • ${item.anchors.map((a) => a.displayLabel).join(", ")}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selectedIds.add(item.note.id);
                    } else {
                      _selectedIds.remove(item.note.id);
                    }
                  });
                },
              );
            },
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.qr_code_2),
                label: Text(
                  _generating
                      ? 'Generating...'
                      : 'Generate Share Code (${_selectedIds.length})',
                ),
                onPressed: (_generating || !hasUnsharedNotes) ? null : _generate,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
