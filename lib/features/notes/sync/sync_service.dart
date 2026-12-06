import 'dart:async';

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
/// Automatically migrates any local guest notes (`ownerId == null`) into the
/// signed-in account before pushing so nothing written offline or signed out is left behind.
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

  Timer? _debounceTimer;
  bool _syncAgainRequested = false;

  static String _lastSyncKey(String userId) => 'last_sync_at_$userId';

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Schedules a background cloud sync if online and signed in.
  /// Safe no-op when offline or in Guest mode (zero network calls).
  void scheduleSync({Duration delay = const Duration(milliseconds: 600)}) {
    if (!_isOnline() || _currentSession() == null) return;
    _debounceTimer?.cancel();
    if (delay == Duration.zero) {
      Future.microtask(syncNow);
    } else {
      _debounceTimer = Timer(delay, () {
        if (!mounted) return;
        syncNow();
      });
    }
  }

  Future<bool> syncNow() async {
    _debounceTimer?.cancel();
    final session = _currentSession();
    if (!_isOnline() || session == null) return false;
    if (state.isSyncing) {
      _syncAgainRequested = true;
      return false;
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      DateTime nowUtc = DateTime.now().toUtc();
      do {
        _syncAgainRequested = false;
        final activeSession = _currentSession();
        if (!_isOnline() || activeSession == null) break;
        final uid = activeSession.userId;

        // 0. Claim any local guest notes (`ownerId == null`) and ensure all
        //    unsynced local notes for this user are queued for upload.
        await _appDb.migrateGuestNotesToUser(uid);
        await _appDb.enqueueUnsyncedNotesForUser(uid);

        // 1. Push local pending mutations (including soft-deletes).
        final queue = await _appDb.getPendingQueue();
        if (queue.isNotEmpty) {
          final ids = queue.map((q) => q.entityId).toSet().toList();
          final rows = await _appDb.getNotesWithAnchorsByIds(ids);
          final ownedRows = rows
              .where((item) => item.note.ownerId == uid)
              .toList(growable: false);

          if (ownedRows.isNotEmpty) {
            final payloads = ownedRows
                .map(
                  (item) => RemoteNotePayload(
                    id: item.note.id,
                    ownerId: uid,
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
        final rawLast = _prefs.getString(_lastSyncKey(uid));
        final sinceUtc =
            rawLast != null ? DateTime.tryParse(rawLast)?.toUtc() : null;
        final remoteChanges = await _remote.fetchChangesSince(
          ownerId: uid,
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

        nowUtc = DateTime.now().toUtc();
        await _prefs.setString(
          _lastSyncKey(uid),
          nowUtc.toIso8601String(),
        );
      } while (_syncAgainRequested && _isOnline() && _currentSession() != null);

      if (mounted) {
        state = state.copyWith(isSyncing: false, lastSyncedAt: nowUtc);
      }
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isSyncing: false,
          lastError: e.toString(),
        );
      }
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
