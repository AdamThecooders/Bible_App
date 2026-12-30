import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_providers.dart';
import 'verse_of_the_day_catalog.dart';

/// Current calendar date used by Verse of the Day and Reading Plans.
/// Can be overridden in widget/unit tests.
final todayDateProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final verseOfTheDayProvider = Provider<ResolvedVerseOfTheDay>((ref) {
  final db = ref.watch(activeBibleDatabaseProvider);
  final date = ref.watch(todayDateProvider);
  return VerseOfTheDayCatalog.resolve(date: date, db: db);
});

final recentVersesOfTheDayProvider = Provider<List<ResolvedVerseOfTheDay>>((
  ref,
) {
  final db = ref.watch(activeBibleDatabaseProvider);
  final date = ref.watch(todayDateProvider);
  return VerseOfTheDayCatalog.recentHistory(date, days: 7)
      .map(
        (item) => VerseOfTheDayCatalog.resolve(
          date: item.date,
          db: db,
          entryOverride: item.entry,
        ),
      )
      .toList(growable: false);
});
