import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_providers.dart';
import 'share_code_models.dart';

class ShareCodeException implements Exception {
  const ShareCodeException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class ShareCodeRepository {
  Future<ShareCodeSummary> generateCode({
    required String ownerId,
    required List<NoteWithAnchors> notes,
    required String title,
    required bool isPublic,
  });

  Future<List<ShareCodeSummary>> listMyCodes(String ownerId);

  /// Strictly returns only `isPublic == true` packs (Rule 5).
  Future<List<ShareCodeSummary>> listPublicCodesByOwner(String ownerId);

  Future<void> updateVisibility({
    required String code,
    required String ownerId,
    required bool isPublic,
  });

  Future<void> deleteCode({
    required String code,
    required String ownerId,
  });

  Future<SharedPackPreview> previewCode(String code);

  Future<int> importCode({
    required String code,
    required String? targetOwnerId,
  });
}

List<NoteWithAnchors> _deduplicateNotes(List<NoteWithAnchors> notes) {
  final seen = <String>{};
  final result = <NoteWithAnchors>[];
  for (final n in notes) {
    if (seen.add(n.note.id)) {
      result.add(n);
    }
  }
  return result;
}

void _assertNoNotesAlreadyShared(
  List<NoteWithAnchors> notes,
  List<ShareCodeSummary> existingPacks,
) {
  final conflicts = <({NoteWithAnchors note, ShareCodeSummary pack})>[];
  for (final n in notes) {
    final sig = noteContentSignature(
      title: n.note.title,
      body: n.note.body,
      category: n.note.category,
    );
    for (final pack in existingPacks) {
      if (pack.containsNote(n.note.id, contentSignature: sig)) {
        conflicts.add((note: n, pack: pack));
        break;
      }
    }
  }
  if (conflicts.isEmpty) return;

  if (conflicts.length == 1) {
    final c = conflicts.first;
    throw ShareCodeException(
      '"${c.note.note.title}" already has share code ${c.pack.code}. '
      'Each note can only have one share code.',
    );
  }
  final codes = conflicts.map((c) => c.pack.code).toSet().join(', ');
  throw ShareCodeException(
    'Some selected notes already have share codes ($codes). '
    'Each note can only have one share code.',
  );
}

List<String> _extractLegacySignatures(List<dynamic> rawNotes) {
  final sigs = <String>[];
  for (final entry in rawNotes) {
    if (entry is! Map) continue;
    final map = Map<String, dynamic>.from(entry);
    sigs.add(
      noteContentSignature(
        title: (map['title'] as String?) ?? '',
        body: (map['body'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'General',
      ),
    );
  }
  return sigs;
}

String generateFormattedShareCode([Random? rng]) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = rng ?? Random.secure();
  String pick(int len) => List.generate(
        len,
        (_) => alphabet[r.nextInt(alphabet.length)],
      ).join();
  return 'KJV-${pick(4)}-${pick(2)}';
}

String normalizeShareCode(String raw) => raw.trim().toUpperCase();

class MockShareCodeRepository implements ShareCodeRepository {
  MockShareCodeRepository(this._db);

  final AppDatabase _db;

  @override
  Future<ShareCodeSummary> generateCode({
    required String ownerId,
    required List<NoteWithAnchors> notes,
    required String title,
    required bool isPublic,
  }) async {
    final uniqueNotes = _deduplicateNotes(notes);
    if (uniqueNotes.isEmpty) {
      throw const ShareCodeException('Select at least one note to share.');
    }

    final existingPacks = await listMyCodes(ownerId);
    _assertNoNotesAlreadyShared(uniqueNotes, existingPacks);

    final cleanTitle = title.trim().isEmpty ? 'Study Notes Pack' : title.trim();

    late String code;
    for (var attempt = 0; attempt < 8; attempt++) {
      final candidate = generateFormattedShareCode();
      final existing = await (_db.select(_db.mockSharedPacks)
            ..where((p) => p.code.equals(candidate)))
          .getSingleOrNull();
      if (existing == null) {
        code = candidate;
        break;
      }
      if (attempt == 7) {
        throw const ShareCodeException('Unable to allocate a unique share code.');
      }
    }

    final noteIds = uniqueNotes.map((n) => n.note.id).toList(growable: false);
    final items = uniqueNotes
        .map(
          (n) => SharedNoteItem(
            title: n.note.title,
            body: n.note.body,
            category: n.note.category,
            anchors: n.anchors,
          ).toJson(),
        )
        .toList(growable: false);

    final payloadJson = jsonEncode({
      'title': cleanTitle,
      'noteIds': noteIds,
      'notes': items,
    });
    final nowUtc = DateTime.now().toUtc();

    await _db.into(_db.mockSharedPacks).insert(
          MockSharedPacksCompanion.insert(
            code: code,
            ownerId: ownerId,
            title: cleanTitle,
            isPublic: Value(isPublic),
            payloadJson: payloadJson,
            noteCount: uniqueNotes.length,
            createdAt: nowUtc,
          ),
        );

    return ShareCodeSummary(
      code: code,
      ownerId: ownerId,
      title: cleanTitle,
      isPublic: isPublic,
      noteCount: uniqueNotes.length,
      createdAt: nowUtc,
      noteIds: noteIds,
    );
  }

  @override
  Future<List<ShareCodeSummary>> listMyCodes(String ownerId) async {
    final rows = await (_db.select(_db.mockSharedPacks)
          ..where((p) => p.ownerId.equals(ownerId))
          ..orderBy([(p) => OrderingTerm.desc(p.createdAt)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<List<ShareCodeSummary>> listPublicCodesByOwner(String ownerId) async {
    final rows = await (_db.select(_db.mockSharedPacks)
          ..where((p) => p.ownerId.equals(ownerId) & p.isPublic.equals(true))
          ..orderBy([(p) => OrderingTerm.desc(p.createdAt)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<void> updateVisibility({
    required String code,
    required String ownerId,
    required bool isPublic,
  }) async {
    await (_db.update(_db.mockSharedPacks)
          ..where((p) => p.code.equals(code) & p.ownerId.equals(ownerId)))
        .write(MockSharedPacksCompanion(isPublic: Value(isPublic)));
  }

  @override
  Future<void> deleteCode({
    required String code,
    required String ownerId,
  }) async {
    await (_db.delete(_db.mockSharedPacks)
          ..where((p) => p.code.equals(code) & p.ownerId.equals(ownerId)))
        .go();
  }

  @override
  Future<SharedPackPreview> previewCode(String code) async {
    final clean = normalizeShareCode(code);
    if (clean.isEmpty) {
      throw const ShareCodeException('Enter a valid share code.');
    }
    final row = await (_db.select(_db.mockSharedPacks)
          ..where((p) => p.code.equals(clean)))
        .getSingleOrNull();
    if (row == null) {
      throw ShareCodeException('No shared notes found for code "$clean".');
    }
    final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    final rawNotes = (decoded['notes'] as List<dynamic>?) ?? const [];
    final items = rawNotes
        .map((e) => SharedNoteItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    return SharedPackPreview(
      code: row.code,
      title: row.title,
      isPublic: row.isPublic,
      items: items,
    );
  }

  @override
  Future<int> importCode({
    required String code,
    required String? targetOwnerId,
  }) async {
    final preview = await previewCode(code);
    return _db.importSharedPackNotes(
      sourceCode: preview.code,
      ownerId: targetOwnerId,
      items: preview.items
          .map(
            (i) => SharedNoteDraft(
              title: i.title,
              body: i.body,
              category: i.category,
              anchors: i.anchors,
            ),
          )
          .toList(growable: false),
    );
  }

  ShareCodeSummary _mapRow(MockSharedPack row) {
    var noteIds = const <String>[];
    var legacySignatures = const <String>[];
    try {
      final decoded = jsonDecode(row.payloadJson);
      if (decoded is Map<String, dynamic>) {
        final rawIds = decoded['noteIds'];
        if (rawIds is List) {
          noteIds = rawIds.whereType<String>().toList(growable: false);
        }
        if (noteIds.isEmpty) {
          final rawNotes = decoded['notes'];
          if (rawNotes is List) {
            legacySignatures = _extractLegacySignatures(rawNotes);
          }
        }
      }
    } catch (_) {
      // Ignore malformed legacy payload metadata.
    }

    return ShareCodeSummary(
      code: row.code,
      ownerId: row.ownerId,
      title: row.title,
      isPublic: row.isPublic,
      noteCount: row.noteCount,
      createdAt: row.createdAt.toUtc(),
      noteIds: noteIds,
      legacyContentSignatures: legacySignatures,
    );
  }
}

/// Cloud Firestore share code repository (`shared_note_packs/{code}`).
class FirebaseShareCodeRepository implements ShareCodeRepository {
  FirebaseShareCodeRepository(this._firestore, this._db);

  final FirebaseFirestore _firestore;
  final AppDatabase _db;

  CollectionReference<Map<String, dynamic>> get _packs =>
      _firestore.collection('shared_note_packs');

  @override
  Future<ShareCodeSummary> generateCode({
    required String ownerId,
    required List<NoteWithAnchors> notes,
    required String title,
    required bool isPublic,
  }) async {
    final uniqueNotes = _deduplicateNotes(notes);
    if (uniqueNotes.isEmpty) {
      throw const ShareCodeException('Select at least one note to share.');
    }
    if (uniqueNotes.length > 100) {
      throw const ShareCodeException('You can share up to 100 notes per code.');
    }

    final existingPacks = await listMyCodes(ownerId);
    _assertNoNotesAlreadyShared(uniqueNotes, existingPacks);

    final trimmedTitle = title.trim();
    final safeTitle = trimmedTitle.isEmpty
        ? 'Study Notes Pack'
        : _clampString(trimmedTitle, 120);

    final noteIds = uniqueNotes
        .map((n) => _clampString(n.note.id, 128))
        .toList(growable: false);
    final items = uniqueNotes
        .map(
          (n) => SharedNoteItem(
            title: _clampString(n.note.title, 200),
            body: _clampString(n.note.body, 20000),
            category: n.note.category.trim().isEmpty
                ? 'General'
                : _clampString(n.note.category.trim(), 40),
            anchors: n.anchors.take(50).toList(growable: false),
          ).toJson(),
        )
        .toList(growable: false);

    try {
      for (var attempt = 0; attempt < 6; attempt++) {
        final candidate = generateFormattedShareCode();
        final created = await _firestore.runTransaction<bool>((tx) async {
          final ref = _packs.doc(candidate);
          final snap = await tx.get(ref);
          if (snap.exists) return false;

          tx.set(ref, {
            'code': candidate,
            'ownerId': ownerId,
            'title': safeTitle,
            'isPublic': isPublic,
            'noteCount': items.length,
            'noteIds': noteIds,
            'notes': items,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return true;
        });

        if (created) {
          return ShareCodeSummary(
            code: candidate,
            ownerId: ownerId,
            title: safeTitle,
            isPublic: isPublic,
            noteCount: items.length,
            createdAt: DateTime.now().toUtc(),
            noteIds: noteIds,
          );
        }
      }
      throw const ShareCodeException('Failed to generate unique share code.');
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Could not create share code (${e.code}).',
      );
    }
  }

  @override
  Future<List<ShareCodeSummary>> listMyCodes(String ownerId) async {
    try {
      final snap = await _packs
          .where('ownerId', isEqualTo: ownerId)
          .orderBy('createdAt', descending: true)
          .get();
      return snap.docs
          .map((d) => _mapDoc(d.id, d.data()))
          .toList(growable: false);
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Failed to load your note codes (${e.code}).',
      );
    }
  }

  @override
  Future<List<ShareCodeSummary>> listPublicCodesByOwner(String ownerId) async {
    try {
      final snap = await _packs
          .where('ownerId', isEqualTo: ownerId)
          .where('isPublic', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      return snap.docs
          .map((d) => _mapDoc(d.id, d.data()))
          .toList(growable: false);
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Failed to load public note codes (${e.code}).',
      );
    }
  }

  @override
  Future<void> updateVisibility({
    required String code,
    required String ownerId,
    required bool isPublic,
  }) async {
    try {
      await _packs.doc(code).update({
        'isPublic': isPublic,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Failed to update visibility (${e.code}).',
      );
    }
  }

  @override
  Future<void> deleteCode({
    required String code,
    required String ownerId,
  }) async {
    try {
      await _packs.doc(code).delete();
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Failed to delete share code (${e.code}).',
      );
    }
  }

  @override
  Future<SharedPackPreview> previewCode(String code) async {
    final clean = normalizeShareCode(code);
    if (clean.length < 4 || clean.length > 32) {
      throw const ShareCodeException('Enter a valid share code.');
    }
    try {
      final doc = await _packs.doc(clean).get();
      final data = doc.data();
      if (!doc.exists || data == null) {
        throw ShareCodeException('No shared notes found for code "$clean".');
      }

      final rawNotes = (data['notes'] as List<dynamic>?) ?? const [];
      final items = rawNotes
          .whereType<Map>()
          .map((e) => SharedNoteItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);

      return SharedPackPreview(
        code: (data['code'] as String?) ?? clean,
        title: (data['title'] as String?) ?? 'Shared Study Pack',
        isPublic: (data['isPublic'] as bool?) ?? false,
        items: items,
      );
    } on FirebaseException catch (e) {
      throw ShareCodeException(
        e.message ?? 'Could not load share code (${e.code}).',
      );
    }
  }

  @override
  Future<int> importCode({
    required String code,
    required String? targetOwnerId,
  }) async {
    final preview = await previewCode(code);
    return _db.importSharedPackNotes(
      sourceCode: preview.code,
      ownerId: targetOwnerId,
      items: preview.items
          .map(
            (i) => SharedNoteDraft(
              title: i.title,
              body: i.body,
              category: i.category,
              anchors: i.anchors,
            ),
          )
          .toList(growable: false),
    );
  }

  ShareCodeSummary _mapDoc(String docId, Map<String, dynamic> data) {
    final rawCreated = data['createdAt'];
    final DateTime createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate().toUtc();
    } else if (rawCreated is String) {
      createdAt = DateTime.parse(rawCreated).toUtc();
    } else {
      createdAt = DateTime.now().toUtc();
    }

    final rawNoteIds = data['noteIds'];
    final noteIds = rawNoteIds is List
        ? rawNoteIds.whereType<String>().toList(growable: false)
        : const <String>[];

    final legacySignatures = noteIds.isEmpty && data['notes'] is List
        ? _extractLegacySignatures(data['notes'] as List<dynamic>)
        : const <String>[];

    return ShareCodeSummary(
      code: (data['code'] as String?) ?? docId,
      ownerId: (data['ownerId'] as String?) ?? '',
      title: (data['title'] as String?) ?? 'Study Notes Pack',
      isPublic: (data['isPublic'] as bool?) ?? false,
      noteCount: (data['noteCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      noteIds: noteIds,
      legacyContentSignatures: legacySignatures,
    );
  }

  static String _clampString(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);
}

final shareCodeRepositoryProvider = Provider<ShareCodeRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  if (ref.watch(isMockBackendProvider)) {
    return MockShareCodeRepository(db);
  }
  return FirebaseShareCodeRepository(FirebaseFirestore.instance, db);
});

final myShareCodesProvider = FutureProvider<List<ShareCodeSummary>>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  return ref.watch(shareCodeRepositoryProvider).listMyCodes(session.userId);
});
