import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:bible_app/core/verse_link/verse_mention_parser.dart';
import 'package:bible_app/features/auth/auth_providers.dart';
import 'package:bible_app/features/auth/mock_auth_repository.dart';
import 'package:bible_app/features/auth/secure_session_store.dart';
import 'package:bible_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<({
  SharedPreferences prefs,
  KjvDatabase kjvDb,
  AppDatabase appDb,
  MockAuthRepository authRepo,
})> _harness() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
  final appDb = AppDatabase.inMemory();
  final authRepo = MockAuthRepository(
    prefs: prefs,
    sessionStorage: InMemorySessionStorage(),
    simulatedLatency: Duration.zero,
  );
  await authRepo.initialize();
  return (prefs: prefs, kjvDb: kjvDb, appDb: appDb, authRepo: authRepo);
}

void main() {
  late KjvDatabase kjvDb;
  late List<BibleBook> books;

  setUpAll(() {
    kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
    books = kjvDb.getBooks();
  });

  tearDownAll(() {
    kjvDb.close();
  });

  group('Connected verses & automatic text box verse extraction', () {
    test('suggests and auto-commits connected verse ranges in @ mentions', () {
      final trailingDash = VerseMentionParser.suggest(
        query: 'Proverbs 13:1-',
        books: books,
        kjvDb: kjvDb,
      );
      expect(
        trailingDash.map((s) => s.label),
        ['Proverbs 13:1-2', 'Proverbs 13:1-3', 'Proverbs 13:1-4'],
      );
      expect(trailingDash.every((s) => s.isFinalVerse), isTrue);

      final exactRange = VerseMentionParser.suggest(
        query: 'Proverbs 13:1-4',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exactRange.first.label, 'Proverbs 13:1-4');
      expect(exactRange.first.isExactReference, isTrue);
      expect(exactRange.first.anchor!.verseStart, 1);
      expect(exactRange.first.anchor!.verseEnd, 4);

      final prefixEndRange = VerseMentionParser.suggest(
        query: 'Proverbs 13:5-1',
        books: books,
        kjvDb: kjvDb,
      );
      expect(
        prefixEndRange.map((s) => s.label),
        ['Proverbs 13:5-10', 'Proverbs 13:5-11', 'Proverbs 13:5-12'],
      );

      final autoCommitted = VerseMentionParser.tryAutoCommit(
        text: 'Read @Proverbs 13:1-4 ',
        cursorOffset: 22,
        books: books,
        kjvDb: kjvDb,
      );
      expect(autoCommitted, isNotNull);
      expect(autoCommitted!.newText, 'Read Proverbs 13:1-4 ');
      expect(autoCommitted.anchor.displayLabel, 'Proverbs 13:1-4');
    });

    test('extracts connected and single verses from plain text without false positives', () {
      final extracted = VerseMentionParser.extractAnchorsFromText(
        text:
            'Study Proverbs 13:1-4, compare Prov. 3:5-6, See 1 Cor 13:4-7, '
            'and read Psalm 23:1–3 with 1 Peter 2:9 and Song of Solomon 2:1-3.',
        books: books,
        kjvDb: kjvDb,
      );

      expect(
        extracted.map((a) => a.displayLabel),
        [
          'Proverbs 13:1-4',
          'Proverbs 3:5-6',
          '1 Corinthians 13:4-7',
          'Psalms 23:1-3',
          '1 Peter 2:9',
          'Song of Solomon 2:1-3',
        ],
      );

      // Out-of-range verses, reversed incomplete ranges, and common English words are ignored.
      final falsePositives = VerseMentionParser.extractAnchorsFromText(
        text:
            'Meeting is 3:15 pm, he 2:10 am, so 4:00, PS 5, Gen 2, job 2, '
            'mark 1, Genesis 1:99, Proverbs 13:1-50, Proverbs 13:5-1.',
        books: books,
        kjvDb: kjvDb,
      );
      expect(falsePositives, isEmpty);
    });
  });

  group('AppDatabase bulk multi-select operations & pinned sorting', () {
    test('supports bulk pin/unpin (with top sorting), bulk category change, and bulk soft-delete', () async {
      final db = AppDatabase.inMemory();
      const idA = 'note-a';
      const idB = 'note-b';
      const idC = 'note-c';
      final t0 = DateTime.utc(2026, 11, 29, 10, 0, 0);

      await db.upsertNoteFromRemote(
        id: idA,
        ownerId: 'user-1',
        title: 'Note A',
        body: 'Body A',
        category: 'General',
        updatedAt: t0,
        isDeleted: false,
        anchors: const [],
      );
      await db.upsertNoteFromRemote(
        id: idB,
        ownerId: 'user-1',
        title: 'Note B',
        body: 'Body B',
        category: 'General',
        updatedAt: t0.add(const Duration(minutes: 1)),
        isDeleted: false,
        anchors: const [],
      );
      await db.upsertNoteFromRemote(
        id: idC,
        ownerId: 'user-1',
        title: 'Note C',
        body: 'Body C',
        category: 'General',
        updatedAt: t0.add(const Duration(minutes: 2)),
        isDeleted: false,
        anchors: const [],
      );

      // Initially ordered newest first: C, B, A.
      final initial = await db.getAllActiveNotes();
      expect(initial.map((n) => n.note.id), [idC, idB, idA]);

      // Pin oldest note A -> A floats to top.
      await db.setNotesPinned([idA], true);
      final afterPin = await db.getAllActiveNotes();
      expect(afterPin.first.note.id, idA);
      expect(afterPin.first.note.isPinned, isTrue);

      // Bulk move A and B to Study category.
      await db.setNotesCategory([idA, idB], 'Study');
      final studyOnly = await db.watchActiveNotes(category: 'Study').first;
      expect(studyOnly.map((n) => n.note.id).toSet(), {idA, idB});

      // Bulk soft-delete B and C -> only A remains active.
      await db.softDeleteNotes([idB, idC]);
      final remaining = await db.getAllActiveNotes();
      expect(remaining.map((n) => n.note.id), [idA]);

      final queue = await db.getPendingQueue();
      final opsById = {for (final q in queue) q.entityId: q.operation};
      expect(opsById[idA], 'upsert');
      expect(opsById[idB], 'delete');
      expect(opsById[idC], 'delete');

      await db.close();
    });
  });

  testWidgets(
    'NoteEditorScreen auto-attaches connected verses typed in text box, supports range picker, and highlights range in Reader',
    (WidgetTester tester) async {
      final h = await _harness();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(false),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Note'));
      await tester.pumpAndSettle();

      // 1. Type connected verses directly into the text box (without @ or picker).
      final bodyField = find.byKey(const ValueKey('note_body_field'));
      await tester.enterText(
        bodyField,
        'Wisdom from Proverbs 13:1-4 and love in 1 Cor 13:4-7.',
      );
      await tester.pumpAndSettle();

      // Both connected passages auto-attach immediately as clickable chips!
      expect(find.widgetWithText(InputChip, 'Proverbs 13:1-4'), findsOneWidget);
      expect(
        find.widgetWithText(InputChip, '1 Corinthians 13:4-7'),
        findsOneWidget,
      );

      // Editing Proverbs 13:1-4 -> Proverbs 13:1-5 updates the chip cleanly without stale leftovers.
      await tester.enterText(
        bodyField,
        'Wisdom from Proverbs 13:1-5 and love in 1 Cor 13:4-7.',
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Proverbs 13:1-4'), findsNothing);
      expect(find.widgetWithText(InputChip, 'Proverbs 13:1-5'), findsOneWidget);

      // 2. Also attach a connected verse range via the Attach Verse picker (Proverbs 13:1-4).
      await tester.tap(find.text('Attach Verse'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Proverbs');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Proverbs'));
      await tester.pumpAndSettle();
      final ch13Button = find.widgetWithText(OutlinedButton, '13');
      await tester.ensureVisible(ch13Button);
      await tester.pumpAndSettle();
      await tester.tap(ch13Button);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, '1'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, '4'));
      await tester.pumpAndSettle();

      final confirmBtn = find.byKey(const ValueKey('confirm_verse_range_button'));
      expect(confirmBtn, findsOneWidget);
      expect(find.text('Attach Proverbs 13:1-4'), findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(InputChip, 'Proverbs 13:1-4'), findsOneWidget);

      // 3. Tapping the Proverbs 13:1-4 chip auto-saves and opens KJV Reader highlighting 1-4!
      await tester.tap(find.widgetWithText(InputChip, 'Proverbs 13:1-4'));
      await tester.pumpAndSettle();

      expect(find.text('Proverbs 13'), findsOneWidget);
      expect(find.text('Highlighted Proverbs 13:1-4'), findsOneWidget);

      final saved = await h.appDb.getAllActiveNotes();
      expect(saved.length, 1);
      expect(
        saved.first.anchors.map((a) => a.displayLabel).toSet(),
        {'Proverbs 13:1-4', 'Proverbs 13:1-5', '1 Corinthians 13:4-7'},
      );

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );

  testWidgets(
    'NotesScreen long-press multi-select supports changing category, pinning/unpinning, and deleting notes',
    (WidgetTester tester) async {
      final h = await _harness();

      const idA = 'multi-note-a';
      const idB = 'multi-note-b';
      const idC = 'multi-note-c';
      final t0 = DateTime.utc(2026, 11, 29, 9, 0, 0);

      await h.appDb.upsertNoteFromRemote(
        id: idA,
        ownerId: 'user-1',
        title: 'Alpha Study',
        body: 'First note body',
        category: 'General',
        updatedAt: t0,
        isDeleted: false,
        anchors: const [],
      );
      await h.appDb.upsertNoteFromRemote(
        id: idB,
        ownerId: 'user-1',
        title: 'Beta Study',
        body: 'Second note body',
        category: 'General',
        updatedAt: t0.add(const Duration(minutes: 1)),
        isDeleted: false,
        anchors: const [],
      );
      await h.appDb.upsertNoteFromRemote(
        id: idC,
        ownerId: 'user-1',
        title: 'Gamma Study',
        body: 'Third note body',
        category: 'General',
        updatedAt: t0.add(const Duration(minutes: 2)),
        isDeleted: false,
        anchors: const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(false),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();

      // Long-press Alpha Study -> enters multi-select mode.
      await tester.longPress(find.text('Alpha Study'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('notes_selection_appbar')), findsOneWidget);
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('New Note'), findsNothing);

      // Tap Beta Study to multi-select 2 notes.
      await tester.tap(find.text('Beta Study'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      // 1. Bulk Change Category -> Prayer.
      await tester.tap(find.byKey(const ValueKey('notes_bulk_category_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Prayer'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('notes_selection_appbar')), findsNothing);
      expect((await h.appDb.getNoteById(idA))!.note.category, 'Prayer');
      expect((await h.appDb.getNoteById(idB))!.note.category, 'Prayer');
      expect((await h.appDb.getNoteById(idC))!.note.category, 'General');

      // 2. Pin Alpha Study via long-press multi-select -> moves to top with pin icon.
      await tester.longPress(find.text('Alpha Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notes_bulk_pin_button')));
      await tester.pumpAndSettle();

      expect((await h.appDb.getNoteById(idA))!.note.isPinned, isTrue);
      expect(find.byKey(ValueKey('note_pinned_icon_$idA')), findsOneWidget);
      final orderedAfterPin = await h.appDb.getAllActiveNotes();
      expect(orderedAfterPin.first.note.id, idA);

      // Unpin Alpha Study via long-press multi-select.
      await tester.longPress(find.text('Alpha Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notes_bulk_pin_button')));
      await tester.pumpAndSettle();
      expect((await h.appDb.getNoteById(idA))!.note.isPinned, isFalse);

      // 3. Multi-select Beta Study & Gamma Study and bulk Delete.
      await tester.longPress(find.text('Beta Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gamma Study'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('notes_bulk_delete_button')));
      await tester.pumpAndSettle();
      expect(find.text('Delete 2 Notes?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Alpha Study'), findsOneWidget);
      expect(find.text('Beta Study'), findsNothing);
      expect(find.text('Gamma Study'), findsNothing);

      final activeRemaining = await h.appDb.getAllActiveNotes();
      expect(activeRemaining.map((n) => n.note.id), [idA]);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );
}
