import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:bible_app/features/auth/auth_models.dart';
import 'package:bible_app/features/notes/sync/notes_remote_repository.dart';
import 'package:bible_app/features/notes/sync/sync_service.dart';
import 'package:bible_app/features/share_codes/share_code_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('SyncService drains pending queue, respects LWW, and no-ops offline or as guest', () async {
    final remote = MockNotesRemoteRepository(db);
    var online = false;
    AuthSession? session;

    final sync = SyncService(
      appDb: db,
      remote: remote,
      prefs: prefs,
      isOnline: () => online,
      currentSession: () => session,
    );

    const anchor = VerseAnchor(
      bookId: 43,
      bookName: 'John',
      chapter: 3,
      verseStart: 16,
    );

    final noteId = await db.upsertNote(
      title: 'Guest Note',
      body: 'For God so loved the world',
      category: 'Study',
      anchors: const [anchor],
    );

    // Offline + guest -> no-op.
    expect(await sync.syncNow(), isFalse);
    expect((await db.getPendingQueue()).length, 1);

    // Sign in + go online -> migrate guest notes then sync.
    session = const AuthSession(
      userId: 'user-1',
      displayName: 'User One',
      email: 'u1@example.com',
      isMock: true,
    );
    online = true;

    final migrated = await db.migrateGuestNotesToUser(session.userId);
    expect(migrated, 1);

    expect(await sync.syncNow(), isTrue);
    expect(await db.getPendingQueue(), isEmpty);

    final localAfterSync = await db.getNoteById(noteId);
    expect(localAfterSync?.note.syncStatus, 'synced');

    // Remote newer note pulls down via LWW.
    final remoteNewerTime = DateTime.now().toUtc().add(const Duration(minutes: 5));
    await remote.upsertNotes([
      RemoteNotePayload(
        id: 'remote-note-1',
        ownerId: 'user-1',
        title: 'From Another Device',
        body: 'Synced body',
        category: 'Prayer',
        anchors: const [anchor],
        updatedAt: remoteNewerTime,
        isDeleted: false,
      ),
    ]);

    expect(await sync.syncNow(), isTrue);
    final pulled = await db.getNoteById('remote-note-1');
    expect(pulled, isNotNull);
    expect(pulled!.note.title, 'From Another Device');
    expect(pulled.anchors.first.displayLabel, 'John 3:16');
  });

  test('Share codes enforce Public/Private privacy and preserve verse anchors offline after import', () async {
    final shareRepo = MockShareCodeRepository(db);
    const ps23 = VerseAnchor(
      bookId: 19,
      bookName: 'Psalms',
      chapter: 23,
      verseStart: 1,
      verseEnd: 3,
    );

    final noteId1 = await db.upsertNote(
      ownerId: 'user-a',
      title: 'Shepherd Notes',
      body: 'He leadeth me beside the still waters.',
      category: 'Devotional',
      anchors: const [ps23],
    );
    final noteId2 = await db.upsertNote(
      ownerId: 'user-a',
      title: 'Private Shepherd Journal',
      body: 'Personal reflections on Psalm 23.',
      category: 'Devotional',
      anchors: const [ps23],
    );
    final note1 = (await db.getNoteById(noteId1))!;
    final note2 = (await db.getNoteById(noteId2))!;

    final publicPack = await shareRepo.generateCode(
      ownerId: 'user-a',
      notes: [note1],
      title: 'Public Psalms',
      isPublic: true,
    );
    final privatePack = await shareRepo.generateCode(
      ownerId: 'user-a',
      notes: [note2],
      title: 'Private Study',
      isPublic: false,
    );

    expect(publicPack.code, startsWith('KJV-'));
    expect(privatePack.code, startsWith('KJV-'));
    expect(publicPack.noteIds, [note1.note.id]);
    expect(privatePack.noteIds, [note2.note.id]);

    // Enforces 1 share code per note: attempting to share note1 again fails.
    await expectLater(
      shareRepo.generateCode(
        ownerId: 'user-a',
        notes: [note1],
        title: 'Duplicate Pack',
        isPublic: false,
      ),
      throwsA(
        isA<ShareCodeException>().having(
          (e) => e.message,
          'message',
          contains(publicPack.code),
        ),
      ),
    );

    // Deleting a share code frees the note so it can be shared again.
    await shareRepo.deleteCode(code: publicPack.code, ownerId: 'user-a');
    final regenerated = await shareRepo.generateCode(
      ownerId: 'user-a',
      notes: [note1],
      title: 'Public Psalms',
      isPublic: true,
    );
    expect(regenerated.code, startsWith('KJV-'));

    // Rule 5: Public listing strictly excludes private packs.
    final publicList = await shareRepo.listPublicCodesByOwner('user-a');
    expect(publicList.map((c) => c.code), [regenerated.code]);

    // Toggling visibility updates public listing immediately.
    await shareRepo.updateVisibility(
      code: privatePack.code,
      ownerId: 'user-a',
      isPublic: true,
    );
    final updatedList = await shareRepo.listPublicCodesByOwner('user-a');
    expect(
      updatedList.map((c) => c.code).toSet(),
      {regenerated.code, privatePack.code},
    );

    // Import private pack for User B -> preserves all verse anchors locally (Rule 4).
    final importedCount = await shareRepo.importCode(
      code: privatePack.code,
      targetOwnerId: 'user-b',
    );
    expect(importedCount, 1);

    final importedNotes =
        await db.watchActiveNotes(onlyImported: true).first;
    expect(importedNotes.length, 1);
    expect(importedNotes.first.note.sourceCode, privatePack.code);
    expect(importedNotes.first.note.ownerId, 'user-b');
    expect(importedNotes.first.anchors.first.displayLabel, 'Psalms 23:1-3');
  });

  test('RemoteNotePayload round-trips Firestore Timestamp and VerseAnchors matching firestore.rules', () {
    final nowUtc = DateTime.utc(2026, 11, 21, 8, 30, 0);
    final payload = RemoteNotePayload(
      id: 'note-uuid-1',
      ownerId: 'uid-123',
      title: 'Grace',
      body: 'By grace are ye saved.',
      category: 'Study',
      isPinned: true,
      anchors: const [
        VerseAnchor(
          id: 'anchor-1',
          bookId: 49,
          bookName: 'Ephesians',
          chapter: 2,
          verseStart: 8,
          verseEnd: 9,
        ),
      ],
      updatedAt: nowUtc,
      isDeleted: false,
    );

    final firestoreMap = payload.toFirestore();
    expect(firestoreMap['updatedAt'], isA<Timestamp>());
    expect(
      firestoreMap.keys.toSet(),
      {
        'id',
        'ownerId',
        'title',
        'body',
        'category',
        'isPinned',
        'anchors',
        'updatedAt',
        'isDeleted',
      },
    );

    final roundTrip = RemoteNotePayload.fromFirestore(firestoreMap);
    expect(roundTrip.id, 'note-uuid-1');
    expect(roundTrip.ownerId, 'uid-123');
    expect(roundTrip.isPinned, isTrue);
    expect(roundTrip.updatedAt, nowUtc);
    expect(roundTrip.anchors.single.displayLabel, 'Ephesians 2:8-9');

    // Legacy Firestore docs without isPinned default safely to false.
    final legacyMap = Map<String, dynamic>.from(firestoreMap)..remove('isPinned');
    expect(RemoteNotePayload.fromFirestore(legacyMap).isPinned, isFalse);
  });
}
