import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/database_providers.dart';
import '../../core/database/kjv_database.dart';
import '../../core/routing/auth_gate.dart';
import '../../core/theme/responsive.dart';
import '../../core/verse_link/verse_anchor.dart';
import '../auth/auth_providers.dart';
import '../bible_reader/bible_reader_controller.dart';
import '../friends/friends_models.dart';
import '../friends/friends_repository.dart';
import '../search/scripture_picker_sheet.dart';
import '../share_codes/share_code_models.dart';
import '../share_codes/share_code_repository.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _messageController = TextEditingController();
  bool _sending = false;
  String? _lastMarkedMessageId;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _maybeMarkRead(
    ChatConversation? conv,
    List<ChatMessage> messages,
    String myUid,
    bool isOnline,
  ) {
    if (!isOnline || conv == null) return;
    final latestId = messages.isNotEmpty ? messages.first.id : conv.id;
    if (_lastMarkedMessageId == latestId) return;
    if (!conv.hasUnreadFor(myUid) && conv.lastReadAt[myUid] != null) return;

    _lastMarkedMessageId = latestId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chatRepositoryProvider).markConversationRead(
            conversationId: widget.conversationId,
            userId: myUid,
          );
    });
  }

  Future<void> _sendText() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    try {
      await ref.read(chatRepositoryProvider).sendTextMessage(
            conversationId: widget.conversationId,
            senderId: session.userId,
            senderName: session.displayName,
            text: text,
          );
      _messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _shareVerse() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    final anchor = await ScripturePickerSheet.show(
      context,
      allowVerseRange: true,
      title: 'Share KJV Passage',
    );
    if (anchor == null || !mounted) return;

    final caption = _messageController.text.trim();
    setState(() => _sending = true);
    try {
      await ref.read(chatRepositoryProvider).sendVerseMessage(
            conversationId: widget.conversationId,
            senderId: session.userId,
            senderName: session.displayName,
            anchor: anchor,
            caption: caption,
          );
      _messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _shareNoteCode() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    List<ShareCodeSummary> codes;
    try {
      codes = await ref
          .read(shareCodeRepositoryProvider)
          .listMyCodes(session.userId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load your share codes: $e')),
        );
      }
      return;
    }

    if (!mounted) return;
    final chosen = await showModalBottomSheet<ShareCodeSummary>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Share a Study Note Code',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Code'),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push('/share');
                    },
                  ),
                ],
              ),
            ),
            if (codes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'You have not generated any share codes yet. Tap "New Code" to package study notes.',
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: codes.length,
                  itemBuilder: (_, index) {
                    final c = codes[index];
                    return ListTile(
                      leading: const Icon(Icons.qr_code_2),
                      title: Text(c.title),
                      subtitle: Text(
                        '${c.code} • ${c.noteCount} note(s) • ${c.isPublic ? "Public" : "Private"}',
                      ),
                      onTap: () => Navigator.of(ctx).pop(c),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );

    if (chosen == null || !mounted) return;
    final caption = _messageController.text.trim();
    setState(() => _sending = true);
    try {
      await ref.read(chatRepositoryProvider).sendShareCodeMessage(
            conversationId: widget.conversationId,
            senderId: session.userId,
            senderName: session.displayName,
            code: chosen,
            caption: caption,
          );
      _messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showAttachMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
              title: const Text('Share Bible Verse'),
              subtitle: const Text(
                'Pick a KJV verse or passage that opens directly in the Reader.',
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _shareVerse();
              },
            ),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.qr_code_2)),
              title: const Text('Share Study Note Code'),
              subtitle: const Text(
                'Drop one of your KJV share codes for one-tap preview & import.',
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _shareNoteCode();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _openAnchorInReader(VerseAnchor anchor) async {
    await ref.read(bibleReaderControllerProvider.notifier).openAnchor(anchor);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    context.go('/bible');
  }

  Future<void> _showGroupInfoSheet(ChatConversation conv) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final isOnline = ref.read(isOnlineProvider);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      conv.title,
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Rename Group',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: isOnline
                        ? () {
                            Navigator.of(ctx).pop();
                            _promptRenameGroup(conv);
                          }
                        : null,
                  ),
                ],
              ),
              Text(
                '${conv.memberIds.length} participant(s)',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      label: const Text('Add Friends'),
                      onPressed: isOnline
                          ? () {
                              Navigator.of(ctx).pop();
                              _promptAddMembers(conv);
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.exit_to_app),
                      label: const Text('Leave Group'),
                      onPressed: isOnline
                          ? () {
                              Navigator.of(ctx).pop();
                              _confirmLeaveGroup(conv);
                            }
                          : null,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: conv.memberIds.length,
                  itemBuilder: (_, index) {
                    final uid = conv.memberIds[index];
                    final name = conv.memberNames[uid] ?? 'Reader';
                    final isMe = uid == session.userId;
                    final isCreator = uid == conv.createdBy;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        child: Text(
                          PublicProfile(uid: uid, displayName: name).initials,
                        ),
                      ),
                      title: Text(isMe ? '$name (You)' : name),
                      trailing: isCreator
                          ? const Chip(
                              label: Text('Organizer'),
                              visualDensity: VisualDensity.compact,
                            )
                          : null,
                      onTap: isMe
                          ? null
                          : () {
                              Navigator.of(ctx).pop();
                              context.push('/friends/$uid');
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

  Future<void> _promptRenameGroup(ChatConversation conv) async {
    final controller = TextEditingController(text: conv.title);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Group'),
        content: TextField(
          controller: controller,
          maxLength: 80,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Group Name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName == null || newName.isEmpty || newName == conv.title) return;
    try {
      await ref.read(chatRepositoryProvider).renameGroup(
            conversationId: conv.id,
            newTitle: newName,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _promptAddMembers(ChatConversation conv) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final friends = ref.read(acceptedFriendsProvider);
    final candidates = friends
        .where((f) => !conv.memberIds.contains(f.profile.uid))
        .toList(growable: false);

    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All of your accepted friends are already in this group.'),
        ),
      );
      return;
    }

    final selected = <String>{};
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Add Friends to Group'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: candidates.length,
              itemBuilder: (_, idx) {
                final c = candidates[idx];
                return CheckboxListTile(
                  value: selected.contains(c.profile.uid),
                  title: Text(c.profile.displayName),
                  onChanged: (v) => setDialogState(() {
                    if (v == true) {
                      selected.add(c.profile.uid);
                    } else {
                      selected.remove(c.profile.uid);
                    }
                  }),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || selected.isEmpty) return;
    final toAdd = candidates
        .where((c) => selected.contains(c.profile.uid))
        .map((c) => c.profile)
        .toList(growable: false);
    try {
      await ref.read(chatRepositoryProvider).addGroupMembers(
            conversationId: conv.id,
            actorId: session.userId,
            actorName: session.displayName,
            newMembers: toAdd,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _confirmLeaveGroup(ChatConversation conv) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Group Chat?'),
        content: Text('You will leave "${conv.title}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(chatRepositoryProvider).leaveGroup(
            conversationId: conv.id,
            userId: session.userId,
            actorName: session.displayName,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  String _lookupKjvSnippet(KjvDatabase db, VerseAnchor anchor) {
    final verses = db.getChapterVerses(anchor.bookId, anchor.chapter);
    if (verses.isEmpty) return '';
    if (anchor.isChapterOnly) {
      return verses.first.text;
    }
    final end = anchor.verseEnd ?? anchor.verseStart;
    final matched = verses
        .where((v) => v.verse >= anchor.verseStart && v.verse <= end)
        .take(3)
        .map((v) => '${v.verse} ${v.text}')
        .join(' ');
    return matched;
  }

  String _formatClock(DateTime utcTime) {
    final local = utcTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isOnline = ref.watch(isOnlineProvider);
    final convAsync =
        ref.watch(conversationStreamProvider(widget.conversationId));
    final messagesAsync =
        ref.watch(messagesStreamProvider(widget.conversationId));
    final kjvDb = ref.watch(activeBibleDatabaseProvider);
    final theme = Theme.of(context);

    final conv = convAsync.valueOrNull;
    final messages = messagesAsync.valueOrNull ?? const <ChatMessage>[];
    _maybeMarkRead(conv, messages, session.userId, isOnline);

    final title = conv?.displayTitleFor(session.userId) ?? 'Chat';
    final otherDmUid = conv?.otherDmUserId(session.userId);

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: conv == null
              ? null
              : () {
                  if (conv.isGroup) {
                    _showGroupInfoSheet(conv);
                  } else if (otherDmUid != null) {
                    context.push('/friends/$otherDmUid');
                  }
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (conv != null)
                Text(
                  conv.isGroup
                      ? '${conv.memberIds.length} members • Tap for info'
                      : 'Direct Message • Tap for profile',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          if (conv != null && conv.isGroup)
            IconButton(
              tooltip: 'Group Info',
              icon: const Icon(Icons.group_outlined),
              onPressed: () => _showGroupInfoSheet(conv),
            )
          else if (otherDmUid != null)
            IconButton(
              tooltip: 'Friend Profile',
              icon: const Icon(Icons.person_outline),
              onPressed: () => context.push('/friends/$otherDmUid'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (!isOnline)
            Container(
              width: double.infinity,
              color: theme.colorScheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                'Offline — reconnect to send messages. Shared Bible verse cards still open offline.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          Expanded(
            child: AdaptiveContent(
              child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Could not load messages: $e'),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No messages yet. Say hello or tap + to share a KJV Bible verse or study note code!',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final msg = items[index];
                    return _buildMessageItem(
                      context,
                      msg: msg,
                      conv: conv,
                      myUid: session.userId,
                      kjvDb: kjvDb,
                    );
                  },
                );
              },
            ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: AdaptiveContent(
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Share Verse or Note Code',
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed:
                          (!isOnline || _sending) ? null : _showAttachMenu,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        enabled: isOnline && !_sending,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Write a message...',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        onSubmitted: (_) {
                          if (isOnline && !_sending) _sendText();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: 'Send',
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      onPressed: (!isOnline || _sending) ? null : _sendText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(
    BuildContext context, {
    required ChatMessage msg,
    required ChatConversation? conv,
    required String myUid,
    required KjvDatabase kjvDb,
  }) {
    final theme = Theme.of(context);

    if (msg.type == ChatMessageType.system) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              msg.text,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    final isMine = msg.senderId == myUid;
    final bubbleColor = isMine
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerHigh;
    final textColor = isMine
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;
    final seen = conv?.isMessageSeenByOther(msg, myUid) ?? false;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.sizeOf(context).width * 0.8).clamp(0.0, 520.0),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMine && (conv?.isGroup ?? false))
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    msg.senderName,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              if (msg.type == ChatMessageType.verse && msg.verseAnchor != null)
                _buildVerseCard(context, msg.verseAnchor!, kjvDb),
              if (msg.type == ChatMessageType.shareCode &&
                  msg.shareCode != null)
                _buildShareCodeCard(context, msg),
              if (msg.text.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(
                    top: msg.type == ChatMessageType.text ? 0 : 6,
                  ),
                  child: Text(
                    msg.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatClock(msg.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: textColor.withValues(alpha: 0.72),
                      fontSize: 10,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.isPending
                          ? Icons.schedule
                          : (seen ? Icons.done_all : Icons.check),
                      size: 13,
                      color: seen
                          ? theme.colorScheme.primary
                          : textColor.withValues(alpha: 0.72),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerseCard(
    BuildContext context,
    VerseAnchor anchor,
    KjvDatabase kjvDb,
  ) {
    final theme = Theme.of(context);
    final snippet = _lookupKjvSnippet(kjvDb, anchor);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openAnchorInReader(anchor),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      anchor.displayLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.open_in_new,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
              if (snippet.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  snippet,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareCodeCard(BuildContext context, ChatMessage msg) {
    final theme = Theme.of(context);
    final code = msg.shareCode!;
    final title = msg.shareCodeTitle ?? 'Shared Study Notes';
    final count = msg.shareCodeNoteCount;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.qr_code_2,
                  size: 18,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              count != null ? '$code • $count note(s)' : code,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.download_for_offline_outlined, size: 16),
              label: const Text('Preview & Import'),
              onPressed: () {
                final target = '/import-code?code=${Uri.encodeComponent(code)}';
                if (guardOnlineAction(
                  context,
                  ref,
                  intendedRoute: target,
                  featureName: 'Note Code Import',
                )) {
                  context.push(target);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
