import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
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
  test('KjvDatabase FTS5 supports narrowing search by specific bookId and chapter', () {
    final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
    final johnOnly = kjvDb.searchVerses('world', bookId: 43);
    expect(johnOnly, isNotEmpty);
    expect(johnOnly.every((r) => r.bookId == 43), isTrue);

    final john3Only = kjvDb.searchVerses('world', bookId: 43, chapter: 3);
    expect(john3Only, isNotEmpty);
    expect(
      john3Only.every((r) => r.bookId == 43 && r.chapter == 3),
      isTrue,
    );
    expect(john3Only.any((r) => r.verse == 16), isTrue);
    kjvDb.close();
  });

  testWidgets(
    'NoteEditorScreen auto-saves untitled draft on exit and supports Undo & Redo buttons',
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

      final bodyFinder = find.byKey(const ValueKey('note_body_field'));
      final undoFinder = find.byKey(const ValueKey('note_undo_button'));
      final redoFinder = find.byKey(const ValueKey('note_redo_button'));

      // Type two distinct edits into Body without entering any Title.
      await tester.enterText(bodyFinder, 'First draft thought');
      await tester.pump();
      await tester.enterText(bodyFinder, 'First draft thought updated');
      await tester.pump();

      TextField bodyField() => tester.widget<TextField>(bodyFinder);
      expect(bodyField().controller!.text, 'First draft thought updated');

      // Tap Undo -> reverts to previous body text.
      await tester.tap(undoFinder);
      await tester.pump();
      expect(bodyField().controller!.text, 'First draft thought');

      // Tap Redo -> restores updated body text.
      await tester.tap(redoFinder);
      await tester.pump();
      expect(bodyField().controller!.text, 'First draft thought updated');

      // Exit editor without tapping Save (and with NO title) -> draft auto-saves!
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Notes screen displays the auto-saved untitled draft.
      expect(find.text('Untitled Draft'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('First draft thought updated'), findsOneWidget);

      final savedNotes = await h.appDb.getAllActiveNotes();
      expect(savedNotes.length, 1);
      expect(savedNotes.first.note.title, '');
      expect(savedNotes.first.note.body, 'First draft thought updated');

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );

  testWidgets(
    'BibleReaderScreen supports clickable Book/Chapter pickers and bidirectional Verse Bookmarks <-> Notes links offline',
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

      // Clickable Chapter button in AppBar opens Chapters grid directly for Genesis.
      await tester.tap(find.byKey(const ValueKey('reader_chapter_button')));
      await tester.pumpAndSettle();
      expect(find.text('Ch. 1'), findsWidgets);
      await tester.tap(find.widgetWithText(OutlinedButton, '2'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Whole Chapter'));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 2'), findsOneWidget);

      // Clickable Book button opens Books directly -> navigate to New Testament (John 3).
      await tester.tap(find.byKey(const ValueKey('reader_book_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('NT'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'John');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'John'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, '3'));
      await tester.pumpAndSettle();
      final verse16Button = find.widgetWithText(OutlinedButton, '16');
      await tester.scrollUntilVisible(
        verse16Button,
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(verse16Button);
      await tester.pumpAndSettle();
      await tester.tap(verse16Button);
      await tester.pumpAndSettle();

      expect(find.text('John 3'), findsOneWidget);
      expect(find.text('New Testament'), findsOneWidget);

      // Tap John 3:16 -> Add Note (which auto-bookmarks & links the note to the bookmark!).
      await tester.tap(find.textContaining('For God so loved the world'));
      await tester.pumpAndSettle();
      expect(find.text('Bookmark'), findsOneWidget);

      await tester.tap(find.text('Add Note'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('note_body_field')),
        'Gospel summary note',
      );
      await tester.pump();

      // Exit without tapping Save -> draft auto-saves AND links to the John 3:16 bookmark!
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Open Bookmarks sheet -> shows John 3:16 bookmark with clickable Note chip.
      await tester.tap(find.byTooltip('Bookmarks'));
      await tester.pumpAndSettle();
      expect(find.text('Bookmarked Verses & Notes'), findsOneWidget);
      expect(find.text('John 3:16'), findsOneWidget);
      expect(find.text('Note: Untitled Draft'), findsOneWidget);

      // Tap linked Note chip -> jumps directly into NoteEditorScreen!
      await tester.tap(find.text('Note: Untitled Draft'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('note_body_field')))
            .controller!
            .text,
        'Gospel summary note',
      );

      // Inside that note, tapping the attached John 3:16 link jumps back to John 3:16 in Reader!
      await tester.tap(find.widgetWithText(InputChip, 'John 3:16'));
      await tester.pumpAndSettle();
      expect(find.text('John 3'), findsOneWidget);
      expect(find.text('Highlighted John 3:16'), findsOneWidget);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );
}
