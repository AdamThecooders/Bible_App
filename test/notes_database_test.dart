import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/core/verse_link/verse_anchor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('supports offline guest CRUD, verse anchors, soft delete, and guest migration', () async {
    const ps23 = VerseAnchor(
      bookId: 19,
      bookName: 'Psalms',
      chapter: 23,
      verseStart: 1,
    );

    final noteId = await db.upsertNote(
      title: 'Shepherd Reflection',
      body: 'The LORD is my shepherd.',
      category: 'Devotional',
      anchors: const [ps23],
    );

    final loaded = await db.getNoteById(noteId);
    expect(loaded, isNotNull);
    expect(loaded!.note.ownerId, isNull);
    expect(loaded.note.syncStatus, 'pending');
    expect(loaded.note.isDeleted, isFalse);
    expect(loaded.anchors.length, 1);
    expect(loaded.anchors.first.displayLabel, 'Psalms 23:1');

    final queueBeforeDelete = await db.getPendingQueue();
    expect(queueBeforeDelete.length, 1);
    expect(queueBeforeDelete.first.operation, 'upsert');

    final migratedCount = await db.migrateGuestNotesToUser('user-abc');
    expect(migratedCount, 1);

    final afterMigration = await db.getNoteById(noteId);
    expect(afterMigration!.note.ownerId, 'user-abc');

    await db.softDeleteNote(noteId);
    final afterDelete = await db.getNoteById(noteId);
    expect(afterDelete, isNull);

    final queueAfterDelete = await db.getPendingQueue();
    expect(queueAfterDelete.length, 1);
    expect(queueAfterDelete.first.operation, 'delete');
  });
}
