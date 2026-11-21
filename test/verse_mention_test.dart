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

  group('VerseMentionParser', () {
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

    test('suggests flexibly regardless of spacing or casing (exodu3:14, Exodus 3:14, 1, 1peter)', () {
      final exNoSpace = VerseMentionParser.suggest(
        query: 'exodu3:14',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exNoSpace, isNotEmpty);
      expect(exNoSpace.first.label, 'Exodus 3:14');
      expect(exNoSpace.first.isExactReference, isTrue);
      expect(exNoSpace.first.previewText, contains('I AM THAT I AM'));

      final exProper = VerseMentionParser.suggest(
        query: 'Exodus 3:14',
        books: books,
        kjvDb: kjvDb,
      );
      expect(exProper.first.label, 'Exodus 3:14');

      final numbered = VerseMentionParser.suggest(
        query: '1',
        books: books,
        kjvDb: kjvDb,
        maxResults: 10,
      );
      expect(numbered.length, greaterThanOrEqualTo(6));
      expect(numbered.any((s) => s.anchor.bookName == '1 Peter'), isTrue);
      expect(numbered.any((s) => s.anchor.bookName == '1 Samuel'), isTrue);

      final onePeter = VerseMentionParser.suggest(
        query: '1peter',
        books: books,
        kjvDb: kjvDb,
      );
      expect(onePeter.first.anchor.bookName, '1 Peter');
      expect(onePeter.first.label, '1 Peter 1:1');

      final onePeterVerse = VerseMentionParser.suggest(
        query: '1pet2:9',
        books: books,
        kjvDb: kjvDb,
      );
      expect(onePeterVerse.first.label, '1 Peter 2:9');
    });

    test('auto-commits completed @exodu3:14 on space and @1peter when continuing with other text or newline', () {
      final committedEx = VerseMentionParser.tryAutoCommit(
        text: 'Read @exodu3:14 ',
        cursorOffset: 16,
        books: books,
        kjvDb: kjvDb,
      );
      expect(committedEx, isNotNull);
      expect(committedEx!.newText, 'Read Exodus 3:14 ');
      expect(committedEx.anchor.displayLabel, 'Exodus 3:14');

      // Space alone after `@1peter ` keeps mention open so user can type `2:9`.
      final stillTypingChapter = VerseMentionParser.tryAutoCommit(
        text: 'See @1peter ',
        cursorOffset: 12,
        books: books,
        kjvDb: kjvDb,
      );
      expect(stillTypingChapter, isNull);

      // Typing another word after `@1peter ` auto-commits the link!
      final committedWordAfter = VerseMentionParser.tryAutoCommit(
        text: 'See @1peter s',
        cursorOffset: 13,
        books: books,
        kjvDb: kjvDb,
      );
      expect(committedWordAfter, isNotNull);
      expect(committedWordAfter!.newText, 'See 1 Peter 1:1 s');
      expect(committedWordAfter.anchor.bookName, '1 Peter');

      // Newline after `@1peter` auto-commits immediately.
      final committedNewline = VerseMentionParser.tryAutoCommit(
        text: '@1peter\n',
        cursorOffset: 8,
        books: books,
        kjvDb: kjvDb,
      );
      expect(committedNewline, isNotNull);
      expect(committedNewline!.newText, '1 Peter 1:1\n');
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
    'NoteEditorScreen suggests @exodu3:14, pastes colored link placeholder, attaches anchor, and redirects to KJV Reader',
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

      // Type `@exodu3:14` into the Study Notes TextField (second TextField).
      final bodyField = find.byType(TextField).at(1);
      await tester.enterText(bodyField, 'God said @exodu3:14');
      await tester.pumpAndSettle();

      // Suggestion card should appear with `Exodus 3:14`.
      expect(find.text('Insert Scripture Link'), findsOneWidget);
      expect(find.text('Exodus 3:14'), findsOneWidget);

      // Tap the suggestion to paste the placeholder link and attach the anchor.
      await tester.tap(find.text('Exodus 3:14'));
      await tester.pumpAndSettle();

      // Suggestion card closes, anchor chip is attached, and text contains `Exodus 3:14`.
      expect(find.text('Insert Scripture Link'), findsNothing);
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
}
