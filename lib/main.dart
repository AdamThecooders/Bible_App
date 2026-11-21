import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/connectivity/connectivity_provider.dart';
import 'core/database/app_database.dart';
import 'core/database/database_providers.dart';
import 'core/database/kjv_database.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/reader_settings_provider.dart';
import 'features/auth/auth_providers.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/mock_auth_repository.dart';
import 'features/auth/secure_session_store.dart';
import 'features/auth/supabase_auth_repository.dart';
import 'features/notes/sync/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final kjvDb = await KjvDatabase.openFromAssets();
  final appDb = AppDatabase.openLocal();
  const sessionStorage = FlutterSecureSessionStorage();

  var liveSupabaseReady = false;
  if (AppConfig.isLiveSupabase) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseKey,
        authOptions: FlutterAuthClientOptions(
          localStorage: SupabaseSecureLocalStorage(),
        ),
      );
      liveSupabaseReady = true;
    } catch (_) {
      // Never block offline startup if remote initialization fails.
    }
  }

  final AuthRepository authRepo = liveSupabaseReady
      ? SupabaseAuthRepository(Supabase.instance.client)
      : MockAuthRepository(prefs: prefs, sessionStorage: sessionStorage);
  await authRepo.initialize();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        kjvDatabaseProvider.overrideWithValue(kjvDb),
        appDatabaseProvider.overrideWithValue(appDb),
        sessionStorageProvider.overrideWithValue(sessionStorage),
        authRepositoryProvider.overrideWithValue(authRepo),
      ],
      child: const KjvBibleApp(),
    ),
  );
}

class KjvBibleApp extends ConsumerWidget {
  const KjvBibleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider);
    final router = ref.watch(appRouterProvider);

    // Flush pending sync mutations automatically when online & authenticated.
    ref.listen<bool>(isOnlineProvider, (prev, online) {
      if (prev != true && online && ref.read(isAuthenticatedProvider)) {
        Future.microtask(
          () => ref.read(syncServiceProvider.notifier).syncNow(),
        );
      }
    });
    ref.listen(authSessionProvider, (prev, session) {
      if (prev?.userId != session?.userId &&
          session != null &&
          ref.read(isOnlineProvider)) {
        Future.microtask(
          () => ref.read(syncServiceProvider.notifier).syncNow(),
        );
      }
    });

    return MaterialApp.router(
      title: 'KJV Bible',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}
