import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../auth/auth_providers.dart';
import '../friends/friends_models.dart';
import '../friends/friends_repository.dart';
import '../profile/profile_repository.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

class ChatsTab extends ConsumerStatefulWidget {
  const ChatsTab({super.key});

  @override
  ConsumerState<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends ConsumerState<ChatsTab> {
  bool _openingDm = false;

  Future<void> _showStartDmSheet() async {
    final friends = ref.read(acceptedFriendsProvider);
    if (friends.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a friend first in the Friends tab to start a DM.'),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<PublicProfile>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Start Direct Message',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: friends.length,
                itemBuilder: (_, index) {
                  final entry = friends[index];
                  return ListTile(
                    leading: CircleAvatar(child: Text(entry.profile.initials)),
                    title: Text(entry.profile.displayName),
                    subtitle: entry.profile.bio.isNotEmpty
                        ? Text(
                            entry.profile.bio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : null,
                    onTap: () => Navigator.of(ctx).pop(entry.profile),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (selected == null || !mounted) return;
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    setState(() => _openingDm = true);
    try {
      final myProfile = await ref.read(currentUserProfileProvider.future);
      final me = myProfile != null
          ? PublicProfile.fromUserProfile(myProfile)
          : PublicProfile(uid: session.userId, displayName: session.displayName);
      final conv = await ref.read(chatRepositoryProvider).openOrCreateDm(
            currentUser: me,
            friend: selected,
          );
      if (mounted) {
        context.push('/chat/${conv.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _openingDm = false);
    }
  }

  String _formatTime(DateTime utcTime) {
    final local = utcTime.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[local.month - 1]} ${local.day}';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null) return const SizedBox.shrink();

    final isOnline = ref.watch(isOnlineProvider);
    final convsAsync = ref.watch(conversationsStreamProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!isOnline)
          Card(
            color: theme.colorScheme.errorContainer,
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.wifi_off, color: theme.colorScheme.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Offline — reconnect to send or receive real-time messages.',
                      style: TextStyle(color: theme.colorScheme.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.chat_outlined),
                label: const Text('New DM'),
                onPressed: (!isOnline || _openingDm) ? null : _showStartDmSheet,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('New Group'),
                onPressed:
                    isOnline ? () => context.push('/chat/new-group') : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        convsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(
            'Could not load chats: $e',
            style: TextStyle(color: theme.colorScheme.error),
          ),
          data: (conversations) {
            if (conversations.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No conversations yet',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Start a 1-on-1 direct message with a friend or create a Group Chat to share verses and study notes together.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: [
                for (final conv in conversations)
                  _buildConversationTile(context, conv, session.userId),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildConversationTile(
    BuildContext context,
    ChatConversation conv,
    String myUid,
  ) {
    final theme = Theme.of(context);
    final title = conv.displayTitleFor(myUid);
    final unread = conv.hasUnreadFor(myUid);
    final preview = conv.lastMessageText.isEmpty
        ? (conv.isGroup
            ? '${conv.memberIds.length} members'
            : 'Say hello and share a verse')
        : conv.lastMessageText;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: conv.isGroup
              ? theme.colorScheme.secondaryContainer
              : theme.colorScheme.primaryContainer,
          child: conv.isGroup
              ? Icon(
                  Icons.groups_outlined,
                  color: theme.colorScheme.onSecondaryContainer,
                )
              : Text(
                  PublicProfile(uid: '', displayName: title).initials,
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            Text(
              _formatTime(conv.lastMessageAt),
              style: theme.textTheme.labelSmall?.copyWith(
                color: unread
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: unread ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
        subtitle: Row(
          children: [
            Expanded(
              child: Text(
                preview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                  color: unread
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (unread)
              Container(
                margin: const EdgeInsets.only(left: 8),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        onTap: () => context.push('/chat/${conv.id}'),
      ),
    );
  }
}
