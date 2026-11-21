import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'kjv_database.dart';

/// Must be overridden in `ProviderScope` at startup after opening the bundled asset DB.
final kjvDatabaseProvider = Provider<KjvDatabase>((ref) {
  throw UnimplementedError('kjvDatabaseProvider must be overridden at startup');
});

/// Read/write local Drift SQLite database for Notes, Verse Anchors, and Sync Queue.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.openLocal();
  ref.onDispose(db.close);
  return db;
});
