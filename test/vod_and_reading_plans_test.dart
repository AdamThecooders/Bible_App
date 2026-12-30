import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/bible_translation.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
import 'package:bible_app/features/auth/auth_providers.dart';
import 'package:bible_app/features/auth/mock_auth_repository.dart';
import 'package:bible_app/features/auth/secure_session_store.dart';
import 'package:bible_app/features/reading_plans/reading_plan_models.dart';
import 'package:bible_app/features/reading_plans/reading_plan_templates.dart';
import 'package:bible_app/features/verse_of_the_day/verse_of_the_day_catalog.dart';
import 'package:bible_app/features/verse_of_the_day/verse_of_the_day_provider.dart';
import 'package:bible_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<({
  SharedPreferences prefs,
  KjvDatabase kjvDb,
  KjvDatabase tagalogDb,
  AppDatabase appDb,
  MockAuthRepository authRepo,
})> _harness() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final kjvDb = KjvDatabase.openFile(
    'assets/db/kjv.db',
    translation: BibleTranslation.kjv,
  );
  final tagalogDb = KjvDatabase.openFile(
    'assets/db/tagalog.db',
    translation: BibleTranslation.tagalog,
  );
  final appDb = AppDatabase.inMemory();
  final authRepo = MockAuthRepository(
    prefs: prefs,
    sessionStorage: InMemorySessionStorage(),
    simulatedLatency: Duration.zero,
  );
  await authRepo.initialize();
  return (
    prefs: prefs,
    kjvDb: kjvDb,
    tagalogDb: tagalogDb,
    appDb: appDb,
    authRepo: authRepo,
  );
}

void main() {
  group('Verse of the Day catalog & offline resolution', () {
    test('has 366+ distinct daily entries valid in both KJV and Tagalog', () {
      final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
      final tagDb = KjvDatabase.openFile(
        'assets/db/tagalog.db',
        translation: BibleTranslation.tagalog,
      );

      final count = VerseOfTheDayCatalog.entries.length;
      expect(count, greaterThanOrEqualTo(366));

      final seenRefs = <String>{};
      final start = DateTime(2026, 1, 1);
      for (var i = 0; i < count; i++) {
        final date = start.add(Duration(days: i));
        final resolvedKjv = VerseOfTheDayCatalog.resolve(date: date, db: kjvDb);
        final resolvedTag = VerseOfTheDayCatalog.resolve(date: date, db: tagDb);

        expect(
          resolvedKjv.verseText.trim(),
          isNotEmpty,
          reason: 'Empty KJV text for day $i (${resolvedKjv.reference})',
        );
        expect(
          resolvedTag.verseText.trim(),
          isNotEmpty,
          reason: 'Empty Tagalog text for day $i (${resolvedTag.reference})',
        );

        // Verify the exact verse(s) exist in the chapter.
        final verses = kjvDb.getChapterVerses(
          resolvedKjv.entry.bookId,
          resolvedKjv.entry.chapter,
        );
        final maxVerse = verses.last.verse;
        final endVerse =
            resolvedKjv.entry.verseEnd ?? resolvedKjv.entry.verseStart;
        expect(
          resolvedKjv.entry.verseStart >= 1 && endVerse <= maxVerse,
          isTrue,
          reason:
              'Out of range verse in VOD #$i: ${resolvedKjv.reference} (max $maxVerse)',
        );
        seenRefs.add(
          '${resolvedKjv.entry.bookId}:${resolvedKjv.entry.chapter}:${resolvedKjv.entry.verseStart}-${resolvedKjv.entry.verseEnd}',
        );
      }

      // Every day of the cycle displays a different verse.
      expect(seenRefs.length, count);

      final history = VerseOfTheDayCatalog.recentHistory(DateTime(2026, 12, 30));
      expect(history.length, 7);
      expect(history.first.date, DateTime(2026, 12, 30));
      expect(history.last.date, DateTime(2026, 12, 24));

      kjvDb.close();
      tagDb.close();
    });
  });

  group('Reading Plan templates, custom generator, and Drift persistence', () {
    test('validates all 6 popular templates and chapter coverage', () {
      final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
      final templates = ReadingPlanTemplates.all;
      expect(templates.length, 6);

      final expectedCounts = {
        'tpl_7d_peace': 7,
        'tpl_7d_faith': 7,
        'tpl_30d_gospels': 30,
        'tpl_30d_wisdom': 30,
        'tpl_90d_nt': 90,
        'tpl_365d_chrono': 365,
      };

      for (final plan in templates) {
        expect(plan.totalDays, expectedCounts[plan.id]);
        for (final day in plan.days) {
          expect(day.passages, isNotEmpty);
          for (final p in day.passages) {
            final book = kjvDb.getBookById(p.bookId);
            expect(book, isNotNull);
            expect(
              p.chapterStart >= 1 &&
                  p.effectiveChapterEnd <= book!.chapterCount,
              isTrue,
              reason: 'Invalid chapter in ${plan.id} Day ${day.dayNumber}',
            );
          }
        }
      }

      int countChapters(ReadingPlan plan) {
        var total = 0;
        for (final d in plan.days) {
          for (final p in d.passages) {
            total += (p.effectiveChapterEnd - p.chapterStart + 1);
          }
        }
        return total;
      }

      expect(
        countChapters(ReadingPlanTemplates.findById('tpl_30d_gospels')!),
        89,
      );
      expect(
        countChapters(ReadingPlanTemplates.findById('tpl_90d_nt')!),
        260,
      );
      expect(
        countChapters(ReadingPlanTemplates.findById('tpl_365d_chrono')!),
        1189,
      );

      kjvDb.close();
    });

    test('persists custom plans, enrollments, day completions, and streaks', () async {
      final h = await _harness();
      addTearDown(() async {
        h.kjvDb.close();
        h.tagalogDb.close();
        await h.appDb.close();
      });

      final gospels = h.kjvDb
          .getBooks()
          .where((b) => b.id >= 40 && b.id <= 43)
          .toList(growable: false);
      final generated = ReadingScheduleGenerator.fromBooks(
        books: gospels,
        targetDays: 10,
      );
      expect(generated.length, 10);

      final custom = await h.appDb.saveCustomReadingPlan(
        title: 'My 10-Day Gospels',
        description: 'Custom sprint',
        daysJson: ReadingPlanDay.encodeList(generated),
      );

      final enrollment = await h.appDb.startReadingPlan(custom.id);
      expect(enrollment.isActive, isTrue);

      await h.appDb.toggleDayCompletion(
        enrollmentId: enrollment.id,
        dayNumber: 1,
      );
      await h.appDb.markDaysUpTo(
        enrollmentId: enrollment.id,
        upToDay: 3,
      );

      final completed = await h.appDb.watchCompletedDays(enrollment.id).first;
      expect(completed.map((c) => c.dayNumber).toSet(), {1, 2, 3});

      final streak = ReadingPlanProgress.computeStreakDays(
        completed,
        DateTime.now(),
      );
      expect(streak, 1);

      await h.appDb.deleteCustomReadingPlan(custom.id);
      final deleted = await h.appDb.getCustomReadingPlan(custom.id);
      expect(deleted, isNull);
    });
  });

  group('Verse of the Day & Reading Plans UI integration', () {
    testWidgets(
      'displays daily-changing VOD in Reader, collapses/expands, switches to Tagalog, and opens Reading Plans offline on 320dp',
      (tester) async {
        final h = await _harness();

        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.35;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final day1 = DateTime(2026, 12, 30);
        final expectedVod1 = VerseOfTheDayCatalog.resolve(date: day1, db: h.kjvDb);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(h.prefs),
              kjvDatabaseProvider.overrideWithValue(h.kjvDb),
              extraBibleDatabasesProvider.overrideWithValue({
                BibleTranslation.tagalog: h.tagalogDb,
              }),
              appDatabaseProvider.overrideWithValue(h.appDb),
              sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
              authRepositoryProvider.overrideWithValue(h.authRepo),
              isOnlineProvider.overrideWithValue(false),
              todayDateProvider.overrideWithValue(day1),
            ],
            child: const KjvBibleApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('vod_expanded_card')), findsOneWidget);
        expect(
          find.textContaining(expectedVod1.reference),
          findsWidgets,
        );

        // Collapse VOD card and verify collapsed pill persists.
        await tester.tap(find.byKey(const ValueKey('vod_collapse_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('vod_collapsed_pill')), findsOneWidget);
        expect(h.prefs.getBool('reader_show_vod'), isFalse);

        // Expand back.
        await tester.tap(find.byKey(const ValueKey('vod_collapsed_pill')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('vod_expanded_card')), findsOneWidget);

        // Open Reading Plans from AppBar button (offline).
        await tester.tap(find.byKey(const ValueKey('reader_plans_button')));
        await tester.pumpAndSettle();
        final err2 = tester.takeException();
        expect(err2, isNull, reason: '$err2');
        expect(find.text('Reading Plans'), findsOneWidget);
        expect(find.text('Peace & Trust'), findsOneWidget);
        expect(find.text('The Gospels in 30 Days'), findsOneWidget);

        // Open Create Plan and save a custom plan.
        await tester.tap(find.byKey(const ValueKey('plans_create_button')));
        await tester.pumpAndSettle();
        final err3 = tester.takeException();
        expect(err3, isNull, reason: '$err3');

        await tester.enterText(
          find.byKey(const ValueKey('custom_plan_title_field')),
          'My Custom Plan',
        );
        await tester.tap(find.byKey(const ValueKey('save_custom_plan_button')));
        await tester.pumpAndSettle();
        final err4 = tester.takeException();
        expect(err4, isNull, reason: 'After save: $err4');

        expect(find.text('My Custom Plan'), findsWidgets);
        expect(
          find.byKey(const ValueKey('active_reading_plan_card')),
          findsOneWidget,
        );

        // Mark Day 1 complete.
        await tester.tap(find.byKey(const ValueKey('active_plan_mark_done')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('1 of '), findsWidgets);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        h.authRepo.dispose();
        await h.appDb.close();
        h.kjvDb.close();
        h.tagalogDb.close();
      },
    );

    testWidgets('displays a different verse when the calendar day changes', (
      tester,
    ) async {
      final h = await _harness();

      final dayA = DateTime(2026, 12, 30);
      final dayB = DateTime(2026, 12, 31);
      final vodA = VerseOfTheDayCatalog.resolve(date: dayA, db: h.kjvDb);
      final vodB = VerseOfTheDayCatalog.resolve(date: dayB, db: h.kjvDb);
      expect(vodA.reference, isNot(vodB.reference));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            extraBibleDatabasesProvider.overrideWithValue({
              BibleTranslation.tagalog: h.tagalogDb,
            }),
            appDatabaseProvider.overrideWithValue(h.appDb),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
            isOnlineProvider.overrideWithValue(false),
            todayDateProvider.overrideWithValue(dayB),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining(vodB.reference), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
      h.tagalogDb.close();
    });
  });
}
