import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../auth/auth_providers.dart';
import '../chat/chat_repository.dart';
import '../profile/profile_repository.dart';
import 'friends_models.dart';
import 'friends_repository.dart';

class FriendsTab extends ConsumerStatefulWidget {
  const FriendsTab({super.key});

  @override
  ConsumerState<FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends ConsumerState<FriendsTab> {
  final _searchController = TextEditingController();
  List<PublicProfile> _searchResults = const [];
  bool _searching = false;
  bool _hasSearched = false;
  String? _searchError;
  String? _busyUid;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _searchResults = const [];
        _hasSearched = false;
        _searchError = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _hasSearched = true;
    });

    try {
      final results = await ref.read(friendsRepositoryProvider).searchUsers(
            query: query,
            excludeUid: session.userId,
          );
      if (mounted) {
        setState(() => _searchResults = results);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _searchError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _sendRequest(String targetUid) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() => _busyUid = targetUid);
    try {
      await ref.read(friendsRepositoryProvider).sendFriendRequest(
            currentUid: session.userId,
            targetUid: targetUid,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Friend request sent.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  Future<void> _acceptRequest(FriendEntry entry) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() => _busyUid = entry.profile.uid);
    try {
      await ref.read(friendsRepositoryProvider).acceptFriendRequest(
            pairId: entry.friendship.pairId,
            currentUid: session.userId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You and ${entry.profile.displayName} are now friends.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  Future<void> _removeOrDecline(String pairId, String targetUid, String message) async {
    setState(() => _busyUid = targetUid);
    try {
      await ref
          .read(friendsRepositoryProvider)
          .removeOrDeclineFriendship(pairId: pairId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  Future<void> _unblock(FriendEntry entry) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() => _busyUid = entry.profile.uid);
    try {
      await ref.read(friendsRepositoryProvider).unblockUser(
            pairId: entry.friendship.pairId,
            currentUid: session.userId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unblocked ${entry.profile.displayName}.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  Future<void> _openDm(PublicProfile friend) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() => _busyUid = friend.uid);
    try {
      final profile = await ref.read(currentUserProfileProvider.future);
      final me = profile != null
          ? PublicProfile.fromUserProfile(profile)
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
      if (mounted) setState(() => _busyUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null) return const SizedBox.shrink();

    final isOnline = ref.watch(isOnlineProvider);
    final relationshipsAsync = ref.watch(relationshipsStreamProvider);
    final relationships = relationshipsAsync.valueOrNull ?? const <FriendEntry>[];
    final byOtherUid = {
      for (final e in relationships) e.profile.uid: e,
    };

    final incoming = relationships
        .where((e) => e.friendship.isIncomingFor(session.userId))
        .toList(growable: false);
    final outgoing = relationships
        .where((e) => e.friendship.isOutgoingFor(session.userId))
        .toList(growable: false);
    final friends = relationships
        .where((e) => e.friendship.status == FriendshipStatus.accepted)
        .toList(growable: false);
    final blockedByMe = relationships
        .where((e) => e.friendship.isBlockedByMe(session.userId))
        .toList(growable: false);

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
                      'Offline',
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
              child: TextField(
                controller: _searchController,
                enabled: isOnline,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _runSearch(),
                decoration: InputDecoration(
                  hintText: 'Search name or email',
                  prefixIcon: const Icon(Icons.person_search_outlined, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchResults = const [];
                              _hasSearched = false;
                              _searchError = null;
                            });
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: (!isOnline || _searching) ? null : _runSearch,
              child: _searching
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Find'),
            ),
          ],
        ),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _searchError!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        if (_hasSearched && !_searching) ...[
          const SizedBox(height: 12),
          Text(
            'Search Results',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          if (_searchResults.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No readers found',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final profile in _searchResults)
              _buildSearchResultTile(
                context,
                profile: profile,
                existing: byOtherUid[profile.uid],
                myUid: session.userId,
                isOnline: isOnline,
              ),
          const Divider(height: 24),
        ],
        if (relationshipsAsync.isLoading && relationships.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (relationshipsAsync.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Could not load friends: ${relationshipsAsync.error}',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        if (incoming.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Incoming Requests (${incoming.length})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final entry in incoming)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(child: Text(entry.profile.initials)),
                title: Text(entry.profile.displayName),
                subtitle: entry.profile.bio.isNotEmpty
                    ? Text(
                        entry.profile.bio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                onTap: () => context.push('/friends/${entry.profile.uid}'),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Decline',
                      icon: const Icon(Icons.close),
                      onPressed: (!isOnline || _busyUid == entry.profile.uid)
                          ? null
                          : () => _removeOrDecline(
                                entry.friendship.pairId,
                                entry.profile.uid,
                                'Friend request declined.',
                              ),
                    ),
                    FilledButton(
                      onPressed: (!isOnline || _busyUid == entry.profile.uid)
                          ? null
                          : () => _acceptRequest(entry),
                      child: const Text('Accept'),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (outgoing.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Sent Requests (${outgoing.length})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final entry in outgoing)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(child: Text(entry.profile.initials)),
                title: Text(entry.profile.displayName),
                subtitle: const Text('Pending acceptance'),
                trailing: TextButton(
                  onPressed: (!isOnline || _busyUid == entry.profile.uid)
                      ? null
                      : () => _removeOrDecline(
                            entry.friendship.pairId,
                            entry.profile.uid,
                            'Friend request cancelled.',
                          ),
                  child: const Text('Cancel'),
                ),
              ),
            ),
        ],
        const SizedBox(height: 14),
        Text(
          'My Friends (${friends.length})',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (friends.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No friends yet',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final entry in friends)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    entry.profile.initials,
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                title: Text(entry.profile.displayName),
                subtitle: entry.profile.bio.isNotEmpty
                    ? Text(
                        entry.profile.bio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                onTap: () => context.push('/friends/${entry.profile.uid}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Message',
                      icon: const Icon(Icons.chat_bubble_outline),
                      onPressed: (!isOnline || _busyUid == entry.profile.uid)
                          ? null
                          : () => _openDm(entry.profile),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
        if (blockedByMe.isNotEmpty) ...[
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Blocked (${blockedByMe.length})',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            children: [
              for (final entry in blockedByMe)
                ListTile(
                  leading: CircleAvatar(child: Text(entry.profile.initials)),
                  title: Text(entry.profile.displayName),
                  trailing: TextButton(
                    onPressed: (!isOnline || _busyUid == entry.profile.uid)
                        ? null
                        : () => _unblock(entry),
                    child: const Text('Unblock'),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSearchResultTile(
    BuildContext context, {
    required PublicProfile profile,
    required FriendEntry? existing,
    required String myUid,
    required bool isOnline,
  }) {
    final busy = _busyUid == profile.uid;
    Widget trailing;

    if (existing == null) {
      trailing = FilledButton.tonal(
        onPressed: (!isOnline || busy) ? null : () => _sendRequest(profile.uid),
        child: const Text('Add Friend'),
      );
    } else if (existing.friendship.status == FriendshipStatus.accepted) {
      trailing = OutlinedButton(
        onPressed: () => context.push('/friends/${profile.uid}'),
        child: const Text('View Profile'),
      );
    } else if (existing.friendship.isIncomingFor(myUid)) {
      trailing = FilledButton(
        onPressed: (!isOnline || busy) ? null : () => _acceptRequest(existing),
        child: const Text('Accept'),
      );
    } else if (existing.friendship.isOutgoingFor(myUid)) {
      trailing = TextButton(
        onPressed: (!isOnline || busy)
            ? null
            : () => _removeOrDecline(
                  existing.friendship.pairId,
                  profile.uid,
                  'Friend request cancelled.',
                ),
        child: const Text('Cancel'),
      );
    } else if (existing.friendship.isBlockedByMe(myUid)) {
      trailing = TextButton(
        onPressed: (!isOnline || busy) ? null : () => _unblock(existing),
        child: const Text('Unblock'),
      );
    } else {
      trailing = const Text('Unavailable');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(child: Text(profile.initials)),
        title: Text(profile.displayName),
        subtitle: profile.bio.isNotEmpty
            ? Text(profile.bio, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        onTap: () => context.push('/friends/${profile.uid}'),
        trailing: trailing,
      ),
    );
  }
}
