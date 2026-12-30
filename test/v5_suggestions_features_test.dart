import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/bible_translation.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
import 'package:bible_app/core/verse_link/reference_parser.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:bible_app/core/verse_link/verse_mention_parser.dart';
import 'package:bible_app/features/auth/auth_providers.dart';
import 'package:bible_app/features/auth/mock_auth_repository.dart';
import 'package:bible_app/features/auth/secure_session_store.dart';
import 'package:bible_app/features/bible_reader/bible_reader_controller.dart';
import 'package:bible_app/features/notes/sync/notes_remote_repository.dart';
import 'package:bible_app/main.dart';
import 'package:flutter/services.dart';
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
  group('Tagalog Bible database & bilingual reference parsing', () {
    test('loads all 66 Tagalog books, 31,102 verses, FTS5 search, and Tagalog references', () {
      final tagDb = KjvDatabase.openFile(
        'assets/db/tagalog.db',
        translation: BibleTranslation.tagalog,
      );
      final books = tagDb.getBooks();
      expect(books.length, 66);
      expect(books.where((b) => b.testament == 'OT').length, 39);
      expect(books.where((b) => b.testament == 'NT').length, 27);

      final gen1 = tagDb.getChapterVerses(1, 1);
      expect(gen1.first.text, contains('Nang pasimula ay nilikha ng Dios'));

      final juan3 = tagDb.getChapterVerses(43, 3);
      final juan316 = juan3.firstWhere((v) => v.verse == 16);
      expect(juan316.text, contains('pagsinta ng Dios'));

      final ftsHits = tagDb.searchVerses('pagsinta');
      expect(ftsHits, isNotEmpty);
      expect(
        ftsHits.any((r) => r.bookId == 43 && r.chapter == 3 && r.verse == 16),
        isTrue,
      );

      final parsedTagalog = ReferenceParser.parse('Juan 3:16', books);
      expect(parsedTagalog, isNotNull);
      expect(parsedTagalog!.bookId, 43);
      expect(parsedTagalog.chapter, 3);
      expect(parsedTagalog.verseStart, 16);

      final parsedKawikaan = ReferenceParser.parse('Kawikaan 3:5-6', books);
      expect(parsedKawikaan, isNotNull);
      expect(parsedKawikaan!.bookId, 20);
      expect(parsedKawikaan.verseStart, 5);
      expect(parsedKawikaan.verseEnd, 6);

      // English reference also resolves cleanly against Tagalog books.
      final parsedCross = ReferenceParser.parse('Proverbs 3:1', books);
      expect(parsedCross, isNotNull);
      expect(parsedCross!.bookId, 20);
      expect(parsedCross.bookName, 'Mga Kawikaan');

      tagDb.close();
    });
  });

  group('VerseAnchor multi-select collapsing & plain-text suggestions without @', () {
    test('collapses selected verses into contiguous anchors and copies link-only text', () {
      const proverbs = BibleBook(
        id: 20,
        name: 'Proverbs',
        abbrev: 'Prov',
        testament: 'OT',
        chapterCount: 31,
        verseCount: 915,
      );

      final single = VerseAnchor.collapseVersesToAnchors(
        book: proverbs,
        chapter: 3,
        verseNumbers: {1},
      );
      expect(VerseAnchor.formatAsLinkText(single), 'Proverbs 3:1');

      final contiguous = VerseAnchor.collapseVersesToAnchors(
        book: proverbs,
        chapter: 3,
        verseNumbers: {4, 2, 1, 3},
      );
      expect(contiguous.length, 1);
      expect(VerseAnchor.formatAsLinkText(contiguous), 'Proverbs 3:1-4');

      final nonContiguous = VerseAnchor.collapseVersesToAnchors(
        book: proverbs,
        chapter: 3,
        verseNumbers: {1, 3, 4, 7},
      );
      expect(nonContiguous.length, 3);
      expect(
        VerseAnchor.formatAsLinkText(nonContiguous),
        'Proverbs 3:1, Proverbs 3:3-4, Proverbs 3:7',
      );
    });

    test('detects plain-text mentions without @ (capped at 3) and ignores regular prose', () {
      final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
      final books = kjvDb.getBooks();

      final mBook = VerseMentionParser.detectActiveMentionOrPlainText(
        text: 'Read Prov',
        cursorOffset: 9,
        books: books,
        kjvDb: kjvDb,
      );
      expect(mBook, isNotNull);
      expect(mBook!.hasAtPrefix, isFalse);
      expect(mBook.start, 5);
      final bookSuggestions = VerseMentionParser.suggest(
        query: mBook.query,
        books: books,
        kjvDb: kjvDb,
        maxResults: 3,
        allowFuzzy: false,
      );
      expect(bookSuggestions.length, lessThanOrEqualTo(3));
      expect(bookSuggestions.first.label, 'Proverbs');
      expect(
        bookSuggestions.first.insertionTokenFor(includeAtPrefix: false),
        'Proverbs ',
      );

      final mCh = VerseMentionParser.detectActiveMentionOrPlainText(
        text: 'Read Proverbs 13:',
        cursorOffset: 17,
        books: books,
        kjvDb: kjvDb,
      );
      expect(mCh, isNotNull);
      final verseSuggestions = VerseMentionParser.suggest(
        query: mCh!.query,
        books: books,
        kjvDb: kjvDb,
        maxResults: 3,
        allowFuzzy: false,
      );
      expect(
        verseSuggestions.map((s) => s.label),
        ['Proverbs 13:1', 'Proverbs 13:2', 'Proverbs 13:3'],
      );

      // Regular prose & finished spaced verses do not trigger false suggestions.
      expect(
        VerseMentionParser.detectActiveMentionOrPlainText(
          text: 'The meeting is 3',
          cursorOffset: 16,
          books: books,
          kjvDb: kjvDb,
        ),
        isNull,
      );
      expect(
        VerseMentionParser.detectActiveMentionOrPlainText(
          text: 'See Exodus 3:14 ',
          cursorOffset: 16,
          books: books,
          kjvDb: kjvDb,
        ),
        isNull,
      );
      expect(
        VerseMentionParser.detectActiveMentionOrPlainText(
          text: 'Ang mga ',
          cursorOffset: 8,
          books: books,
          kjvDb: kjvDb,
        ),
        isNull,
      );

      kjvDb.close();
    });
  });

  testWidgets(
    'Reader switches between KJV and Tagalog, uses concise Prev/Next capsule, and supports multi-select Add Note / Link Note / Copy Link',
    (WidgetTester tester) async {
      final h = await _harness();

      String? copiedClipboardText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboardText =
                (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final existingNoteId = await h.appDb.upsertNote(
        title: 'Wisdom Study',
        body: 'Existing study note',
        category: 'Study',
        anchors: const [
          VerseAnchor(
            bookId: 19,
            bookName: 'Psalms',
            chapter: 1,
            verseStart: 1,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            extraBibleDatabasesProvider.overrideWithValue({
              BibleTranslation.tagalog: h.tagalogDb,
            }),
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(false),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(KjvBibleApp)),
      );

      // 1. Concise Prev/Next capsule works cleanly.
      expect(find.byKey(const ValueKey('reader_chapter_capsule')), findsOneWidget);
      expect(find.text('1 / 50'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reader_next_chapter')));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 2'), findsOneWidget);
      expect(find.text('2 / 50'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reader_prev_chapter')));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1'), findsOneWidget);

      // 2. Toggle to Tagalog version right from Reader AppBar.
      expect(find.text('KJV'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reader_translation_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('TAG'), findsOneWidget);
      expect(
        find.textContaining('Nang pasimula ay nilikha ng Dios'),
        findsOneWidget,
      );

      // Toggle back to KJV for Proverbs 3 multi-select verification.
      await tester.tap(find.byKey(const ValueKey('reader_translation_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('KJV'), findsOneWidget);

      // Open Proverbs 3.
      await container
          .read(bibleReaderControllerProvider.notifier)
          .openPassage(bookId: 20, chapter: 3);
      await tester.pumpAndSettle();
      expect(find.text('Proverbs 3'), findsOneWidget);

      // 3. Long-press Proverbs 3:1 -> Copy Link copies ONLY "Proverbs 3:1".
      final v1Finder = find.textContaining('My son, forget not my law');
      await tester.ensureVisible(v1Finder);
      await tester.pumpAndSettle();
      await tester.longPress(v1Finder);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('reader_selection_appbar')),
        findsOneWidget,
      );
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reader_multi_copy_link')));
      await tester.pumpAndSettle();
      expect(copiedClipboardText, 'Proverbs 3:1');
      expect(find.byKey(const ValueKey('reader_selection_appbar')), findsNothing);

      // 4. Multi-select Proverbs 3:1, 3:2, 3:3 -> Link to existing "Wisdom Study" note.
      await tester.ensureVisible(v1Finder);
      await tester.pumpAndSettle();
      await tester.longPress(v1Finder);
      await tester.pumpAndSettle();
      final v2Finder = find.textContaining('For length of days');
      await tester.ensureVisible(v2Finder);
      await tester.pumpAndSettle();
      await tester.tap(v2Finder);
      await tester.pumpAndSettle();
      final v3Finder = find.textContaining('Let not mercy and truth');
      await tester.ensureVisible(v3Finder);
      await tester.pumpAndSettle();
      await tester.tap(v3Finder);
      await tester.pumpAndSettle();
      expect(find.text('3 selected'), findsOneWidget);
      expect(find.text('Proverbs 3:1-3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reader_multi_link_note')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('link_note_item_$existingNoteId')));
      await tester.pumpAndSettle();

      final linkedNote = await h.appDb.getNoteById(existingNoteId);
      expect(
        linkedNote!.anchors.map((a) => a.displayLabel).toList(),
        ['Psalms 1:1', 'Proverbs 3:1-3'],
      );

      // 5. Multi-select Proverbs 3:5 & 3:6 -> Add Note opens editor with Proverbs 3:5-6 chip.
      final readerScroll = find.byType(SingleChildScrollView).first;
      await tester.drag(readerScroll, const Offset(0, -350));
      await tester.pumpAndSettle();
      final v5Finder = find.textContaining('Trust in the LORD');
      await tester.longPress(v5Finder);
      await tester.pumpAndSettle();
      final v6Finder = find.textContaining('In all thy ways acknowledge him');
      await tester.tap(v6Finder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reader_multi_add_note')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Proverbs 3:5-6'), findsOneWidget);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
      h.tagalogDb.close();
    },
  );

  testWidgets(
    'NoteEditorScreen suggests up to 3 verses without @ and auto-uploads notes when signed in',
    (WidgetTester tester) async {
      final h = await _harness();

      // 1. Write a guest note locally while NOT signed in.
      final guestId = await h.appDb.upsertNote(
        title: 'Offline Guest Note',
        body: 'Saved locally while signed out',
        category: 'General',
        anchors: const [],
      );
      expect((await h.appDb.getNoteById(guestId))!.note.ownerId, isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            extraBibleDatabasesProvider.overrideWithValue({
              BibleTranslation.tagalog: h.tagalogDb,
            }),
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 2. Sign in via Profile gate -> guest note auto-migrates and uploads to user account DB!
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Paul Reader');
      await tester.enterText(fields.at(1), 'paul@example.com');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.tap(find.text('Send Verification OTP'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      final uid = h.authRepo.currentSession!.userId;
      final remoteRepo = MockNotesRemoteRepository(h.appDb);
      final cloudAfterLogin = await remoteRepo.fetchChangesSince(ownerId: uid);
      expect(cloudAfterLogin.any((n) => n.id == guestId), isTrue);

      // 3. Create a brand new note while signed in using plain-text suggestions WITHOUT @.
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Note'));
      await tester.pumpAndSettle();

      final bodyField = find.byKey(const ValueKey('note_body_field'));
      await tester.enterText(bodyField, 'Trust Prov');
      await tester.pumpAndSettle();

      // Suggestion bar appears without `@`!
      expect(
        find.byKey(const ValueKey('verse_suggestions_bottom_bar')),
        findsOneWidget,
      );
      expect(find.text('1. Choose Book'), findsOneWidget);
      await tester.tap(find.text('Proverbs'));
      await tester.pumpAndSettle();

      expect(find.text('2. Choose Chapter'), findsOneWidget);
      await tester.tap(find.text('Proverbs 3'));
      await tester.pumpAndSettle();

      expect(find.text('3. Choose Verse'), findsOneWidget);
      await tester.tap(find.text('Proverbs 3:1'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(bodyField).controller!.text,
        'Trust Proverbs 3:1 ',
      );
      expect(find.widgetWithText(InputChip, 'Proverbs 3:1'), findsOneWidget);

      // Save note -> automatically owns & uploads to user's cloud DB!
      await tester.tap(find.byKey(const ValueKey('note_save_button')));
      await tester.pumpAndSettle();

      final cloudAfterNewNote =
          await remoteRepo.fetchChangesSince(ownerId: uid);
      expect(cloudAfterNewNote.length, 2);
      expect(
        cloudAfterNewNote.any((n) => n.body.contains('Trust Proverbs 3:1')),
        isTrue,
      );
      final localNotes = await h.appDb.getAllActiveNotes(ownerId: uid);
      expect(localNotes.every((n) => n.note.ownerId == uid), isTrue);
      expect(localNotes.every((n) => n.note.syncStatus == 'synced'), isTrue);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
      h.tagalogDb.close();
    },
  );

  testWidgets(
    'Adapts cleanly across compact (320x568 @ 1.35x text), landscape (667x375), phone (390x844), and tablet (1024x1366) viewports without layout overflows',
    (WidgetTester tester) async {
      final h = await _harness();

      const viewports = <({Size size, double textScale})>[
        (size: Size(320, 568), textScale: 1.35),
        (size: Size(667, 375), textScale: 1.0),
        (size: Size(390, 844), textScale: 1.0),
        (size: Size(1024, 1366), textScale: 1.0),
      ];

      for (final vp in viewports) {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = vp.textScale;

        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(vp),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(h.prefs),
              kjvDatabaseProvider.overrideWithValue(h.kjvDb),
              extraBibleDatabasesProvider.overrideWithValue({
                BibleTranslation.tagalog: h.tagalogDb,
              }),
              appDatabaseProvider.overrideWithValue(h.appDb),
              isOnlineProvider.overrideWithValue(false),
              sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
              authRepositoryProvider.overrideWithValue(h.authRepo),
            ],
            child: const KjvBibleApp(),
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(KjvBibleApp)),
        );

        // Test longest Tagalog book name on narrow & scaled screens + multi-select bar.
        await container
            .read(readerSettingsProvider.notifier)
            .setTranslation(BibleTranslation.tagalog);
        await container
            .read(bibleReaderControllerProvider.notifier)
            .openPassage(bookId: 53, chapter: 3);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final firstVerseText =
            h.tagalogDb.getChapterVerses(53, 3).first.text;
        final v1Finder = find.textContaining(firstVerseText.substring(0, 14));
        await tester.ensureVisible(v1Finder);
        await tester.pumpAndSettle();
        await tester.longPress(v1Finder);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('reader_selection_bottom_bar')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('reader_selection_close')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Search'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Notes'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('New Note'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
      h.tagalogDb.close();
    },
  );
}
