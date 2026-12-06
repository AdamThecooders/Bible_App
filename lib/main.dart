import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/connectivity/connectivity_provider.dart';
import 'core/database/app_database.dart';
import 'core/database/bible_translation.dart';
import 'core/database/database_providers.dart';
import 'core/database/kjv_database.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/reader_settings_provider.dart';
import 'features/auth/auth_providers.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/firebase_auth_repository.dart';
import 'features/auth/mock_auth_repository.dart';
import 'features/auth/secure_session_store.dart';
import 'features/notes/sync/sync_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final kjvDb = await KjvDatabase.openFromAssets(
    translation: BibleTranslation.kjv,
  );
  final extraBibleDbs = <BibleTranslation, KjvDatabase>{};
  try {
    extraBibleDbs[BibleTranslation.tagalog] = await KjvDatabase.openFromAssets(
      translation: BibleTranslation.tagalog,
    );
  } catch (_) {
    // Keep startup resilient if a secondary translation asset is unavailable.
  }
  final appDb = AppDatabase.openLocal();
  const sessionStorage = FlutterSecureSessionStorage();

  var liveFirebaseReady = false;
  if (AppConfig.isLiveFirebase) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      liveFirebaseReady = true;
    } catch (_) {
      // Never block offline startup if Firebase initialization fails.
    }
  }

  final AuthRepository authRepo = liveFirebaseReady
      ? FirebaseAuthRepository(FirebaseAuth.instance)
      : MockAuthRepository(prefs: prefs, sessionStorage: sessionStorage);
  await authRepo.initialize();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        kjvDatabaseProvider.overrideWithValue(kjvDb),
        extraBibleDatabasesProvider.overrideWithValue(extraBibleDbs),
        appDatabaseProvider.overrideWithValue(appDb),
        sessionStorageProvider.overrideWithValue(sessionStorage),
        authRepositoryProvider.overrideWithValue(authRepo),
      ],
      child: const KjvBibleApp(),
    ),
  );
}

class KjvBibleApp extends ConsumerStatefulWidget {
  const KjvBibleApp({super.key});

  @override
  ConsumerState<KjvBibleApp> createState() => _KjvBibleAppState();
}

class _KjvBibleAppState extends ConsumerState<KjvBibleApp> {
  @override
  void initState() {
    super.initState();
    // If already signed in and online on launch, migrate any local guest notes
    // and sync in the background without ever blocking startup.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(isAuthenticatedProvider) && ref.read(isOnlineProvider)) {
        ref.read(syncServiceProvider.notifier).syncNow();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
      title: 'EBible',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final clampedScaler = mq.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.35,
        );
        return MediaQuery(
          data: mq.copyWith(textScaler: clampedScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
