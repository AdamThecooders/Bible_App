import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/theme/reader_settings_provider.dart';
import '../../auth/auth_models.dart';
import '../../auth/auth_providers.dart';
import 'notes_remote_repository.dart';

class SyncStatusState {
  const SyncStatusState({
    this.isSyncing = false,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncStatusState copyWith({
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncStatusState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final notesRemoteRepositoryProvider = Provider<NotesRemoteRepository>((ref) {
  if (ref.watch(isMockBackendProvider)) {
    return MockNotesRemoteRepository(ref.watch(appDatabaseProvider));
  }
  return FirebaseNotesRemoteRepository(FirebaseFirestore.instance);
});

/// Drains `PendingSyncQueue` and pulls remote note updates when online and logged in.
class SyncService extends StateNotifier<SyncStatusState> {
  SyncService({
    required this._appDb,
    required this._remote,
    required this._prefs,
    required this._isOnline,
    required this._currentSession,
  }) : super(const SyncStatusState());

  final AppDatabase _appDb;
  final NotesRemoteRepository _remote;
  final SharedPreferences _prefs;
  final bool Function() _isOnline;
  final AuthSession? Function() _currentSession;

  static String _lastSyncKey(String userId) => 'last_sync_at_$userId';

  Future<bool> syncNow() async {
    final session = _currentSession();
    if (!_isOnline() || session == null) return false;
    if (state.isSyncing) return false;

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      // 1. Push local pending mutations (including soft-deletes).
      final queue = await _appDb.getPendingQueue();
      if (queue.isNotEmpty) {
        final ids = queue.map((q) => q.entityId).toSet().toList();
        final rows = await _appDb.getNotesWithAnchorsByIds(ids);
        final ownedRows = rows
            .where((item) => item.note.ownerId == session.userId)
            .toList(growable: false);

        if (ownedRows.isNotEmpty) {
          final payloads = ownedRows
              .map(
                (item) => RemoteNotePayload(
                  id: item.note.id,
                  ownerId: session.userId,
                  title: item.note.title,
                  body: item.note.body,
                  category: item.note.category,
                  isPinned: item.note.isPinned,
                  anchors: item.anchors,
                  updatedAt: item.note.updatedAt.toUtc(),
                  isDeleted: item.note.isDeleted,
                ),
              )
              .toList(growable: false);
          await _remote.upsertNotes(payloads);
          await _appDb.markNotesSynced(
            ownedRows.map((e) => e.note.id).toList(growable: false),
          );
        }
      }

      // 2. Pull remote updates since last sync using Last-Write-Wins on UTC updatedAt.
      final rawLast = _prefs.getString(_lastSyncKey(session.userId));
      final sinceUtc =
          rawLast != null ? DateTime.tryParse(rawLast)?.toUtc() : null;
      final remoteChanges = await _remote.fetchChangesSince(
        ownerId: session.userId,
        sinceUtc: sinceUtc,
      );
      for (final remote in remoteChanges) {
        await _appDb.upsertNoteFromRemote(
          id: remote.id,
          ownerId: remote.ownerId,
          title: remote.title,
          body: remote.body,
          category: remote.category,
          isPinned: remote.isPinned,
          updatedAt: remote.updatedAt,
          isDeleted: remote.isDeleted,
          anchors: remote.anchors,
        );
      }

      final nowUtc = DateTime.now().toUtc();
      await _prefs.setString(
        _lastSyncKey(session.userId),
        nowUtc.toIso8601String(),
      );
      state = state.copyWith(isSyncing: false, lastSyncedAt: nowUtc);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: e.toString(),
      );
      return false;
    }
  }
}

final syncServiceProvider =
    StateNotifierProvider<SyncService, SyncStatusState>((ref) {
  return SyncService(
    appDb: ref.watch(appDatabaseProvider),
    remote: ref.watch(notesRemoteRepositoryProvider),
    prefs: ref.watch(sharedPreferencesProvider),
    isOnline: () => ref.read(isOnlineProvider),
    currentSession: () => ref.read(authSessionProvider),
  );
});

final pendingSyncCountProvider = StreamProvider<int>((ref) {
  return ref.watch(appDatabaseProvider).watchPendingSyncCount();
});
