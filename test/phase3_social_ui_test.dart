import 'package:bible_app/core/connectivity/connectivity_provider.dart';
import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/database/database_providers.dart';
import 'package:bible_app/core/database/kjv_database.dart';
import 'package:bible_app/core/theme/reader_settings_provider.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:bible_app/features/auth/auth_models.dart';
import 'package:bible_app/features/auth/auth_providers.dart';
import 'package:bible_app/features/auth/mock_auth_repository.dart';
import 'package:bible_app/features/auth/secure_session_store.dart';
import 'package:bible_app/features/chat/chat_models.dart';
import 'package:bible_app/features/chat/chat_repository.dart';
import 'package:bible_app/features/friends/friends_repository.dart';
import 'package:bible_app/features/profile/profile_repository.dart';
import 'package:bible_app/features/share_codes/share_code_repository.dart';
import 'package:bible_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'offline guest tap on Social shows non-blocking offline notice without crashing',
    (WidgetTester tester) async {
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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            kjvDatabaseProvider.overrideWithValue(kjvDb),
            appDatabaseProvider.overrideWithValue(appDb),
            isOnlineProvider.overrideWithValue(false),
            sessionStorageProvider.overrideWithValue(storage),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Rule 1: Direct launch into KJV Reader even when offline.
      expect(find.text('Genesis 1'), findsOneWidget);

      await tester.tap(find.text('Social'));
      await tester.pumpAndSettle();

      expect(find.text('You are Offline'), findsOneWidget);
      expect(find.text('Continue Reading'), findsOneWidget);

      await tester.tap(find.text('Continue Reading'));
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1'), findsOneWidget);

      authRepo.dispose();
      await appDb.close();
      kjvDb.close();
    },
  );

  testWidgets(
    'Social Hub end-to-end: accept friend request, browse Public-only codes (Rule 5), import, DM, and jump from chat verse card to KJV Reader (Rule 4)',
    (WidgetTester tester) async {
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

      // Register & verify Bob so he is signed in.
      await authRepo.register(
        displayName: 'Bob Faith',
        email: 'bob@example.com',
        password: 'password123',
        channel: OtpChannel.email,
      );
      final bobSession = await authRepo.verifyRegistrationOtp(
        identifier: 'bob@example.com',
        code: MockAuthRepository.devOtpCode,
        channel: OtpChannel.email,
      );

      final profileRepo = MockProfileRepository(appDb);
      final friendsRepo = MockFriendsRepository(appDb);
      final shareRepo = MockShareCodeRepository(appDb);
      final chatRepo = MockChatRepository(appDb);

      const aliceSession = AuthSession(
        userId: 'uid-alice',
        displayName: 'Alice Grace',
        email: 'alice@example.com',
        isMock: true,
      );
      await profileRepo.ensureProfile(bobSession);
      await profileRepo.ensureProfile(aliceSession);

      // Seed Alice's Public & Private share codes + incoming friend request to Bob.
      const ps23 = VerseAnchor(
        bookId: 19,
        bookName: 'Psalms',
        chapter: 23,
        verseStart: 1,
      );
      final aliceNoteId1 = await appDb.upsertNote(
        ownerId: aliceSession.userId,
        title: 'Shepherd Reflection',
        body: 'The LORD is my shepherd.',
        category: 'Devotional',
        anchors: const [ps23],
      );
      final aliceNoteId2 = await appDb.upsertNote(
        ownerId: aliceSession.userId,
        title: 'Private Shepherd Notes',
        body: 'Personal quiet study notes.',
        category: 'Devotional',
        anchors: const [ps23],
      );
      final aliceNote1 = (await appDb.getNoteById(aliceNoteId1))!;
      final aliceNote2 = (await appDb.getNoteById(aliceNoteId2))!;
      await shareRepo.generateCode(
        ownerId: aliceSession.userId,
        notes: [aliceNote1],
        title: 'Public Shepherd Pack',
        isPublic: true,
      );
      await shareRepo.generateCode(
        ownerId: aliceSession.userId,
        notes: [aliceNote2],
        title: 'Private Secret Pack',
        isPublic: false,
      );
      await friendsRepo.sendFriendRequest(
        currentUid: aliceSession.userId,
        targetUid: bobSession.userId,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            kjvDatabaseProvider.overrideWithValue(kjvDb),
            appDatabaseProvider.overrideWithValue(appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(storage),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Social tab -> Friends sub-tab.
      await tester.tap(find.text('Social'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();

      expect(find.text('Incoming Requests (1)'), findsOneWidget);
      expect(find.text('Alice Grace'), findsOneWidget);

      // Accept Alice's request.
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('My Friends (1)'), findsOneWidget);

      // Open Alice's Friend Profile -> Rule 5: only Public pack visible.
      await tester.tap(find.text('Alice Grace'));
      await tester.pumpAndSettle();

      expect(find.text('Public Shepherd Pack'), findsOneWidget);
      expect(find.text('Private Secret Pack'), findsNothing);

      // One-tap Import preserves note & anchor locally.
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      final imported = await appDb.watchActiveNotes(onlyImported: true).first;
      expect(imported.length, 1);
      expect(imported.single.anchors.single.displayLabel, 'Psalms 23:1');

      // Tap Message -> opens DM room with Alice.
      await tester.tap(find.text('Message'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Thank you for sharing your notes!',
      );
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text ?? '',
        isEmpty,
      );
      expect(find.text('Thank you for sharing your notes!'), findsOneWidget);

      // Alice sends a clickable KJV verse card into the DM -> Bob taps it -> jumps to KJV Reader.
      final dmId = dmConversationId(aliceSession.userId, bobSession.userId);
      await chatRepo.sendVerseMessage(
        conversationId: dmId,
        senderId: aliceSession.userId,
        senderName: aliceSession.displayName,
        anchor: ps23,
        caption: 'Read this verse!',
      );
      await tester.pumpAndSettle();

      expect(find.text('Psalms 23:1'), findsOneWidget);
      expect(find.textContaining('The LORD is my shepherd'), findsOneWidget);

      await tester.tap(find.text('Psalms 23:1'));
      await tester.pumpAndSettle();

      expect(find.text('Psalms 23'), findsOneWidget);
      expect(find.text('Highlighted Psalms 23:1'), findsOneWidget);

      authRepo.dispose();
      await appDb.close();
      kjvDb.close();
    },
  );

  testWidgets(
    'ShareNotesScreen prevents generating duplicate share codes for the same note and shows View Code instead',
    (WidgetTester tester) async {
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

      await authRepo.register(
        displayName: 'Bob Faith',
        email: 'bob@example.com',
        password: 'password123',
        channel: OtpChannel.email,
      );
      final bobSession = await authRepo.verifyRegistrationOtp(
        identifier: 'bob@example.com',
        code: MockAuthRepository.devOtpCode,
        channel: OtpChannel.email,
      );

      await appDb.upsertNote(
        ownerId: bobSession.userId,
        title: 'Romans 8 Study',
        body: 'No condemnation in Christ Jesus.',
        category: 'Study',
        anchors: const [
          VerseAnchor(
            bookId: 45,
            bookName: 'Romans',
            chapter: 8,
            verseStart: 1,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            kjvDatabaseProvider.overrideWithValue(kjvDb),
            appDatabaseProvider.overrideWithValue(appDb),
            isOnlineProvider.overrideWithValue(true),
            sessionStorageProvider.overrideWithValue(storage),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
          child: const KjvBibleApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Notes -> Share Notes.
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Share Notes'));
      await tester.pumpAndSettle();

      // Select the note and generate its share code.
      await tester.tap(find.text('Romans 8 Study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generate Share Code (1)'));
      await tester.pumpAndSettle();

      expect(find.textContaining('KJV-'), findsOneWidget);
      expect(find.text('Share Other Notes'), findsOneWidget);

      // Go back to note selection -> note is now locked with its existing code and cannot be selected again.
      await tester.tap(find.text('Share Other Notes'));
      await tester.pumpAndSettle();

      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('View Code'), findsOneWidget);
      expect(
        find.textContaining('Every note already has a share code'),
        findsOneWidget,
      );

      // Tapping View Code opens the existing share code view without creating a second code.
      await tester.tap(find.text('View Code'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Existing share code'), findsOneWidget);

      final shareRepo = MockShareCodeRepository(appDb);
      expect((await shareRepo.listMyCodes(bobSession.userId)).length, 1);

      authRepo.dispose();
      await appDb.close();
      kjvDb.close();
    },
  );
}
