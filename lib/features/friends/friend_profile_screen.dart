import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../auth/auth_providers.dart';
import '../chat/chat_repository.dart';
import '../notes/notes_controller.dart';
import '../notes/sync/sync_service.dart';
import '../profile/profile_repository.dart';
import '../share_codes/share_code_models.dart';
import '../share_codes/share_code_repository.dart';
import 'friends_models.dart';
import 'friends_repository.dart';

/// Friend Profile screen (Module 8) displaying non-PII profile details,
/// DM shortcut, friendship controls, and ONLY Public note codes (Rule 5).
class FriendProfileScreen extends ConsumerStatefulWidget {
  const FriendProfileScreen({super.key, required this.friendUid});

  final String friendUid;

  @override
  ConsumerState<FriendProfileScreen> createState() =>
      _FriendProfileScreenState();
}

class _FriendProfileScreenState extends ConsumerState<FriendProfileScreen> {
  String? _importingCode;
  bool _busyAction = false;

  Future<void> _importPublicCode(ShareCodeSummary code) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    setState(() => _importingCode = code.code);
    try {
      final count = await ref.read(shareCodeRepositoryProvider).importCode(
            code: code.code,
            targetOwnerId: session.userId,
          );
      await ref.read(syncServiceProvider.notifier).syncNow();
      ref.read(selectedNoteCategoryProvider.notifier).state = 'Imported';
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Imported $count note(s) offline with verse links preserved.',
            ),
            action: SnackBarAction(
              label: 'View Notes',
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                context.go('/notes');
              },
            ),
          ),
        );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _importingCode = null);
    }
  }

  Future<void> _openDm(PublicProfile friend) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() => _busyAction = true);
    try {
      final myProfile = await ref.read(currentUserProfileProvider.future);
      final me = myProfile != null
          ? PublicProfile.fromUserProfile(myProfile)
          : PublicProfile(uid: session.userId, displayName: session.displayName);
      final conv = await ref.read(chatRepositoryProvider).openOrCreateDm(
            currentUser: me,
            friend: friend,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        context.push('/chat/${conv.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _runFriendAction(Future<void> Function() action, String msg) async {
    setState(() => _busyAction = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isOnline = ref.watch(isOnlineProvider);
    final profileAsync = ref.watch(friendProfileProvider(widget.friendUid));
    final codesAsync = ref.watch(friendPublicCodesProvider(widget.friendUid));
    final relationships =
        ref.watch(relationshipsStreamProvider).valueOrNull ?? const <FriendEntry>[];
    FriendEntry? relation;
    for (final e in relationships) {
      if (e.profile.uid == widget.friendUid) {
        relation = e;
        break;
      }
    }

    final theme = Theme.of(context);
    final myUid = session.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reader Profile'),
        actions: [
          if (widget.friendUid != myUid)
            PopupMenuButton<String>(
              enabled: isOnline && !_busyAction,
              onSelected: (value) async {
                final repo = ref.read(friendsRepositoryProvider);
                if (value == 'remove' && relation != null) {
                  await _runFriendAction(
                    () => repo.removeOrDeclineFriendship(
                      pairId: relation!.friendship.pairId,
                    ),
                    'Friend removed.',
                  );
                } else if (value == 'block') {
                  await _runFriendAction(
                    () => repo.blockUser(
                      currentUid: myUid,
                      targetUid: widget.friendUid,
                    ),
                    'Reader blocked.',
                  );
                } else if (value == 'unblock' && relation != null) {
                  await _runFriendAction(
                    () => repo.unblockUser(
                      pairId: relation!.friendship.pairId,
                      currentUid: myUid,
                    ),
                    'Reader unblocked.',
                  );
                }
              },
              itemBuilder: (_) => [
                if (relation?.friendship.status == FriendshipStatus.accepted)
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove Friend'),
                  ),
                if (relation?.friendship.isBlockedByMe(myUid) == true)
                  const PopupMenuItem(
                    value: 'unblock',
                    child: Text('Unblock Reader'),
                  )
                else if (relation?.friendship.isBlockedByOther(myUid) != true)
                  const PopupMenuItem(
                    value: 'block',
                    child: Text('Block Reader'),
                  ),
              ],
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load profile: $e')),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('Reader profile not found.'));
          }

          final isFriend =
              relation?.friendship.status == FriendshipStatus.accepted;
          final isIncoming =
              relation?.friendship.isIncomingFor(myUid) == true;
          final isOutgoing =
              relation?.friendship.isOutgoingFor(myUid) == true;
          final isBlockedByMe =
              relation?.friendship.isBlockedByMe(myUid) == true;
          final isBlockedByOther =
              relation?.friendship.isBlockedByOther(myUid) == true;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(friendProfileProvider(widget.friendUid));
              ref.invalidate(friendPublicCodesProvider(widget.friendUid));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: theme.colorScheme.primaryContainer,
                              child: Text(
                                profile.initials,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.displayName,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (profile.bio.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        profile.bio,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (widget.friendUid != myUid)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (isFriend)
                                FilledButton.icon(
                                  icon: const Icon(Icons.chat_bubble_outline),
                                  label: const Text('Message'),
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _openDm(profile),
                                ),
                              if (isIncoming) ...[
                                FilledButton.icon(
                                  icon: const Icon(Icons.check),
                                  label: const Text('Accept Request'),
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _runFriendAction(
                                            () => ref
                                                .read(friendsRepositoryProvider)
                                                .acceptFriendRequest(
                                                  pairId: relation!
                                                      .friendship.pairId,
                                                  currentUid: myUid,
                                                ),
                                            'Friend request accepted.',
                                          ),
                                ),
                                OutlinedButton(
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _runFriendAction(
                                            () => ref
                                                .read(friendsRepositoryProvider)
                                                .removeOrDeclineFriendship(
                                                  pairId: relation!
                                                      .friendship.pairId,
                                                ),
                                            'Friend request declined.',
                                          ),
                                  child: const Text('Decline'),
                                ),
                              ] else if (isOutgoing)
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.hourglass_top),
                                  label: const Text('Cancel Request'),
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _runFriendAction(
                                            () => ref
                                                .read(friendsRepositoryProvider)
                                                .removeOrDeclineFriendship(
                                                  pairId: relation!
                                                      .friendship.pairId,
                                                ),
                                            'Friend request cancelled.',
                                          ),
                                )
                              else if (isBlockedByMe)
                                OutlinedButton(
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _runFriendAction(
                                            () => ref
                                                .read(friendsRepositoryProvider)
                                                .unblockUser(
                                                  pairId: relation!
                                                      .friendship.pairId,
                                                  currentUid: myUid,
                                                ),
                                            'Reader unblocked.',
                                          ),
                                  child: const Text('Unblock'),
                                )
                              else if (!isFriend && !isBlockedByOther)
                                FilledButton.icon(
                                  icon: const Icon(Icons.person_add_outlined),
                                  label: const Text('Add Friend'),
                                  onPressed: (!isOnline || _busyAction)
                                      ? null
                                      : () => _runFriendAction(
                                            () => ref
                                                .read(friendsRepositoryProvider)
                                                .sendFriendRequest(
                                                  currentUid: myUid,
                                                  targetUid: widget.friendUid,
                                                ),
                                            'Friend request sent.',
                                          ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Public Study Note Codes',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Only codes marked Public are visible here. Private codes stay hidden.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                if (isBlockedByMe || isBlockedByOther)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Note codes are hidden while blocked.'),
                    ),
                  )
                else
                  codesAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text('Could not load public codes: $e'),
                    data: (codes) {
                      if (codes.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              '${profile.displayName} has not published any Public note codes yet.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: [
                          for (final code in codes)
                            Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            code.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const Chip(
                                          label: Text('Public'),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${code.code} • ${code.noteCount} note(s)',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        OutlinedButton.icon(
                                          icon: const Icon(
                                            Icons.visibility_outlined,
                                            size: 18,
                                          ),
                                          label: const Text('Preview'),
                                          onPressed: isOnline
                                              ? () => context.push(
                                                    '/import-code?code=${Uri.encodeComponent(code.code)}',
                                                  )
                                              : null,
                                        ),
                                        const SizedBox(width: 8),
                                        FilledButton.tonalIcon(
                                          icon: _importingCode == code.code
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.download_for_offline_outlined,
                                                  size: 18,
                                                ),
                                          label: Text(
                                            _importingCode == code.code
                                                ? 'Importing...'
                                                : 'Import',
                                          ),
                                          onPressed: (!isOnline ||
                                                  _importingCode != null)
                                              ? null
                                              : () => _importPublicCode(code),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
