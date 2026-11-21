import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../auth/auth_providers.dart';
import '../friends/friends_models.dart';
import '../friends/friends_repository.dart';
import '../profile/profile_repository.dart';
import 'chat_repository.dart';

class CreateGroupChatScreen extends ConsumerStatefulWidget {
  const CreateGroupChatScreen({super.key});

  @override
  ConsumerState<CreateGroupChatScreen> createState() =>
      _CreateGroupChatScreenState();
}

class _CreateGroupChatScreenState extends ConsumerState<CreateGroupChatScreen> {
  final _titleController = TextEditingController();
  final _selectedUids = <String>{};
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _create(List<FriendEntry> friends) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a group chat name.');
      return;
    }
    final invited = friends
        .where((f) => _selectedUids.contains(f.profile.uid))
        .map((f) => f.profile)
        .toList(growable: false);
    if (invited.isEmpty) {
      setState(() => _error = 'Select at least one friend to invite.');
      return;
    }

    setState(() {
      _creating = true;
      _error = null;
    });

    try {
      final myProfile = await ref.read(currentUserProfileProvider.future);
      final creator = myProfile != null
          ? PublicProfile.fromUserProfile(myProfile)
          : PublicProfile(uid: session.userId, displayName: session.displayName);

      final conv = await ref.read(chatRepositoryProvider).createGroupChat(
            title: title,
            creator: creator,
            invitedFriends: invited,
          );
      if (mounted) {
        context.pushReplacement('/chat/${conv.id}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(isOnlineProvider);
    final friends = ref.watch(acceptedFriendsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('New Bible Study Group')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Group Name',
              hintText: 'e.g., Tuesday Romans Study',
              prefixIcon: Icon(Icons.groups_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Invite Friends (${_selectedUids.length} selected)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (friends.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'You need at least one accepted friend before creating a group chat.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (final entry in friends)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: CheckboxListTile(
                  value: _selectedUids.contains(entry.profile.uid),
                  secondary: CircleAvatar(child: Text(entry.profile.initials)),
                  title: Text(entry.profile.displayName),
                  subtitle: entry.profile.bio.isNotEmpty
                      ? Text(
                          entry.profile.bio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedUids.add(entry.profile.uid);
                      } else {
                        _selectedUids.remove(entry.profile.uid);
                      }
                    });
                  },
                ),
              ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: _creating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(_creating ? 'Creating...' : 'Create Group Chat'),
            onPressed: (!isOnline || _creating || friends.isEmpty)
                ? null
                : () => _create(friends),
          ),
        ],
      ),
    );
  }
}
