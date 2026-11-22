import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/database_providers.dart';
import '../../core/routing/auth_gate.dart';
import '../auth/auth_providers.dart';
import '../notes/sync/sync_service.dart';
import '../share_codes/share_code_models.dart';
import '../share_codes/share_code_repository.dart';
import 'profile_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  String? _loadedUserId;
  bool _savingProfile = false;

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(UserProfile profile) {
    if (_loadedUserId == profile.userId) return;
    _loadedUserId = profile.userId;
    _nameController.text = profile.displayName;
    _bioController.text = profile.bio;
  }

  Future<void> _saveProfile(UserProfile profile) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Display name cannot be empty.')),
      );
      return;
    }

    setState(() => _savingProfile = true);
    try {
      await ref.read(profileRepositoryProvider).updateProfile(
            userId: profile.userId,
            displayName: name,
            bio: _bioController.text.trim(),
            email: profile.email,
            phone: profile.phone,
          );
      await ref.read(authRepositoryProvider).updateDisplayName(name);
      ref.invalidate(currentUserProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _toggleVisibility(ShareCodeSummary item, bool isPublic) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    try {
      await ref.read(shareCodeRepositoryProvider).updateVisibility(
            code: item.code,
            ownerId: session.userId,
            isPublic: isPublic,
          );
      ref.invalidate(myShareCodesProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update visibility: $e')),
        );
      }
    }
  }

  Future<void> _deleteCode(ShareCodeSummary item) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Share Code?'),
        content: Text(
          'Delete code ${item.code} ("${item.title}")? '
          'You will be able to generate a new share code for those notes afterward.',
        ),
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

    try {
      await ref.read(shareCodeRepositoryProvider).deleteCode(
            code: item.code,
            ownerId: session.userId,
          );
      ref.invalidate(myShareCodesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted code ${item.code}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete share code: $e')),
        );
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;

    var clearSynced = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Sign Out?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your local offline KJV Bible remains available in Guest mode.',
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: clearSynced,
                    title: const Text('Clear synced notes from this device'),
                    onChanged: (v) =>
                        setDialogState(() => clearSynced = v ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Sign Out'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;
    if (clearSynced) {
      await ref
          .read(appDatabaseProvider)
          .clearSyncedNotesForUser(session.userId);
    }
    await ref.read(authRepositoryProvider).signOut();
    ref.read(intendedRouteProvider.notifier).state = null;
    if (mounted) context.go('/bible');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final profileAsync = ref.watch(currentUserProfileProvider);
    final codesAsync = ref.watch(myShareCodesProvider);
    final syncState = ref.watch(syncServiceProvider);
    final pendingCount = ref.watch(pendingSyncCountProvider).valueOrNull ?? 0;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Note Codes'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: _confirmSignOut,
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading profile: $e')),
        data: (profile) {
          if (profile == null) return const SizedBox.shrink();
          _syncControllersIfNeeded(profile);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          profile.email ?? profile.phone ?? 'Verified Reader',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(session.isMock ? 'Mock' : 'Firebase'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bioController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'Bible study notes & favorite passages',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed:
                      _savingProfile ? null : () => _saveProfile(profile),
                  child: Text(_savingProfile ? 'Saving...' : 'Save Profile'),
                ),
              ),
              const Divider(height: 28),
              Card(
                child: ListTile(
                  leading: Icon(
                    syncState.isSyncing ? Icons.sync : Icons.cloud_done_outlined,
                  ),
                  title: const Text('Cloud Notes Sync'),
                  subtitle: Text(
                    syncState.lastError != null
                        ? 'Sync issue: ${syncState.lastError}'
                        : (pendingCount > 0
                            ? '$pendingCount pending local change(s)'
                            : (syncState.lastSyncedAt != null
                                ? 'Last synced: ${syncState.lastSyncedAt!.toLocal()}'
                                : 'All synced')),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: syncState.isSyncing
                        ? null
                        : () =>
                            ref.read(syncServiceProvider.notifier).syncNow(),
                    child: const Text('Sync Now'),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'My Note Codes',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Share Notes'),
                    onPressed: () => context.push('/share'),
                  ),
                ],
              ),
              codesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Error loading codes: $e'),
                data: (codes) {
                  if (codes.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No note share codes yet. Tap "Share Notes" to package notes into a shareable code.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final c in codes)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.title,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Switch(
                                      value: c.isPublic,
                                      onChanged: (v) =>
                                          _toggleVisibility(c, v),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${c.code} • ${c.noteCount} note(s) • ${c.isPublic ? "Public" : "Private"}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      icon: const Icon(Icons.copy, size: 16),
                                      label: const Text('Copy'),
                                      onPressed: () async {
                                        await Clipboard.setData(
                                          ClipboardData(text: c.code),
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text('Copied ${c.code}'),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                    TextButton.icon(
                                      icon: const Icon(Icons.share, size: 16),
                                      label: const Text('Share'),
                                      onPressed: () => SharePlus.instance.share(
                                        ShareParams(
                                          text:
                                              'Import my KJV notes ("${c.title}") with code: ${c.code}',
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                      ),
                                      label: const Text('Delete'),
                                      onPressed: () => _deleteCode(c),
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
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.lock_reset),
                label: Text(
                  ref.watch(authRepositoryProvider).usesVerificationLinks
                      ? 'Reset Password via Email Link'
                      : 'Change Password via OTP',
                ),
                onPressed: () => context.push('/auth/forgot-password'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                onPressed: _confirmSignOut,
              ),
            ],
          );
        },
      ),
    );
  }
}
