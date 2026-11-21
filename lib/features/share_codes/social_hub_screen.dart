import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';
import '../chat/chat_repository.dart';
import '../chat/chats_tab.dart';
import '../friends/friends_repository.dart';
import '../friends/friends_tab.dart';

/// Online Social Hub (`/social`) hosting Module 9 (Chats), Module 8 (Friends),
/// and Module 7 (Note Share/Import Codes) behind Module 4 Auth Gate.
class SocialHubScreen extends ConsumerWidget {
  const SocialHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadChats = ref.watch(unreadChatsCountProvider);
    final incomingRequests = ref.watch(incomingRequestsProvider).length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Social'),
          bottom: TabBar(
            tabs: [
              Tab(
                icon: Badge(
                  isLabelVisible: unreadChats > 0,
                  label: Text('$unreadChats'),
                  child: const Icon(Icons.chat_bubble_outline),
                ),
                text: 'Chats',
              ),
              Tab(
                icon: Badge(
                  isLabelVisible: incomingRequests > 0,
                  label: Text('$incomingRequests'),
                  child: const Icon(Icons.people_outline),
                ),
                text: 'Friends',
              ),
              const Tab(
                icon: Icon(Icons.qr_code_2),
                text: 'Codes',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ChatsTab(),
            FriendsTab(),
            _ShareCodesTab(),
          ],
        ),
      ),
    );
  }
}

class _ShareCodesTab extends ConsumerWidget {
  const _ShareCodesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.qr_code_2)),
            title: const Text('Share My Study Notes'),
            subtitle: const Text(
              'Package notes with verse links into a Public or Private code.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              if (guardOnlineAction(
                context,
                ref,
                intendedRoute: '/share',
                featureName: 'Note Sharing',
              )) {
                context.push('/share');
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.download_for_offline_outlined),
            ),
            title: const Text('Import Notes by Code'),
            subtitle: const Text(
              'Enter a KJV share code to save notes locally with clickable verses.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              if (guardOnlineAction(
                context,
                ref,
                intendedRoute: '/import-code',
                featureName: 'Note Code Import',
              )) {
                context.push('/import-code');
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.tune)),
            title: const Text('Manage Public / Private Visibility'),
            subtitle: const Text(
              'Review your generated codes and toggle which ones friends can browse.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/profile'),
          ),
        ),
      ],
    );
  }
}
