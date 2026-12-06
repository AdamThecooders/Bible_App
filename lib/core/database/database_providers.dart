import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/reader_settings_provider.dart';
import 'app_database.dart';
import 'bible_translation.dart';
import 'kjv_database.dart';

/// Must be overridden in `ProviderScope` at startup after opening the bundled KJV asset DB.
final kjvDatabaseProvider = Provider<KjvDatabase>((ref) {
  throw UnimplementedError('kjvDatabaseProvider must be overridden at startup');
});

/// Additional bundled offline Bible databases (e.g. Tagalog Ang Biblia 1905).
final extraBibleDatabasesProvider =
    Provider<Map<BibleTranslation, KjvDatabase>>((ref) => const {});

/// Active Bible database corresponding to the selected translation in [ReaderSettings].
/// Falls back to [kjvDatabaseProvider] if an extra translation DB is not loaded.
final activeBibleDatabaseProvider = Provider<KjvDatabase>((ref) {
  final translation = ref.watch(
    readerSettingsProvider.select((s) => s.translation),
  );
  if (translation == BibleTranslation.kjv) {
    return ref.watch(kjvDatabaseProvider);
  }
  final extras = ref.watch(extraBibleDatabasesProvider);
  return extras[translation] ?? ref.watch(kjvDatabaseProvider);
});

/// Read/write local Drift SQLite database for Notes, Verse Anchors, and Sync Queue.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.openLocal();
  ref.onDispose(db.close);
  return db;
});
