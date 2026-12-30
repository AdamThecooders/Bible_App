import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../verse_link/verse_anchor.dart';

part 'app_database.g.dart';

class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get category => text().withDefault(const Constant('General'))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isImported => boolean().withDefault(const Constant(false))();
  TextColumn get sourceCode => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class NoteVerseAnchors extends Table {
  TextColumn get id => text()();
  TextColumn get noteId =>
      text().references(Notes, #id, onDelete: KeyAction.cascade)();
  IntColumn get bookId => integer()();
  TextColumn get bookName => text()();
  IntColumn get chapter => integer()();
  IntColumn get verseStart => integer()();
  IntColumn get verseEnd => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PendingSyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()(); // 'upsert' | 'delete'
  DateTimeColumn get queuedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Persistent mock cloud notes table used ONLY when `AppConfig.isMockBackend` is true.
class MockCloudNotes extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get category => text()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  TextColumn get anchorsJson => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Persistent mock shared note packs table used ONLY in mock mode.
class MockSharedPacks extends Table {
  TextColumn get code => text()();
  TextColumn get ownerId => text()();
  TextColumn get title => text()();
  BoolColumn get isPublic => boolean().withDefault(const Constant(false))();
  TextColumn get payloadJson => text()();
  IntColumn get noteCount => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {code};
}

/// Persistent mock user profiles table used ONLY in mock mode.
class MockProfiles extends Table {
  TextColumn get userId => text()();
  TextColumn get displayName => text()();
  TextColumn get bio => text().withDefault(const Constant(''))();
  TextColumn get email => text().nullable()();
  TextColumn get phone => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {userId};
}

/// Persistent mock friendships table used ONLY in mock mode (Module 8).
class MockFriendships extends Table {
  TextColumn get pairId => text()();
  TextColumn get requesterId => text()();
  TextColumn get addresseeId => text()();
  TextColumn get status => text()(); // 'pending' | 'accepted' | 'blocked'
  TextColumn get blockedBy => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {pairId};
}

/// Persistent mock conversations table used ONLY in mock mode (Module 9).
class MockConversations extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()(); // 'dm' | 'group'
  TextColumn get dmPairId => text().nullable()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text()();
  TextColumn get memberIdsJson => text()();
  TextColumn get memberNamesJson => text()();
  TextColumn get lastMessageText => text().withDefault(const Constant(''))();
  TextColumn get lastMessageSenderId => text().nullable()();
  TextColumn get lastMessageType =>
      text().withDefault(const Constant('system'))();
  DateTimeColumn get lastMessageAt => dateTime()();
  TextColumn get lastReadAtJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Persistent mock messages table used ONLY in mock mode (Module 9).
class MockMessages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  TextColumn get senderId => text()();
  TextColumn get senderName => text()();
  TextColumn get type => text()(); // 'text' | 'verse' | 'share_code' | 'system'
  TextColumn get bodyText => text().withDefault(const Constant(''))();
  TextColumn get verseAnchorJson => text().nullable()();
  TextColumn get shareCode => text().nullable()();
  TextColumn get shareCodeTitle => text().nullable()();
  IntColumn get shareCodeNoteCount => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline verse bookmarks that can link directly to Study Notes (and back to the KJV Reader).
class VerseBookmarks extends Table {
  TextColumn get id => text()(); // '${bookId}_${chapter}_${verseStart}'
  IntColumn get bookId => integer()();
  TextColumn get bookName => text()();
  IntColumn get chapter => integer()();
  IntColumn get verseStart => integer()();
  IntColumn get verseEnd => integer().nullable()();
  TextColumn get noteId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// User-created custom Reading Plans stored 100% offline.
class CustomReadingPlans extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('Custom'))();
  TextColumn get daysJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Active and past Reading Plan enrollments (template or custom plans).
class ReadingPlanEnrollments extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get lastCompletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Day-level completion tracking for an enrolled Reading Plan.
class ReadingPlanDayCompletions extends Table {
  TextColumn get id => text()(); // '${enrollmentId}_$dayNumber'
  TextColumn get enrollmentId => text().references(
        ReadingPlanEnrollments,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get dayNumber => integer()();
  DateTimeColumn get completedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class NoteWithAnchors {
  const NoteWithAnchors({
    required this.note,
    required this.anchors,
  });

  final Note note;
  final List<VerseAnchor> anchors;
}

class BookmarkWithNotes {
  const BookmarkWithNotes({
    required this.bookmark,
    required this.linkedNotes,
  });

  final VerseBookmark bookmark;
  final List<NoteWithAnchors> linkedNotes;

  VerseAnchor get anchor => VerseAnchor(
        bookId: bookmark.bookId,
        bookName: bookmark.bookName,
        chapter: bookmark.chapter,
        verseStart: bookmark.verseStart,
        verseEnd: bookmark.verseEnd,
      );
}

class SharedNoteDraft {
  const SharedNoteDraft({
    required this.title,
    required this.body,
    required this.category,
    required this.anchors,
  });

  final String title;
  final String body;
  final String category;
  final List<VerseAnchor> anchors;
}

@DriftDatabase(
  tables: [
    Notes,
    NoteVerseAnchors,
    PendingSyncQueue,
    MockCloudNotes,
    MockSharedPacks,
    MockProfiles,
    MockFriendships,
    MockConversations,
    MockMessages,
    VerseBookmarks,
    CustomReadingPlans,
    ReadingPlanEnrollments,
    ReadingPlanDayCompletions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.openLocal() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationSupportDirectory();
        final file = File(p.join(dir.path, 'app_data.db'));
        return NativeDatabase.createInBackground(file);
      }),
    );
  }

  factory AppDatabase.inMemory() => AppDatabase(NativeDatabase.memory());

  static const _uuid = Uuid();

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(mockCloudNotes);
            await m.createTable(mockSharedPacks);
            await m.createTable(mockProfiles);
          }
          if (from < 3) {
            await m.createTable(mockFriendships);
            await m.createTable(mockConversations);
            await m.createTable(mockMessages);
          }
          if (from < 4) {
            await m.createTable(verseBookmarks);
          }
          if (from < 5) {
            await m.addColumn(notes, notes.isPinned);
            await m.addColumn(mockCloudNotes, mockCloudNotes.isPinned);
          }
          if (from < 6) {
            await m.createTable(customReadingPlans);
            await m.createTable(readingPlanEnrollments);
            await m.createTable(readingPlanDayCompletions);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Stream<List<NoteWithAnchors>> watchActiveNotes({
    String? category,
    String? searchQuery,
    bool onlyImported = false,
    String? ownerId,
  }) {
    final query = select(notes)
      ..where((n) => n.isDeleted.equals(false))
      ..orderBy([
        (n) => OrderingTerm.desc(n.isPinned),
        (n) => OrderingTerm.desc(n.updatedAt),
      ]);

    if (ownerId != null) {
      query.where((n) => n.ownerId.equals(ownerId) | n.ownerId.isNull());
    }
    if (onlyImported) {
      query.where((n) => n.isImported.equals(true));
    } else if (category != null && category != 'All') {
      query.where((n) => n.category.equals(category));
    }

    return query.watch().asyncMap((noteRows) async {
      final grouped = await _loadAnchorsForNotes(
        noteRows.map((n) => n.id).toList(growable: false),
      );
      final q = searchQuery?.trim().toLowerCase() ?? '';
      final results = <NoteWithAnchors>[];
      for (final n in noteRows) {
        final anchors = grouped[n.id] ?? const <VerseAnchor>[];
        if (q.isNotEmpty) {
          final matchesTitle = n.title.toLowerCase().contains(q);
          final matchesBody = n.body.toLowerCase().contains(q);
          final matchesAnchor =
              anchors.any((a) => a.displayLabel.toLowerCase().contains(q));
          if (!matchesTitle && !matchesBody && !matchesAnchor) continue;
        }
        results.add(NoteWithAnchors(note: n, anchors: anchors));
      }
      return results;
    });
  }

  Future<List<NoteWithAnchors>> getAllActiveNotes({String? ownerId}) async {
    final query = select(notes)
      ..where((n) => n.isDeleted.equals(false))
      ..orderBy([
        (n) => OrderingTerm.desc(n.isPinned),
        (n) => OrderingTerm.desc(n.updatedAt),
      ]);
    if (ownerId != null) {
      query.where((n) => n.ownerId.equals(ownerId) | n.ownerId.isNull());
    }
    final noteRows = await query.get();
    final grouped = await _loadAnchorsForNotes(
      noteRows.map((n) => n.id).toList(growable: false),
    );
    return noteRows
        .map(
          (n) => NoteWithAnchors(
            note: n,
            anchors: grouped[n.id] ?? const <VerseAnchor>[],
          ),
        )
        .toList(growable: false);
  }

  Future<NoteWithAnchors?> getNoteById(String noteId) async {
    final note = await (select(notes)..where((n) => n.id.equals(noteId)))
        .getSingleOrNull();
    if (note == null || note.isDeleted) return null;

    final grouped = await _loadAnchorsForNotes([noteId]);
    return NoteWithAnchors(
      note: note,
      anchors: grouped[noteId] ?? const <VerseAnchor>[],
    );
  }

  /// Returns notes by ID **including soft-deleted rows** so sync can push deletions.
  Future<List<NoteWithAnchors>> getNotesWithAnchorsByIds(
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const [];
    final noteRows =
        await (select(notes)..where((n) => n.id.isIn(ids))).get();
    final grouped = await _loadAnchorsForNotes(
      noteRows.map((n) => n.id).toList(growable: false),
    );
    return noteRows
        .map(
          (n) => NoteWithAnchors(
            note: n,
            anchors: grouped[n.id] ?? const <VerseAnchor>[],
          ),
        )
        .toList(growable: false);
  }

  /// Creates or updates a local note with client-generated UUID v4 & UTC timestamps.
  Future<String> upsertNote({
    String? id,
    String? ownerId,
    required String title,
    required String body,
    required String category,
    required List<VerseAnchor> anchors,
    bool? isPinned,
  }) async {
    final noteId = id ?? _uuid.v4();
    final nowUtc = DateTime.now().toUtc();

    await transaction(() async {
      final existing = await (select(notes)..where((n) => n.id.equals(noteId)))
          .getSingleOrNull();

      if (existing == null) {
        await into(notes).insert(
          NotesCompanion.insert(
            id: noteId,
            ownerId: Value(ownerId),
            title: title.trim(),
            body: body.trim(),
            category: Value(category),
            isPinned: Value(isPinned ?? false),
            createdAt: nowUtc,
            updatedAt: nowUtc,
            syncStatus: const Value('pending'),
          ),
        );
      } else {
        await (update(notes)..where((n) => n.id.equals(noteId))).write(
          NotesCompanion(
            ownerId: Value(ownerId ?? existing.ownerId),
            title: Value(title.trim()),
            body: Value(body.trim()),
            category: Value(category),
            isPinned: Value(isPinned ?? existing.isPinned),
            updatedAt: Value(nowUtc),
            syncStatus: const Value('pending'),
          ),
        );
      }

      await _replaceAnchors(noteId: noteId, anchors: anchors);
      await _enqueueSync(noteId: noteId, operation: 'upsert', nowUtc: nowUtc);
    });

    return noteId;
  }

  /// Appends [newAnchors] to an existing note without removing existing links,
  /// updating `updatedAt` and queueing the note for cloud sync.
  Future<NoteWithAnchors?> appendAnchorsToNote({
    required String noteId,
    required List<VerseAnchor> newAnchors,
    String? ownerId,
  }) async {
    if (newAnchors.isEmpty) return getNoteById(noteId);
    final nowUtc = DateTime.now().toUtc();

    await transaction(() async {
      final existing = await (select(notes)..where((n) => n.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null || existing.isDeleted) return;

      final currentGrouped = await _loadAnchorsForNotes([noteId]);
      final merged = List<VerseAnchor>.from(currentGrouped[noteId] ?? const []);
      for (final anchor in newAnchors) {
        if (!merged.contains(anchor)) {
          merged.add(anchor);
        }
      }

      await (update(notes)..where((n) => n.id.equals(noteId))).write(
        NotesCompanion(
          ownerId: Value(existing.ownerId ?? ownerId),
          updatedAt: Value(nowUtc),
          syncStatus: const Value('pending'),
        ),
      );
      await _replaceAnchors(noteId: noteId, anchors: merged);
      await _enqueueSync(noteId: noteId, operation: 'upsert', nowUtc: nowUtc);
    });

    return getNoteById(noteId);
  }

  /// Soft-deletes a note so offline deletions never collide during cloud sync.
  Future<void> softDeleteNote(String noteId) => softDeleteNotes([noteId]);

  /// Bulk soft-deletes selected notes in a single offline-safe transaction.
  Future<void> softDeleteNotes(Iterable<String> noteIds) async {
    final ids = noteIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final nowUtc = DateTime.now().toUtc();
    await transaction(() async {
      await (update(notes)..where((n) => n.id.isIn(ids))).write(
        NotesCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(nowUtc),
          syncStatus: const Value('pending'),
        ),
      );
      for (final noteId in ids) {
        await _enqueueSync(noteId: noteId, operation: 'delete', nowUtc: nowUtc);
      }
    });
  }

  /// Bulk updates the category for selected notes and queues them for cloud sync.
  Future<void> setNotesCategory(
    Iterable<String> noteIds,
    String category,
  ) async {
    final ids = noteIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final nowUtc = DateTime.now().toUtc();
    await transaction(() async {
      await (update(notes)..where((n) => n.id.isIn(ids))).write(
        NotesCompanion(
          category: Value(category),
          updatedAt: Value(nowUtc),
          syncStatus: const Value('pending'),
        ),
      );
      for (final noteId in ids) {
        await _enqueueSync(noteId: noteId, operation: 'upsert', nowUtc: nowUtc);
      }
    });
  }

  /// Bulk pins or unpins selected notes and queues them for cloud sync.
  Future<void> setNotesPinned(
    Iterable<String> noteIds,
    bool isPinned,
  ) async {
    final ids = noteIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final nowUtc = DateTime.now().toUtc();
    await transaction(() async {
      await (update(notes)..where((n) => n.id.isIn(ids))).write(
        NotesCompanion(
          isPinned: Value(isPinned),
          updatedAt: Value(nowUtc),
          syncStatus: const Value('pending'),
        ),
      );
      for (final noteId in ids) {
        await _enqueueSync(noteId: noteId, operation: 'upsert', nowUtc: nowUtc);
      }
    });
  }

  /// Migrates offline guest notes to an authenticated user (Module 5 post-login hook).
  Future<int> migrateGuestNotesToUser(String userId) async {
    return transaction(() async {
      final guestRows =
          await (select(notes)..where((n) => n.ownerId.isNull())).get();
      if (guestRows.isEmpty) return 0;

      final count = await (update(notes)..where((n) => n.ownerId.isNull()))
          .write(
        NotesCompanion(
          ownerId: Value(userId),
          syncStatus: const Value('pending'),
        ),
      );

      final nowUtc = DateTime.now().toUtc();
      for (final row in guestRows) {
        await _enqueueSync(
          noteId: row.id,
          operation: row.isDeleted ? 'delete' : 'upsert',
          nowUtc: nowUtc,
        );
      }
      return count;
    });
  }

  /// Ensures every local note belonging to [userId] whose `syncStatus` is not
  /// `'synced'` has an entry in `PendingSyncQueue` before upload.
  Future<int> enqueueUnsyncedNotesForUser(String userId) async {
    return transaction(() async {
      final unsyncedRows = await (select(notes)
            ..where(
              (n) =>
                  n.ownerId.equals(userId) & n.syncStatus.equals('synced').not(),
            ))
          .get();
      if (unsyncedRows.isEmpty) return 0;

      final existingQueue = await select(pendingSyncQueue).get();
      final queuedIds = existingQueue.map((q) => q.entityId).toSet();
      final nowUtc = DateTime.now().toUtc();
      var added = 0;
      for (final row in unsyncedRows) {
        if (queuedIds.contains(row.id)) continue;
        await _enqueueSync(
          noteId: row.id,
          operation: row.isDeleted ? 'delete' : 'upsert',
          nowUtc: nowUtc,
        );
        added++;
      }
      return added;
    });
  }

  Future<void> markNotesSynced(List<String> noteIds) async {
    if (noteIds.isEmpty) return;
    await transaction(() async {
      await (update(notes)..where((n) => n.id.isIn(noteIds))).write(
        const NotesCompanion(syncStatus: Value('synced')),
      );
      await (delete(pendingSyncQueue)
            ..where((q) => q.entityId.isIn(noteIds)))
          .go();
    });
  }

  /// Merges a remote note into local SQLite using Last-Write-Wins on UTC `updatedAt`.
  Future<void> upsertNoteFromRemote({
    required String id,
    required String ownerId,
    required String title,
    required String body,
    required String category,
    required DateTime updatedAt,
    required bool isDeleted,
    required List<VerseAnchor> anchors,
    bool isPinned = false,
    bool isImported = false,
    String? sourceCode,
  }) async {
    await transaction(() async {
      final existing = await (select(notes)..where((n) => n.id.equals(id)))
          .getSingleOrNull();
      final remoteUtc = updatedAt.toUtc();
      if (existing != null && !remoteUtc.isAfter(existing.updatedAt.toUtc())) {
        return;
      }

      if (existing == null) {
        await into(notes).insert(
          NotesCompanion.insert(
            id: id,
            ownerId: Value(ownerId),
            title: title,
            body: body,
            category: Value(category),
            isPinned: Value(isPinned),
            isImported: Value(isImported),
            sourceCode: Value(sourceCode),
            createdAt: remoteUtc,
            updatedAt: remoteUtc,
            isDeleted: Value(isDeleted),
            syncStatus: const Value('synced'),
          ),
        );
      } else {
        await (update(notes)..where((n) => n.id.equals(id))).write(
          NotesCompanion(
            ownerId: Value(ownerId),
            title: Value(title),
            body: Value(body),
            category: Value(category),
            isPinned: Value(isPinned),
            isImported: Value(isImported || existing.isImported),
            sourceCode: Value(sourceCode ?? existing.sourceCode),
            updatedAt: Value(remoteUtc),
            isDeleted: Value(isDeleted),
            syncStatus: const Value('synced'),
          ),
        );
      }

      await _replaceAnchors(noteId: id, anchors: anchors);
    });
  }

  /// Saves imported pack notes locally as independent copies with all anchors intact (Rule 4).
  Future<int> importSharedPackNotes({
    required String sourceCode,
    required String? ownerId,
    required List<SharedNoteDraft> items,
  }) async {
    if (items.isEmpty) return 0;
    final nowUtc = DateTime.now().toUtc();

    await transaction(() async {
      for (final item in items) {
        final noteId = _uuid.v4();
        await into(notes).insert(
          NotesCompanion.insert(
            id: noteId,
            ownerId: Value(ownerId),
            title: item.title,
            body: item.body,
            category: Value(item.category),
            isImported: const Value(true),
            sourceCode: Value(sourceCode),
            createdAt: nowUtc,
            updatedAt: nowUtc,
            syncStatus: Value(ownerId == null ? 'local' : 'pending'),
          ),
        );
        await _replaceAnchors(
          noteId: noteId,
          anchors: item.anchors,
          forceNewIds: true,
        );
        if (ownerId != null) {
          await _enqueueSync(
            noteId: noteId,
            operation: 'upsert',
            nowUtc: nowUtc,
          );
        }
      }
    });

    return items.length;
  }

  Future<int> clearSyncedNotesForUser(String userId) {
    return (delete(notes)
          ..where((n) => n.ownerId.equals(userId) & n.syncStatus.equals('synced')))
        .go();
  }

  Stream<int> watchPendingSyncCount() {
    return select(pendingSyncQueue).watch().map((rows) => rows.length);
  }

  Future<List<PendingSyncQueueData>> getPendingQueue() =>
      (select(pendingSyncQueue)
            ..orderBy([(q) => OrderingTerm.asc(q.queuedAt)]))
          .get();

  // ---------------------------------------------------------------------------
  // Offline Verse Bookmarks with Bidirectional Note Links
  // ---------------------------------------------------------------------------

  static String bookmarkIdFor(int bookId, int chapter, int verseStart) =>
      '${bookId}_${chapter}_$verseStart';

  Future<VerseBookmark> upsertBookmark({
    required VerseAnchor anchor,
    String? noteId,
  }) async {
    final id = bookmarkIdFor(anchor.bookId, anchor.chapter, anchor.verseStart);
    final nowUtc = DateTime.now().toUtc();
    final existing = await (select(verseBookmarks)..where((b) => b.id.equals(id)))
        .getSingleOrNull();

    if (existing == null) {
      await into(verseBookmarks).insert(
        VerseBookmarksCompanion.insert(
          id: id,
          bookId: anchor.bookId,
          bookName: anchor.bookName,
          chapter: anchor.chapter,
          verseStart: anchor.verseStart,
          verseEnd: Value(anchor.verseEnd),
          noteId: Value(noteId),
          createdAt: nowUtc,
        ),
      );
    } else if (noteId != null && existing.noteId != noteId) {
      await (update(verseBookmarks)..where((b) => b.id.equals(id))).write(
        VerseBookmarksCompanion(noteId: Value(noteId)),
      );
    }

    return (select(verseBookmarks)..where((b) => b.id.equals(id))).getSingle();
  }

  Future<void> linkBookmarkToNote({
    required String bookmarkId,
    required String noteId,
  }) async {
    await (update(verseBookmarks)..where((b) => b.id.equals(bookmarkId))).write(
      VerseBookmarksCompanion(noteId: Value(noteId)),
    );
  }

  Future<void> removeBookmark(String bookmarkId) async {
    await (delete(verseBookmarks)..where((b) => b.id.equals(bookmarkId))).go();
  }

  Stream<List<VerseBookmark>> watchChapterBookmarks(int bookId, int chapter) {
    return (select(verseBookmarks)
          ..where((b) => b.bookId.equals(bookId) & b.chapter.equals(chapter))
          ..orderBy([(b) => OrderingTerm.asc(b.verseStart)]))
        .watch();
  }

  /// Watches every active bookmark paired with all active Study Notes linked to it
  /// (either via direct `bookmark.noteId` or via a matching `NoteVerseAnchors` entry).
  Stream<List<BookmarkWithNotes>> watchAllBookmarksWithNotes() {
    // Re-evaluate whenever bookmarks, notes, or anchors change by watching notes
    // and bookmarks via custom table-aware query trigger.
    return customSelect(
      'SELECT id FROM verse_bookmarks ORDER BY created_at DESC',
      readsFrom: {verseBookmarks, notes, noteVerseAnchors},
    ).watch().asyncMap((_) async {
      final rows = await (select(verseBookmarks)
            ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
          .get();
      if (rows.isEmpty) return const <BookmarkWithNotes>[];

      final allNotes = await getAllActiveNotes();
      return rows.map((b) {
        final matching = <NoteWithAnchors>[];
        final seenIds = <String>{};
        for (final n in allNotes) {
          final isDirect = b.noteId != null && n.note.id == b.noteId;
          final hasAnchor = n.anchors.any((a) {
            if (a.bookId != b.bookId || a.chapter != b.chapter) return false;
            if (a.verseStart == 0) return false;
            final end = a.verseEnd ?? a.verseStart;
            return b.verseStart >= a.verseStart && b.verseStart <= end;
          });
          if ((isDirect || hasAnchor) && seenIds.add(n.note.id)) {
            matching.add(n);
          }
        }
        return BookmarkWithNotes(bookmark: b, linkedNotes: matching);
      }).toList(growable: false);
    });
  }

  /// Watches a map of `verseNumber -> List<NoteWithAnchors>` for a given chapter
  /// so the Bible Reader can show clickable Note badges inline on verses.
  Stream<Map<int, List<NoteWithAnchors>>> watchChapterLinkedNotes(
    int bookId,
    int chapter,
  ) {
    return customSelect(
      'SELECT 1',
      readsFrom: {notes, noteVerseAnchors, verseBookmarks},
    ).watch().asyncMap((_) async {
      final allNotes = await getAllActiveNotes();
      final chapterBookmarks = await (select(verseBookmarks)
            ..where(
              (b) => b.bookId.equals(bookId) & b.chapter.equals(chapter),
            ))
          .get();

      final byVerse = <int, List<NoteWithAnchors>>{};
      void attach(int verse, NoteWithAnchors note) {
        final list = byVerse.putIfAbsent(verse, () => []);
        if (!list.any((existing) => existing.note.id == note.note.id)) {
          list.add(note);
        }
      }

      for (final n in allNotes) {
        for (final a in n.anchors) {
          if (a.bookId != bookId || a.chapter != chapter || a.verseStart <= 0) {
            continue;
          }
          final end = a.verseEnd ?? a.verseStart;
          for (var v = a.verseStart; v <= end; v++) {
            attach(v, n);
          }
        }
        for (final b in chapterBookmarks) {
          if (b.noteId != null && b.noteId == n.note.id) {
            attach(b.verseStart, n);
          }
        }
      }
      return byVerse;
    });
  }

  Future<Map<String, List<VerseAnchor>>> _loadAnchorsForNotes(
    List<String> noteIds,
  ) async {
    if (noteIds.isEmpty) return const {};
    final anchorRows = await (select(noteVerseAnchors)
          ..where((a) => a.noteId.isIn(noteIds))
          ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
        .get();

    final grouped = <String, List<VerseAnchor>>{};
    for (final row in anchorRows) {
      grouped.putIfAbsent(row.noteId, () => []).add(
            VerseAnchor(
              id: row.id,
              bookId: row.bookId,
              bookName: row.bookName,
              chapter: row.chapter,
              verseStart: row.verseStart,
              verseEnd: row.verseEnd,
            ),
          );
    }
    return grouped;
  }

  Future<void> _replaceAnchors({
    required String noteId,
    required List<VerseAnchor> anchors,
    bool forceNewIds = false,
  }) async {
    await (delete(noteVerseAnchors)..where((a) => a.noteId.equals(noteId)))
        .go();
    for (var i = 0; i < anchors.length; i++) {
      final anchor = anchors[i];
      await into(noteVerseAnchors).insert(
        NoteVerseAnchorsCompanion.insert(
          id: forceNewIds ? _uuid.v4() : (anchor.id ?? _uuid.v4()),
          noteId: noteId,
          bookId: anchor.bookId,
          bookName: anchor.bookName,
          chapter: anchor.chapter,
          verseStart: anchor.verseStart,
          verseEnd: Value(anchor.verseEnd),
          sortOrder: Value(i),
        ),
      );
    }
  }

  Future<void> _enqueueSync({
    required String noteId,
    required String operation,
    required DateTime nowUtc,
  }) async {
    await (delete(pendingSyncQueue)
          ..where((q) => q.entityId.equals(noteId)))
        .go();
    await into(pendingSyncQueue).insert(
      PendingSyncQueueCompanion.insert(
        id: _uuid.v4(),
        entityType: 'note',
        entityId: noteId,
        operation: operation,
        queuedAt: nowUtc,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Offline Reading Plans (Templates + Custom Plans + Progress)
  // ---------------------------------------------------------------------------

  Stream<List<CustomReadingPlan>> watchCustomReadingPlans() {
    return (select(customReadingPlans)
          ..orderBy([(p) => OrderingTerm.desc(p.updatedAt)]))
        .watch();
  }

  Future<CustomReadingPlan?> getCustomReadingPlan(String id) {
    return (select(customReadingPlans)..where((p) => p.id.equals(id)))
        .getSingleOrNull();
  }

  Future<CustomReadingPlan> saveCustomReadingPlan({
    String? id,
    required String title,
    String description = '',
    String category = 'Custom',
    required String daysJson,
  }) async {
    final planId = id ?? _uuid.v4();
    final nowUtc = DateTime.now().toUtc();
    final existing = await getCustomReadingPlan(planId);
    if (existing == null) {
      await into(customReadingPlans).insert(
        CustomReadingPlansCompanion.insert(
          id: planId,
          title: title.trim(),
          description: Value(description.trim()),
          category: Value(category.trim().isEmpty ? 'Custom' : category.trim()),
          daysJson: daysJson,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      );
    } else {
      await (update(customReadingPlans)..where((p) => p.id.equals(planId)))
          .write(
        CustomReadingPlansCompanion(
          title: Value(title.trim()),
          description: Value(description.trim()),
          category: Value(category.trim().isEmpty ? 'Custom' : category.trim()),
          daysJson: Value(daysJson),
          updatedAt: Value(nowUtc),
        ),
      );
    }
    return (select(customReadingPlans)..where((p) => p.id.equals(planId)))
        .getSingle();
  }

  Future<void> deleteCustomReadingPlan(String planId) async {
    await transaction(() async {
      await (delete(readingPlanEnrollments)
            ..where((e) => e.planId.equals(planId)))
          .go();
      await (delete(customReadingPlans)..where((p) => p.id.equals(planId)))
          .go();
    });
  }

  Stream<List<ReadingPlanEnrollment>> watchAllEnrollments() {
    return (select(readingPlanEnrollments)
          ..orderBy([
            (e) => OrderingTerm.desc(e.isActive),
            (e) => OrderingTerm.desc(e.startedAt),
          ]))
        .watch();
  }

  Stream<ReadingPlanEnrollment?> watchActiveEnrollment() {
    return (select(readingPlanEnrollments)
          ..where((e) => e.isActive.equals(true))
          ..orderBy([(e) => OrderingTerm.desc(e.startedAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<ReadingPlanEnrollment> startReadingPlan(String planId) async {
    final nowUtc = DateTime.now().toUtc();
    return transaction(() async {
      await update(readingPlanEnrollments).write(
        const ReadingPlanEnrollmentsCompanion(isActive: Value(false)),
      );
      final existing = await (select(readingPlanEnrollments)
            ..where((e) => e.planId.equals(planId))
            ..limit(1))
          .getSingleOrNull();
      if (existing != null) {
        await (update(readingPlanEnrollments)
              ..where((e) => e.id.equals(existing.id)))
            .write(
          ReadingPlanEnrollmentsCompanion(
            isActive: const Value(true),
            startedAt: Value(existing.startedAt),
          ),
        );
        return (select(readingPlanEnrollments)
              ..where((e) => e.id.equals(existing.id)))
            .getSingle();
      }
      final newId = _uuid.v4();
      await into(readingPlanEnrollments).insert(
        ReadingPlanEnrollmentsCompanion.insert(
          id: newId,
          planId: planId,
          isActive: const Value(true),
          startedAt: nowUtc,
        ),
      );
      return (select(readingPlanEnrollments)..where((e) => e.id.equals(newId)))
          .getSingle();
    });
  }

  Future<void> setActiveEnrollment(String enrollmentId) async {
    await transaction(() async {
      await update(readingPlanEnrollments).write(
        const ReadingPlanEnrollmentsCompanion(isActive: Value(false)),
      );
      await (update(readingPlanEnrollments)
            ..where((e) => e.id.equals(enrollmentId)))
          .write(const ReadingPlanEnrollmentsCompanion(isActive: Value(true)));
    });
  }

  Future<void> leaveReadingPlan(String enrollmentId) async {
    await (delete(readingPlanEnrollments)
          ..where((e) => e.id.equals(enrollmentId)))
        .go();
  }

  Future<void> resetReadingPlanProgress(String enrollmentId) async {
    final nowUtc = DateTime.now().toUtc();
    await transaction(() async {
      await (delete(readingPlanDayCompletions)
            ..where((c) => c.enrollmentId.equals(enrollmentId)))
          .go();
      await (update(readingPlanEnrollments)
            ..where((e) => e.id.equals(enrollmentId)))
          .write(
        ReadingPlanEnrollmentsCompanion(
          startedAt: Value(nowUtc),
          lastCompletedAt: const Value(null),
        ),
      );
    });
  }

  Stream<List<ReadingPlanDayCompletion>> watchCompletedDays(
    String enrollmentId,
  ) {
    return (select(readingPlanDayCompletions)
          ..where((c) => c.enrollmentId.equals(enrollmentId))
          ..orderBy([(c) => OrderingTerm.asc(c.dayNumber)]))
        .watch();
  }

  Stream<List<ReadingPlanDayCompletion>> watchAllDayCompletions() {
    return (select(readingPlanDayCompletions)
          ..orderBy([(c) => OrderingTerm.desc(c.completedAt)]))
        .watch();
  }

  Future<bool> toggleDayCompletion({
    required String enrollmentId,
    required int dayNumber,
    bool? completed,
  }) async {
    final key = '${enrollmentId}_$dayNumber';
    final existing = await (select(readingPlanDayCompletions)
          ..where((c) => c.id.equals(key)))
        .getSingleOrNull();
    final targetCompleted = completed ?? (existing == null);
    final nowUtc = DateTime.now().toUtc();

    await transaction(() async {
      if (targetCompleted) {
        if (existing == null) {
          await into(readingPlanDayCompletions).insert(
            ReadingPlanDayCompletionsCompanion.insert(
              id: key,
              enrollmentId: enrollmentId,
              dayNumber: dayNumber,
              completedAt: nowUtc,
            ),
          );
        }
        await (update(readingPlanEnrollments)
              ..where((e) => e.id.equals(enrollmentId)))
            .write(
          ReadingPlanEnrollmentsCompanion(
            lastCompletedAt: Value(nowUtc),
          ),
        );
      } else if (existing != null) {
        await (delete(readingPlanDayCompletions)
              ..where((c) => c.id.equals(key)))
            .go();
      }
    });

    return targetCompleted;
  }

  Future<void> markDaysUpTo({
    required String enrollmentId,
    required int upToDay,
  }) async {
    if (upToDay <= 0) return;
    final nowUtc = DateTime.now().toUtc();
    await transaction(() async {
      final existingRows = await (select(readingPlanDayCompletions)
            ..where((c) => c.enrollmentId.equals(enrollmentId)))
          .get();
      final existingSet = existingRows.map((r) => r.dayNumber).toSet();
      for (var day = 1; day <= upToDay; day++) {
        if (existingSet.contains(day)) continue;
        await into(readingPlanDayCompletions).insert(
          ReadingPlanDayCompletionsCompanion.insert(
            id: '${enrollmentId}_$day',
            enrollmentId: enrollmentId,
            dayNumber: day,
            completedAt: nowUtc,
          ),
        );
      }
      await (update(readingPlanEnrollments)
            ..where((e) => e.id.equals(enrollmentId)))
          .write(
        ReadingPlanEnrollmentsCompanion(
          lastCompletedAt: Value(nowUtc),
        ),
      );
    });
  }
}
