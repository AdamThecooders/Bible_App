import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/responsive.dart';
import '../auth/auth_providers.dart';
import '../notes/notes_controller.dart';
import '../notes/sync/sync_service.dart';
import 'share_code_models.dart';
import 'share_code_repository.dart';

class ImportCodeScreen extends ConsumerStatefulWidget {
  const ImportCodeScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  ConsumerState<ImportCodeScreen> createState() => _ImportCodeScreenState();
}

class _ImportCodeScreenState extends ConsumerState<ImportCodeScreen> {
  late final TextEditingController _codeController;
  SharedPackPreview? _preview;
  bool _loading = false;
  bool _importing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode ?? '');
    if (widget.initialCode != null && widget.initialCode!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter a share code such as KJV-7X92-AB.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _preview = null;
    });

    try {
      final preview =
          await ref.read(shareCodeRepositoryProvider).previewCode(code);
      if (mounted) setState(() => _preview = preview);
    } on ShareCodeException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not load code: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _importPack() async {
    final preview = _preview;
    if (preview == null) return;
    final session = ref.read(authSessionProvider);

    setState(() {
      _importing = true;
      _error = null;
    });

    try {
      final count = await ref.read(shareCodeRepositoryProvider).importCode(
            code: preview.code,
            targetOwnerId: session?.userId,
          );
      await ref.read(syncServiceProvider.notifier).syncNow();
      ref.read(selectedNoteCategoryProvider.notifier).state = 'Imported';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported $count note(s) offline with verse links preserved.',
          ),
        ),
      );
      context.go('/notes');
    } on ShareCodeException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(title: const Text('Import Note Code')),
      body: AdaptiveContent(
        child: ListView(
          padding: EdgeInsets.all(context.pagePadding),
          children: [
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Share Code',
              hintText: 'KJV-XXXX-XX',
              prefixIcon: Icon(Icons.download_for_offline_outlined),
            ),
            onSubmitted: (_) => _lookup(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.search),
            label: Text(_loading ? 'Looking up...' : 'Preview'),
            onPressed: _loading ? null : _lookup,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (preview != null) ...[
            const SizedBox(height: 20),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${preview.code} • ${preview.items.length} note(s)',
                      style: TextStyle(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final item in preview.items)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(item.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.body.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            item.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (item.anchors.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 6,
                            children: [
                              for (final a in item.anchors)
                                Chip(
                                  label: Text(a.displayLabel),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.save_alt),
              label: Text(
                _importing
                    ? 'Importing...'
                    : 'Import ${preview.items.length} Note(s) Offline',
              ),
              onPressed: _importing ? null : _importPack,
            ),
          ],
        ],
      ),
      ),
    );
  }
}
