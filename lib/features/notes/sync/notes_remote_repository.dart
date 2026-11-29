import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' hide Query;

import '../../../core/database/app_database.dart';
import '../../../core/verse_link/verse_anchor.dart';

class RemoteNotePayload {
  const RemoteNotePayload({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.body,
    required this.category,
    this.isPinned = false,
    required this.anchors,
    required this.updatedAt,
    required this.isDeleted,
  });

  final String id;
  final String ownerId;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final List<VerseAnchor> anchors;
  final DateTime updatedAt;
  final bool isDeleted;

  Map<String, dynamic> toFirestore() {
    final cleanCategory = category.trim();
    return {
      'id': id,
      'ownerId': ownerId,
      'title': _clampString(title, 200),
      'body': _clampString(body, 20000),
      'category': cleanCategory.isEmpty
          ? 'General'
          : _clampString(cleanCategory, 40),
      'isPinned': isPinned,
      'anchors': anchors
          .take(50)
          .map((a) => a.toJson())
          .toList(growable: false),
      'updatedAt': Timestamp.fromDate(updatedAt.toUtc()),
      'isDeleted': isDeleted,
    };
  }

  factory RemoteNotePayload.fromFirestore(Map<String, dynamic> row) {
    final rawAnchors = (row['anchors'] as List<dynamic>?) ?? const [];
    final rawUpdated = row['updatedAt'];
    final DateTime updatedAt;
    if (rawUpdated is Timestamp) {
      updatedAt = rawUpdated.toDate().toUtc();
    } else if (rawUpdated is String) {
      updatedAt = DateTime.parse(rawUpdated).toUtc();
    } else {
      updatedAt = DateTime.now().toUtc();
    }

    return RemoteNotePayload(
      id: row['id'] as String,
      ownerId: row['ownerId'] as String,
      title: (row['title'] as String?) ?? '',
      body: (row['body'] as String?) ?? '',
      category: (row['category'] as String?) ?? 'General',
      isPinned: (row['isPinned'] as bool?) ?? false,
      anchors: rawAnchors
          .whereType<Map>()
          .map((e) => VerseAnchor.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      updatedAt: updatedAt,
      isDeleted: (row['isDeleted'] as bool?) ?? false,
    );
  }

  static String _clampString(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);
}

abstract class NotesRemoteRepository {
  Future<void> upsertNotes(List<RemoteNotePayload> payloads);
  Future<List<RemoteNotePayload>> fetchChangesSince({
    required String ownerId,
    DateTime? sinceUtc,
  });
}

/// Persistent mock remote store backed by `MockCloudNotes` in `AppDatabase`.
class MockNotesRemoteRepository implements NotesRemoteRepository {
  MockNotesRemoteRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> upsertNotes(List<RemoteNotePayload> payloads) async {
    for (final p in payloads) {
      await _db.into(_db.mockCloudNotes).insertOnConflictUpdate(
            MockCloudNotesCompanion.insert(
              id: p.id,
              ownerId: p.ownerId,
              title: p.title,
              body: p.body,
              category: p.category,
              isPinned: Value(p.isPinned),
              anchorsJson: jsonEncode(p.anchors.map((a) => a.toJson()).toList()),
              updatedAt: p.updatedAt.toUtc(),
              isDeleted: Value(p.isDeleted),
            ),
          );
    }
  }

  @override
  Future<List<RemoteNotePayload>> fetchChangesSince({
    required String ownerId,
    DateTime? sinceUtc,
  }) async {
    final query = _db.select(_db.mockCloudNotes)
      ..where((n) => n.ownerId.equals(ownerId));
    if (sinceUtc != null) {
      query.where((n) => n.updatedAt.isBiggerThanValue(sinceUtc.toUtc()));
    }
    final rows = await query.get();
    return rows.map((r) {
      final list = jsonDecode(r.anchorsJson) as List<dynamic>;
      return RemoteNotePayload(
        id: r.id,
        ownerId: r.ownerId,
        title: r.title,
        body: r.body,
        category: r.category,
        isPinned: r.isPinned,
        anchors: list
            .map((e) => VerseAnchor.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        updatedAt: r.updatedAt.toUtc(),
        isDeleted: r.isDeleted,
      );
    }).toList(growable: false);
  }
}

/// Cloud Firestore notes sync repository (`users/{uid}/notes/{noteId}`).
class FirebaseNotesRemoteRepository implements NotesRemoteRepository {
  FirebaseNotesRemoteRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> upsertNotes(List<RemoteNotePayload> payloads) async {
    if (payloads.isEmpty) return;

    const batchLimit = 450;
    for (var i = 0; i < payloads.length; i += batchLimit) {
      final chunk = payloads.skip(i).take(batchLimit);
      final batch = _firestore.batch();
      for (final p in chunk) {
        final ref = _firestore
            .collection('users')
            .doc(p.ownerId)
            .collection('notes')
            .doc(p.id);
        batch.set(ref, p.toFirestore());
      }
      await batch.commit();
    }
  }

  @override
  Future<List<RemoteNotePayload>> fetchChangesSince({
    required String ownerId,
    DateTime? sinceUtc,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('users')
        .doc(ownerId)
        .collection('notes');
    if (sinceUtc != null) {
      query = query.where(
        'updatedAt',
        isGreaterThan: Timestamp.fromDate(sinceUtc.toUtc()),
      );
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => RemoteNotePayload.fromFirestore(doc.data()))
        .toList(growable: false);
  }
}
