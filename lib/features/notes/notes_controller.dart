import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../auth/auth_providers.dart';

const List<String> noteCategories = [
  'General',
  'Study',
  'Devotional',
  'Sermon',
  'Prayer',
];

final selectedNoteCategoryProvider = StateProvider<String>((ref) => 'All');
final notesSearchQueryProvider = StateProvider<String>((ref) => '');
final notesSelectionActiveProvider = StateProvider<bool>((ref) => false);

final activeNotesStreamProvider = StreamProvider<List<NoteWithAnchors>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final category = ref.watch(selectedNoteCategoryProvider);
  final query = ref.watch(notesSearchQueryProvider);
  final ownerId = ref.watch(authSessionProvider)?.userId;
  return db.watchActiveNotes(
    category: category,
    searchQuery: query,
    onlyImported: category == 'Imported',
    ownerId: ownerId,
  );
});
