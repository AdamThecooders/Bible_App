import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:bible_app/features/auth/auth_models.dart';
import 'package:bible_app/features/chat/chat_models.dart';
import 'package:bible_app/features/chat/chat_repository.dart';
import 'package:bible_app/features/friends/friends_models.dart';
import 'package:bible_app/features/friends/friends_repository.dart';
import 'package:bible_app/features/profile/profile_repository.dart';
import 'package:bible_app/features/share_codes/share_code_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late MockProfileRepository profileRepo;
  late MockFriendsRepository friendsRepo;
  late MockShareCodeRepository shareRepo;
  late MockChatRepository chatRepo;

  const alice = AuthSession(
    userId: 'uid-alice',
    displayName: 'Alice Grace',
    email: 'alice@example.com',
    isMock: true,
  );
  const bob = AuthSession(
    userId: 'uid-bob',
    displayName: 'Bob Faith',
    email: 'bob@example.com',
    isMock: true,
  );
  const charlie = AuthSession(
    userId: 'uid-charlie',
    displayName: 'Charlie Hope',
    email: 'charlie@example.com',
    isMock: true,
  );

  setUp(() async {
    db = AppDatabase.inMemory();
    profileRepo = MockProfileRepository(db);
    friendsRepo = MockFriendsRepository(db);
    shareRepo = MockShareCodeRepository(db);
    chatRepo = MockChatRepository(db);

    await profileRepo.ensureProfile(alice);
    await profileRepo.ensureProfile(bob);
    await profileRepo.ensureProfile(charlie);
  });

  tearDown(() async {
    await db.close();
  });

  test('hashEmailForLookup normalizes case/whitespace to 64-char hex SHA-256', () {
    final h1 = hashEmailForLookup('  Alice@Example.COM ');
    final h2 = hashEmailForLookup('alice@example.com');
    expect(h1, h2);
    expect(h1.length, 64);
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(h1), isTrue);
  });

  test('Module 8: friend search, request lifecycle, block enforcement, and Rule 5 public-only codes', () async {
    // Search by display name & exact email, excluding self.
    final byName = await friendsRepo.searchUsers(
      query: 'bob',
      excludeUid: alice.userId,
    );
    expect(byName.map((p) => p.uid), [bob.userId]);

    final byEmail = await friendsRepo.searchUsers(
      query: 'CHARLIE@example.com',
      excludeUid: alice.userId,
    );
    expect(byEmail.map((p) => p.uid), [charlie.userId]);

    // Alice sends friend request to Bob.
    await friendsRepo.sendFriendRequest(
      currentUid: alice.userId,
      targetUid: bob.userId,
    );
    final bobIncoming = await friendsRepo.watchRelationships(bob.userId).first;
    expect(bobIncoming.length, 1);
    expect(bobIncoming.single.friendship.isIncomingFor(bob.userId), isTrue);

    // Bob accepts request.
    final pairId = friendshipPairId(alice.userId, bob.userId);
    await friendsRepo.acceptFriendRequest(
      pairId: pairId,
      currentUid: bob.userId,
    );
    final aliceFriends = await friendsRepo.watchRelationships(alice.userId).first;
    expect(aliceFriends.single.friendship.status, FriendshipStatus.accepted);

    // Rule 5: Alice creates Code 1 (Public) and Code 2 (Private).
    const rom8 = VerseAnchor(
      bookId: 45,
      bookName: 'Romans',
      chapter: 8,
      verseStart: 28,
    );
    final noteId1 = await db.upsertNote(
      ownerId: alice.userId,
      title: 'All Things Together for Good',
      body: 'Encouragement in trials.',
      category: 'Study',
      anchors: const [rom8],
    );
    final noteId2 = await db.upsertNote(
      ownerId: alice.userId,
      title: 'Private Prayer Reflection',
      body: 'Quiet prayers for the week.',
      category: 'Prayer',
      anchors: const [rom8],
    );
    final note1 = (await db.getNoteById(noteId1))!;
    final note2 = (await db.getNoteById(noteId2))!;

    final publicCode = await shareRepo.generateCode(
      ownerId: alice.userId,
      notes: [note1],
      title: 'Public Romans Notes',
      isPublic: true,
    );
    final privateCode = await shareRepo.generateCode(
      ownerId: alice.userId,
      notes: [note2],
      title: 'Private Journal',
      isPublic: false,
    );

    // Friend profile public listing strictly excludes privateCode (Rule 5).
    final visibleToBob = await shareRepo.listPublicCodesByOwner(alice.userId);
    expect(visibleToBob.map((c) => c.code), [publicCode.code]);
    expect(visibleToBob.map((c) => c.code), isNot(contains(privateCode.code)));

    // Bob imports Alice's public code -> local SQLite preserves VerseAnchor (Rule 4).
    final importedCount = await shareRepo.importCode(
      code: publicCode.code,
      targetOwnerId: bob.userId,
    );
    expect(importedCount, 1);
    final imported = await db.watchActiveNotes(onlyImported: true).first;
    expect(imported.single.note.sourceCode, publicCode.code);
    expect(imported.single.anchors.single.displayLabel, 'Romans 8:28');

    // Blocking prevents re-requesting until blocker unblocks.
    await friendsRepo.blockUser(
      currentUid: alice.userId,
      targetUid: bob.userId,
    );
    await expectLater(
      friendsRepo.sendFriendRequest(
        currentUid: bob.userId,
        targetUid: alice.userId,
      ),
      throwsA(isA<FriendsException>()),
    );
    await expectLater(
      friendsRepo.unblockUser(pairId: pairId, currentUid: bob.userId),
      throwsA(isA<FriendsException>()),
    );
    await friendsRepo.unblockUser(pairId: pairId, currentUid: alice.userId);
    expect(await friendsRepo.watchRelationships(alice.userId).first, isEmpty);
  });

  test('Module 9: 1-on-1 DM requires friendship, deduplicates thread, tracks unread, and shares verse & code cards', () async {
    const alicePub = PublicProfile(uid: 'uid-alice', displayName: 'Alice Grace');
    const bobPub = PublicProfile(uid: 'uid-bob', displayName: 'Bob Faith');

    // DM denied before accepted friendship.
    await expectLater(
      chatRepo.openOrCreateDm(currentUser: alicePub, friend: bobPub),
      throwsA(isA<ChatException>()),
    );

    // Become friends.
    await friendsRepo.sendFriendRequest(
      currentUid: alice.userId,
      targetUid: bob.userId,
    );
    await friendsRepo.acceptFriendRequest(
      pairId: friendshipPairId(alice.userId, bob.userId),
      currentUid: bob.userId,
    );

    // Deterministic DM deduplication regardless of who opens it.
    final dm1 = await chatRepo.openOrCreateDm(
      currentUser: alicePub,
      friend: bobPub,
    );
    final dm2 = await chatRepo.openOrCreateDm(
      currentUser: bobPub,
      friend: alicePub,
    );
    expect(dm1.id, dm2.id);
    expect(dm1.id, dmConversationId(alice.userId, bob.userId));

    // Exchange text, verse card, and share code card.
    await chatRepo.sendTextMessage(
      conversationId: dm1.id,
      senderId: alice.userId,
      senderName: alice.displayName,
      text: 'Grace and peace, Bob!',
    );

    const john316 = VerseAnchor(
      bookId: 43,
      bookName: 'John',
      chapter: 3,
      verseStart: 16,
    );
    await chatRepo.sendVerseMessage(
      conversationId: dm1.id,
      senderId: alice.userId,
      senderName: alice.displayName,
      anchor: john316,
      caption: 'Today memory verse',
    );

    final noteId = await db.upsertNote(
      ownerId: alice.userId,
      title: 'Gospel Note',
      body: 'For God so loved the world.',
      category: 'Study',
      anchors: const [john316],
    );
    final codeSummary = await shareRepo.generateCode(
      ownerId: alice.userId,
      notes: [(await db.getNoteById(noteId))!],
      title: 'Gospel Pack',
      isPublic: false,
    );

    await chatRepo.sendShareCodeMessage(
      conversationId: dm1.id,
      senderId: alice.userId,
      senderName: alice.displayName,
      code: codeSummary,
    );

    final convForBobBefore = (await chatRepo.watchConversation(dm1.id).first)!;
    expect(convForBobBefore.hasUnreadFor(bob.userId), isTrue);
    expect(convForBobBefore.hasUnreadFor(alice.userId), isFalse);

    await chatRepo.markConversationRead(
      conversationId: dm1.id,
      userId: bob.userId,
    );
    final convForBobAfter = (await chatRepo.watchConversation(dm1.id).first)!;
    expect(convForBobAfter.hasUnreadFor(bob.userId), isFalse);

    final msgs = await chatRepo.watchMessages(dm1.id).first;
    expect(msgs.length, 3);
    expect(msgs.any((m) => m.type == ChatMessageType.text), isTrue);
    expect(
      msgs.firstWhere((m) => m.type == ChatMessageType.verse).verseAnchor?.displayLabel,
      'John 3:16',
    );
    expect(
      msgs.firstWhere((m) => m.type == ChatMessageType.shareCode).shareCode,
      codeSummary.code,
    );
  });

  test('Module 9: 3-user Group Chat supports live messaging, adding members, renaming, and leaving', () async {
    const alicePub = PublicProfile(uid: 'uid-alice', displayName: 'Alice Grace');
    const bobPub = PublicProfile(uid: 'uid-bob', displayName: 'Bob Faith');
    const charliePub =
        PublicProfile(uid: 'uid-charlie', displayName: 'Charlie Hope');

    final gc = await chatRepo.createGroupChat(
      title: 'Psalms Fellowship',
      creator: alicePub,
      invitedFriends: const [bobPub, charliePub],
    );

    expect(gc.isGroup, isTrue);
    expect(gc.memberIds.toSet(), {alice.userId, bob.userId, charlie.userId});

    await chatRepo.sendTextMessage(
      conversationId: gc.id,
      senderId: bob.userId,
      senderName: bob.displayName,
      text: 'Reading Psalm 23 tonight!',
    );
    await chatRepo.sendTextMessage(
      conversationId: gc.id,
      senderId: charlie.userId,
      senderName: charlie.displayName,
      text: 'Count me in!',
    );

    final charlieConvs = await chatRepo.watchConversations(charlie.userId).first;
    expect(charlieConvs.map((c) => c.id), [gc.id]);

    // Rename & add a 4th member.
    await chatRepo.renameGroup(
      conversationId: gc.id,
      newTitle: 'Psalms & Proverbs GC',
    );
    const davidPub = PublicProfile(uid: 'uid-david', displayName: 'David Joy');
    await chatRepo.addGroupMembers(
      conversationId: gc.id,
      actorId: alice.userId,
      actorName: alice.displayName,
      newMembers: const [davidPub],
    );
    final updated = (await chatRepo.watchConversation(gc.id).first)!;
    expect(updated.title, 'Psalms & Proverbs GC');
    expect(updated.memberIds.length, 4);

    // Charlie leaves the group.
    await chatRepo.leaveGroup(
      conversationId: gc.id,
      userId: charlie.userId,
      actorName: charlie.displayName,
    );
    final afterLeave = (await chatRepo.watchConversation(gc.id).first)!;
    expect(afterLeave.memberIds, isNot(contains(charlie.userId)));
    expect(
      await chatRepo.watchConversations(charlie.userId).first,
      isEmpty,
    );
  });

  test('Phase 3 Firestore serialization matches firestore.rules field allowlists', () {
    final now = DateTime.utc(2026, 11, 21, 14, 0);
    final friendship = FriendshipRecord(
      pairId: 'uid-alice_uid-bob',
      participants: const ['uid-alice', 'uid-bob'],
      requesterId: 'uid-alice',
      addresseeId: 'uid-bob',
      status: FriendshipStatus.accepted,
      createdAt: now,
      updatedAt: now,
    );
    final fMap = friendship.toFirestore();
    expect(
      fMap.keys.toSet(),
      {
        'pairId',
        'participants',
        'requesterId',
        'addresseeId',
        'status',
        'blockedBy',
        'createdAt',
        'updatedAt',
      },
    );
    expect(fMap['createdAt'], isA<Timestamp>());

    const anchor = VerseAnchor(
      bookId: 19,
      bookName: 'Psalms',
      chapter: 23,
      verseStart: 1,
    );
    final msg = ChatMessage(
      id: 'msg-1',
      conversationId: 'dm_uid-alice_uid-bob',
      senderId: 'uid-alice',
      senderName: 'Alice Grace',
      type: ChatMessageType.verse,
      text: 'The Lord is my shepherd',
      verseAnchor: anchor,
      createdAt: now,
    );
    final mMap = msg.toFirestore();
    expect(
      mMap.keys.toSet(),
      {
        'id',
        'senderId',
        'senderName',
        'type',
        'text',
        'verseAnchor',
        'shareCode',
        'shareCodeTitle',
        'shareCodeNoteCount',
        'createdAt',
      },
    );
    final roundTrip = ChatMessage.fromFirestore(
      'dm_uid-alice_uid-bob',
      'msg-1',
      mMap,
    );
    expect(roundTrip.verseAnchor?.displayLabel, 'Psalms 23:1');
  });
}
