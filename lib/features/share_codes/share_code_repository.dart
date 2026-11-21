import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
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

  Future<SharedPackPreview> previewCode(String code);

  Future<int> importCode({
    required String code,
    required String? targetOwnerId,
  });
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
    if (notes.isEmpty) {
      throw const ShareCodeException('Select at least one note to share.');
    }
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

    final items = notes
        .map(
          (n) => SharedNoteItem(
            title: n.note.title,
            body: n.note.body,
            category: n.note.category,
            anchors: n.anchors,
          ).toJson(),
        )
        .toList(growable: false);

    final payloadJson = jsonEncode({'title': cleanTitle, 'notes': items});
    final nowUtc = DateTime.now().toUtc();

    await _db.into(_db.mockSharedPacks).insert(
          MockSharedPacksCompanion.insert(
            code: code,
            ownerId: ownerId,
            title: cleanTitle,
            isPublic: Value(isPublic),
            payloadJson: payloadJson,
            noteCount: notes.length,
            createdAt: nowUtc,
          ),
        );

    return ShareCodeSummary(
      code: code,
      ownerId: ownerId,
      title: cleanTitle,
      isPublic: isPublic,
      noteCount: notes.length,
      createdAt: nowUtc,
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

  ShareCodeSummary _mapRow(MockSharedPack row) => ShareCodeSummary(
        code: row.code,
        ownerId: row.ownerId,
        title: row.title,
        isPublic: row.isPublic,
        noteCount: row.noteCount,
        createdAt: row.createdAt.toUtc(),
      );
}

class SupabaseShareCodeRepository implements ShareCodeRepository {
  SupabaseShareCodeRepository(this._client, this._db);

  final SupabaseClient _client;
  final AppDatabase _db;

  @override
  Future<ShareCodeSummary> generateCode({
    required String ownerId,
    required List<NoteWithAnchors> notes,
    required String title,
    required bool isPublic,
  }) async {
    if (notes.isEmpty) {
      throw const ShareCodeException('Select at least one note to share.');
    }
    final cleanTitle = title.trim().isEmpty ? 'Study Notes Pack' : title.trim();
    final items = notes
        .map(
          (n) => SharedNoteItem(
            title: n.note.title,
            body: n.note.body,
            category: n.note.category,
            anchors: n.anchors,
          ).toJson(),
        )
        .toList(growable: false);

    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateFormattedShareCode();
      try {
        final row = await _client
            .from('shared_note_packs')
            .insert({
              'code': code,
              'owner_id': ownerId,
              'title': cleanTitle,
              'is_public': isPublic,
              'payload': {'title': cleanTitle, 'notes': items},
              'note_count': notes.length,
            })
            .select()
            .single();

        return _mapRow(row);
      } on PostgrestException catch (e) {
        if (e.code == '23505' && attempt < 4) continue;
        throw ShareCodeException(e.message);
      }
    }
    throw const ShareCodeException('Failed to generate unique share code.');
  }

  @override
  Future<List<ShareCodeSummary>> listMyCodes(String ownerId) async {
    final rows = await _client
        .from('shared_note_packs')
        .select('code, owner_id, title, is_public, note_count, created_at')
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => _mapRow(r as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<ShareCodeSummary>> listPublicCodesByOwner(String ownerId) async {
    final rows = await _client
        .from('shared_note_packs')
        .select('code, owner_id, title, is_public, note_count, created_at')
        .eq('owner_id', ownerId)
        .eq('is_public', true)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => _mapRow(r as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> updateVisibility({
    required String code,
    required String ownerId,
    required bool isPublic,
  }) async {
    await _client
        .from('shared_note_packs')
        .update({'is_public': isPublic})
        .eq('code', code)
        .eq('owner_id', ownerId);
  }

  @override
  Future<SharedPackPreview> previewCode(String code) async {
    final clean = normalizeShareCode(code);
    if (clean.isEmpty) {
      throw const ShareCodeException('Enter a valid share code.');
    }
    final result = await _client.rpc(
      'import_pack',
      params: {'p_code': clean},
    );
    if (result == null) {
      throw ShareCodeException('No shared notes found for code "$clean".');
    }
    final data = result as Map<String, dynamic>;
    final rawNotes = (data['notes'] as List<dynamic>?) ?? const [];
    final items = rawNotes
        .map((e) => SharedNoteItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    return SharedPackPreview(
      code: clean,
      title: (data['title'] as String?) ?? 'Shared Study Pack',
      isPublic: (data['is_public'] as bool?) ?? false,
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

  ShareCodeSummary _mapRow(Map<String, dynamic> row) => ShareCodeSummary(
        code: row['code'] as String,
        ownerId: row['owner_id'] as String,
        title: row['title'] as String,
        isPublic: (row['is_public'] as bool?) ?? false,
        noteCount: row['note_count'] as int,
        createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      );
}

final shareCodeRepositoryProvider = Provider<ShareCodeRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  if (AppConfig.isLiveSupabase) {
    return SupabaseShareCodeRepository(Supabase.instance.client, db);
  }
  return MockShareCodeRepository(db);
});

final myShareCodesProvider = FutureProvider<List<ShareCodeSummary>>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  return ref.watch(shareCodeRepositoryProvider).listMyCodes(session.userId);
});
