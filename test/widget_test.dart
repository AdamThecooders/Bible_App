import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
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
})> _buildTestHarness({bool isOnline = true}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final kjvDb = KjvDatabase.openFile('assets/db/kjv.db');
  final appDb = AppDatabase.inMemory();
  final storage = InMemorySessionStorage();
  final authRepo = MockAuthRepository(
    prefs: prefs,
    sessionStorage: storage,
    simulatedLatency: Duration.zero,
  );
  await authRepo.initialize();
  return (prefs: prefs, kjvDb: kjvDb, appDb: appDb, authRepo: authRepo);
}

void main() {
  testWidgets(
    'launches directly into KJV Reader, searches John 3:16, and redirects from note verse link',
    (WidgetTester tester) async {
      final h = await _buildTestHarness();

      await h.appDb.upsertNote(
        title: 'Comfort',
        body: 'The Lord provides.',
        category: 'Study',
        anchors: const [
          VerseAnchor(
            bookId: 19,
            bookName: 'Psalms',
            chapter: 23,
            verseStart: 1,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(h.prefs),
            kjvDatabaseProvider.overrideWithValue(h.kjvDb),
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Rule 1: Launches directly into KJV Bible Reader with no login wall.
      expect(find.text('Genesis 1'), findsOneWidget);
      expect(
        find.textContaining('In the beginning God created the heaven and the earth.'),
        findsOneWidget,
      );

      // Module 2: Search 'John 3:16' and tap reference jump card.
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'John 3:16');
      await tester.pumpAndSettle();

      expect(find.text('Go to John 3:16'), findsOneWidget);
      await tester.tap(find.text('Go to John 3:16'));
      await tester.pumpAndSettle();

      expect(find.text('John 3'), findsOneWidget);
      expect(find.text('Highlighted John 3:16'), findsOneWidget);
      expect(find.textContaining('For God so loved the world'), findsOneWidget);

      // Module 3: Open Notes and tap linked verse 'Psalms 23:1' to redirect to Reader.
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();

      expect(find.text('Comfort'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsOneWidget);

      await tester.tap(find.text('Psalms 23:1'));
      await tester.pumpAndSettle();

      expect(find.text('Psalms 23'), findsOneWidget);
      expect(find.text('Highlighted Psalms 23:1'), findsOneWidget);
      expect(find.textContaining('The LORD is my shepherd'), findsOneWidget);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );

  testWidgets(
    'offline tap on Profile shows non-blocking offline notice without crashing',
    (WidgetTester tester) async {
      final h = await _buildTestHarness(isOnline: false);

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

      expect(
        find.textContaining('Offline Mode'),
        findsOneWidget,
      );

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('You are Offline'), findsOneWidget);
      expect(find.text('Continue Reading'), findsOneWidget);

      await tester.tap(find.text('Continue Reading'));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1'), findsOneWidget);

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );

  testWidgets(
    'online guest tap on Profile triggers login gate, Continue as Guest returns, and OTP registration migrates guest notes to intended route',
    (WidgetTester tester) async {
      final h = await _buildTestHarness();

      final guestNoteId = await h.appDb.upsertNote(
        title: 'Offline Guest Study',
        body: 'Saved before login',
        category: 'General',
        anchors: const [
          VerseAnchor(
            bookId: 43,
            bookName: 'John',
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
            appDatabaseProvider.overrideWithValue(h.appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(InMemorySessionStorage()),
            authRepositoryProvider.overrideWithValue(h.authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Profile while online as Guest -> opens Login gate.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Continue as Guest'), findsOneWidget);

      // Continue as Guest -> returns cleanly to KJV Bible Reader.
      await tester.tap(find.text('Continue as Guest'));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1'), findsOneWidget);

      // Tap Profile again -> Create Account -> Email OTP 123456 -> lands on Profile.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      final regFields = find.byType(TextField);
      await tester.enterText(regFields.at(0), 'Ruth Reader');
      await tester.enterText(regFields.at(1), 'ruth@example.com');
      await tester.enterText(regFields.at(2), 'secret123');
      await tester.tap(find.text('Send Verification OTP'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      // Post-login handoff: landed on intended /profile route & migrated guest note.
      expect(find.text('Profile & Note Codes'), findsOneWidget);
      expect(find.text('Ruth Reader'), findsNWidgets(2));

      final migrated = await h.appDb.getNoteById(guestNoteId);
      expect(migrated?.note.ownerId, isNotNull);
      expect(migrated?.note.syncStatus, 'synced');

      h.authRepo.dispose();
      await h.appDb.close();
      h.kjvDb.close();
    },
  );
}
