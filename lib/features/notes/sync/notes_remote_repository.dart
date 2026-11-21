import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/app_database.dart';
import '../../../core/verse_link/verse_anchor.dart';

class RemoteNotePayload {
  const RemoteNotePayload({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.body,
    required this.category,
    required this.anchors,
    required this.updatedAt,
    required this.isDeleted,
  });

  final String id;
  final String ownerId;
  final String title;
  final String body;
  final String category;
  final List<VerseAnchor> anchors;
  final DateTime updatedAt;
  final bool isDeleted;

  Map<String, dynamic> toRow() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'body': body,
        'category': category,
        'anchors': anchors.map((a) => a.toJson()).toList(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'is_deleted': isDeleted,
      };

  factory RemoteNotePayload.fromRow(Map<String, dynamic> row) {
    final rawAnchors = (row['anchors'] as List<dynamic>?) ?? const [];
    return RemoteNotePayload(
      id: row['id'] as String,
      ownerId: row['owner_id'] as String,
      title: (row['title'] as String?) ?? '',
      body: (row['body'] as String?) ?? '',
      category: (row['category'] as String?) ?? 'General',
      anchors: rawAnchors
          .map((e) => VerseAnchor.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
      isDeleted: (row['is_deleted'] as bool?) ?? false,
    );
  }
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
        anchors: list
            .map((e) => VerseAnchor.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        updatedAt: r.updatedAt.toUtc(),
        isDeleted: r.isDeleted,
      );
    }).toList(growable: false);
  }
}

class SupabaseNotesRemoteRepository implements NotesRemoteRepository {
  SupabaseNotesRemoteRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> upsertNotes(List<RemoteNotePayload> payloads) async {
    if (payloads.isEmpty) return;
    await _client
        .from('notes')
        .upsert(payloads.map((p) => p.toRow()).toList(growable: false));
  }

  @override
  Future<List<RemoteNotePayload>> fetchChangesSince({
    required String ownerId,
    DateTime? sinceUtc,
  }) async {
    var query = _client.from('notes').select().eq('owner_id', ownerId);
    if (sinceUtc != null) {
      query = query.gt('updated_at', sinceUtc.toUtc().toIso8601String());
    }
    final rows = await query;
    return (rows as List<dynamic>)
        .map((r) => RemoteNotePayload.fromRow(r as Map<String, dynamic>))
        .toList(growable: false);
  }
}
