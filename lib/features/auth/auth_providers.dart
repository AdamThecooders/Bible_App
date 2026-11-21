import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/config/app_config.dart';
import '../../core/database/database_providers.dart';
import '../../core/routing/auth_gate.dart';
import '../../core/theme/reader_settings_provider.dart';
import '../notes/sync/sync_service.dart';
import '../profile/profile_repository.dart';
import 'auth_models.dart';
import 'auth_repository.dart';
import 'mock_auth_repository.dart';
import 'secure_session_store.dart';
import 'supabase_auth_repository.dart';

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return const FlutterSecureSessionStorage();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final AuthRepository repo;
  if (AppConfig.isLiveSupabase) {
    repo = SupabaseAuthRepository(Supabase.instance.client);
  } else {
    repo = MockAuthRepository(
      prefs: ref.watch(sharedPreferencesProvider),
      sessionStorage: ref.watch(sessionStorageProvider),
    );
  }
  ref.onDispose(repo.dispose);
  return repo;
});

final authSessionStreamProvider = StreamProvider<AuthSession?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  await repo.initialize();
  yield repo.currentSession;
  yield* repo.sessionChanges;
});

final authSessionProvider = Provider<AuthSession?>((ref) {
  ref.watch(authSessionStreamProvider);
  return ref.read(authRepositoryProvider).currentSession;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authSessionProvider) != null;
});

class PostLoginHandoff {
  PostLoginHandoff(this._ref);
  final Ref _ref;

  /// Migrates guest notes, ensures profile exists, flushes pending sync,
  /// and returns the destination route (`intendedRoute` or `/bible`).
  Future<String> completeLogin(AuthSession session) async {
    final appDb = _ref.read(appDatabaseProvider);
    await appDb.migrateGuestNotesToUser(session.userId);
    await _ref.read(profileRepositoryProvider).ensureProfile(session);
    _ref.invalidate(currentUserProfileProvider);
    await _ref.read(syncServiceProvider.notifier).syncNow();

    final intended = _ref.read(intendedRouteProvider);
    _ref.read(intendedRouteProvider.notifier).state = null;
    if (intended != null &&
        intended.isNotEmpty &&
        !intended.startsWith('/auth')) {
      return intended;
    }
    return '/bible';
  }
}

final postLoginHandoffProvider = Provider<PostLoginHandoff>((ref) {
  return PostLoginHandoff(ref);
});
