import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/auth_gate.dart';

/// Online Social Hub (`/social`), hosting Module 7 Share/Import actions and
/// Phase 3 placeholders for Friends (Module 8) & Chat (Module 9).
class SocialHubScreen extends ConsumerWidget {
  const SocialHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Social & Sharing')),
      body: ListView(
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
          const SizedBox(height: 16),
          Text(
            'Phase 3 Social Features',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.people_outline),
              title: Text('Friends Directory & Public Code Browser'),
              subtitle: Text('Module 8 — Coming in Phase 3.'),
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.chat_bubble_outline),
              title: Text('1-on-1 DM & Bible Study Group Chat'),
              subtitle: Text('Module 9 — Coming in Phase 3.'),
            ),
          ),
        ],
      ),
    );
  }
}
