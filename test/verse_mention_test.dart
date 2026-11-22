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

  group('VerseMentionParser (3-step Book -> Chapter -> Verse, max 3)', () {
    test('detects @ mentions with letters/numbers and ignores email addresses', () {
      final m1 = VerseMentionParser.detectActiveMention('See @exodu3:14', 14);
      expect(m1, isNotNull);
      expect(m1!.start, 4);
      expect(m1.query, 'exodu3:14');

      final m2 = VerseMentionParser.detectActiveMention('@1peter', 7);
      expect(m2, isNotNull);
      expect(m2!.query, '1peter');

      expect(
        VerseMentionParser.detectActiveMention('mail@example.com', 16),
        isNull,
      );
      expect(VerseMentionParser.detectActiveMention('Just @', 6), isNull);
    });

    test('suggests Book first, then Chapter, then Verse (capped at 3, never dumping whole verse text)', () {
      // Stage 1: Book suggestions only (default max 3, no chapter/verse invented).
      final bookMatches = VerseMentionParser.suggest(
        query: 'e',
        books: books,
        kjvDb: kjvDb,
      );
      expect(bookMatches.length, 3);
      expect(bookMatches.every((s) => s.stage == VerseSuggestionStage.book), isTrue);
      expect(bookMatches.every((s) => s.anchor == null), isTrue);
      expect(bookMatches.first.label, 'Exodus');

      final numbered = VerseMentionParser.suggest(
        query: '1',
        books: books,
        kjvDb: kjvDb,
      );
      expect(numbered.length, 3);
      expect(numbered.every((s) => s.stage == VerseSuggestionStage.book), isTrue);
      expect(numbered.any((s) => s.book.name == '1 Samuel'), isTrue);

      final onePeterBook = VerseMentionParser.suggest(
        query: '1peter',
        books: books,
        kjvDb: kjvDb,
      );
      expect(onePeterBook.first.stage, VerseSuggestionStage.book);
      expect(onePeterBook.first.label, '1 Peter');
      expect(onePeterBook.first.insertionToken, '@1 Peter ');

      // Stage 2: Chapter suggestions (after `@Exodus ` or `@exodu3`), max 3, no verses yet.
      final exChapters = VerseMentionParser.suggest(
        query: 'Exodus ',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exChapters.length, 3);
      expect(exChapters.map((s) => s.label), ['Exodus 1', 'Exodus 2', 'Exodus 3']);
      expect(exChapters.every((s) => s.stage == VerseSuggestionStage.chapter), isTrue);
      expect(exChapters.every((s) => s.anchor == null), isTrue);

      final exCh3Prefix = VerseMentionParser.suggest(
        query: 'exodu3',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exCh3Prefix.length, 3);
      expect(exCh3Prefix.map((s) => s.label), ['Exodus 3', 'Exodus 30', 'Exodus 31']);
      expect(exCh3Prefix.first.insertionToken, '@Exodus 3:');

      // Stage 3: Verse suggestions (after `@Exodus 3:` or `@exodu3:14`), max 3, concise labels only.
      final exCh3Verses = VerseMentionParser.suggest(
        query: 'Exodus 3:',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exCh3Verses.length, 3);
      expect(exCh3Verses.map((s) => s.label), ['Exodus 3:1', 'Exodus 3:2', 'Exodus 3:3']);
      expect(exCh3Verses.every((s) => s.isFinalVerse), isTrue);

      final exExact = VerseMentionParser.suggest(
        query: 'exodu3:14',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exExact.length, 1);
      expect(exExact.first.label, 'Exodus 3:14');
      expect(exExact.first.isExactReference, isTrue);
      expect(exExact.first.subtitle, 'Verse 14');

      final onePeterVerse = VerseMentionParser.suggest(
        query: '1pet2:9',
        books: books,
        kjvDb: kjvDb,
      );
      expect(onePeterVerse.first.label, '1 Peter 2:9');
    });

    test('auto-commits completed @exodu3:14 on space and keeps @Exodus open for chapter entry', () {
      final committedEx = VerseMentionParser.tryAutoCommit(
        text: 'Read @exodu3:14 ',
        cursorOffset: 16,
        books: books,
        kjvDb: kjvDb,
      );
      expect(committedEx, isNotNull);
      expect(committedEx!.newText, 'Read Exodus 3:14 ');
      expect(committedEx.anchor.displayLabel, 'Exodus 3:14');

      // Space after `@1peter ` keeps mention open for Chapter suggestions.
      final stillChoosingChapter = VerseMentionParser.tryAutoCommit(
        text: 'See @1peter ',
        cursorOffset: 12,
        books: books,
        kjvDb: kjvDb,
      );
      expect(stillChoosingChapter, isNull);

      // Newline after `@Exodus 3` commits chapter reference.
      final committedChapter = VerseMentionParser.tryAutoCommit(
        text: '@Exodus 3\n',
        cursorOffset: 10,
        books: books,
        kjvDb: kjvDb,
      );
      expect(committedChapter, isNotNull);
      expect(committedChapter!.newText, 'Exodus 3\n');
    });

    test('finds canonical inline verse link spans for coloring and tapping', () {
      final matches = VerseMentionParser.findInlineVerseLinks(
        text: 'Compare Exodus 3:14 with 1 Peter 2:9 today.',
        attachedAnchors: const [
          VerseAnchor(
            bookId: 2,
            bookName: 'Exodus',
            chapter: 3,
            verseStart: 14,
          ),
        ],
        books: books,
      );
      expect(matches.length, 2);
      expect(matches[0].matchedText, 'Exodus 3:14');
      expect(matches[1].matchedText, '1 Peter 2:9');
    });
  });

  testWidgets(
    'NoteEditorScreen guides Book -> Chapter -> Verse in bottom bar (max 3) and redirects to KJV Reader',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final appDb = AppDatabase.inMemory();
      final authRepo = MockAuthRepository(
        prefs: prefs,
        sessionStorage: InMemorySessionStorage(),
        simulatedLatency: Duration.zero,
      );
      await authRepo.initialize();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            kjvDatabaseProvider.overrideWithValue(kjvDb),
            appDatabaseProvider.overrideWithValue(appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Notes -> New Note.
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Note'));
      await tester.pumpAndSettle();

      // Type `@ex` -> Bottom suggestion bar shows Step 1 (Choose Book) with Exodus.
      final bodyField = find.byKey(const ValueKey('note_body_field'));
      await tester.enterText(bodyField, 'God said @ex');
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('verse_suggestions_bottom_bar')),
        findsOneWidget,
      );
      expect(find.text('1. Choose Book'), findsOneWidget);
      expect(find.text('Exodus'), findsOneWidget);

      // Tap Book `Exodus` -> advances to Step 2 (Choose Chapter) with Exodus 1, 2, 3.
      await tester.tap(find.text('Exodus'));
      await tester.pumpAndSettle();
      expect(find.text('2. Choose Chapter'), findsOneWidget);
      expect(find.text('Exodus 3'), findsOneWidget);

      // Tap Chapter `Exodus 3` -> advances to Step 3 (Choose Verse) with Exodus 3:1, 3:2, 3:3.
      await tester.tap(find.text('Exodus 3'));
      await tester.pumpAndSettle();
      expect(find.text('3. Choose Verse'), findsOneWidget);
      expect(find.text('Exodus 3:1'), findsOneWidget);

      // Narrow to verse 14 and tap `Exodus 3:14` -> commits linked verse & closes bottom bar.
      await tester.enterText(bodyField, 'God said @Exodus 3:14');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exodus 3:14'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('verse_suggestions_bottom_bar')),
        findsNothing,
      );
      final bodyWidget = tester.widget<TextField>(bodyField);
      expect(bodyWidget.controller!.text, 'God said Exodus 3:14 ');

      // Tap the attached `Exodus 3:14` link chip -> jumps straight to Exodus 3:14 in Reader!
      await tester.tap(find.widgetWithText(InputChip, 'Exodus 3:14'));
      await tester.pumpAndSettle();

      expect(find.text('Exodus 3'), findsOneWidget);
      expect(find.text('Highlighted Exodus 3:14'), findsOneWidget);
      expect(find.textContaining('I AM THAT I AM'), findsOneWidget);

      authRepo.dispose();
      await appDb.close();
    },
  );

  testWidgets(
    'NoteEditorScreen keeps focus in body (not empty title) after linking a verse and keeps keyboard open when backspacing a linked verse',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final appDb = AppDatabase.inMemory();
      final authRepo = MockAuthRepository(
        prefs: prefs,
        sessionStorage: InMemorySessionStorage(),
        simulatedLatency: Duration.zero,
      );
      await authRepo.initialize();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            kjvDatabaseProvider.overrideWithValue(kjvDb),
            appDatabaseProvider.overrideWithValue(appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Note'));
      await tester.pumpAndSettle();

      final titleFinder = find.byKey(const ValueKey('note_title_field'));
      final bodyFinder = find.byKey(const ValueKey('note_body_field'));

      // Simulate user tapping Title first (leaving it empty), then moving to Study Notes body.
      await tester.tap(titleFinder);
      await tester.pumpAndSettle();
      await tester.tap(bodyFinder);
      await tester.pumpAndSettle();

      TextField titleField() => tester.widget<TextField>(titleFinder);
      TextField bodyField() => tester.widget<TextField>(bodyFinder);

      expect(bodyField().focusNode!.hasFocus, isTrue);
      expect(titleField().focusNode!.hasFocus, isFalse);

      // Type `@e` -> bottom suggestion bar shows 3 books while keyboard stays attached to Body.
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'See @e',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      await tester.pump();
      expect(find.text('Insert Scripture Link'), findsOneWidget);
      expect(bodyField().focusNode!.hasFocus, isTrue);
      expect(titleField().focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isTrue);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'See @exodu3:14',
          selection: TextSelection.collapsed(offset: 14),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the suggestion in the bottom bar -> focus stays in Body & keyboard stays open.
      await tester.tap(find.text('Exodus 3:14'));
      await tester.pumpAndSettle();

      expect(bodyField().controller!.text, 'See Exodus 3:14 ');
      expect(bodyField().focusNode!.hasFocus, isTrue);
      expect(titleField().focusNode!.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isTrue);

      // Backspace through the linked verse step-by-step -> keyboard & body focus stay intact.
      final backspaceSteps = [
        'See Exodus 3:14',
        'See Exodus 3:1',
        'See Exodus 3:',
        'See Exodus 3',
        'See Exodus ',
        'See Exodus',
      ];
      for (final step in backspaceSteps) {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: step,
            selection: TextSelection.collapsed(offset: step.length),
          ),
        );
        await tester.pump();
        expect(
          bodyField().focusNode!.hasFocus,
          isTrue,
          reason: 'Body should keep focus after backspacing to "$step"',
        );
        expect(
          titleField().focusNode!.hasFocus,
          isFalse,
          reason: 'Empty title should not steal focus after backspacing to "$step"',
        );
        expect(
          tester.testTextInput.isVisible,
          isTrue,
          reason: 'Keyboard should stay visible after backspacing to "$step"',
        );
      }

      authRepo.dispose();
      await appDb.close();
    },
  );
}
