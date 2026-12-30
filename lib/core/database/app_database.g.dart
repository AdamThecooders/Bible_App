// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $NotesTable extends Notes with TableInfo<$NotesTable, Note> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('General'),
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isImportedMeta = const VerificationMeta(
    'isImported',
  );
  @override
  late final GeneratedColumn<bool> isImported = GeneratedColumn<bool>(
    'is_imported',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_imported" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceCodeMeta = const VerificationMeta(
    'sourceCode',
  );
  @override
  late final GeneratedColumn<String> sourceCode = GeneratedColumn<String>(
    'source_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    body,
    category,
    isPinned,
    isImported,
    sourceCode,
    createdAt,
    updatedAt,
    isDeleted,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Note> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('is_imported')) {
      context.handle(
        _isImportedMeta,
        isImported.isAcceptableOrUnknown(data['is_imported']!, _isImportedMeta),
      );
    }
    if (data.containsKey('source_code')) {
      context.handle(
        _sourceCodeMeta,
        sourceCode.isAcceptableOrUnknown(data['source_code']!, _sourceCodeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Note map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Note(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      isImported: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_imported'],
      )!,
      sourceCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_code'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $NotesTable createAlias(String alias) {
    return $NotesTable(attachedDatabase, alias);
  }
}

class Note extends DataClass implements Insertable<Note> {
  final String id;
  final String? ownerId;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final bool isImported;
  final String? sourceCode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final String syncStatus;
  const Note({
    required this.id,
    this.ownerId,
    required this.title,
    required this.body,
    required this.category,
    required this.isPinned,
    required this.isImported,
    this.sourceCode,
    required this.createdAt,
    required this.updatedAt,
    required this.isDeleted,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['category'] = Variable<String>(category);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_imported'] = Variable<bool>(isImported);
    if (!nullToAbsent || sourceCode != null) {
      map['source_code'] = Variable<String>(sourceCode);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  NotesCompanion toCompanion(bool nullToAbsent) {
    return NotesCompanion(
      id: Value(id),
      ownerId: ownerId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerId),
      title: Value(title),
      body: Value(body),
      category: Value(category),
      isPinned: Value(isPinned),
      isImported: Value(isImported),
      sourceCode: sourceCode == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceCode),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      isDeleted: Value(isDeleted),
      syncStatus: Value(syncStatus),
    );
  }

  factory Note.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Note(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      category: serializer.fromJson<String>(json['category']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      isImported: serializer.fromJson<bool>(json['isImported']),
      sourceCode: serializer.fromJson<String?>(json['sourceCode']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String?>(ownerId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'category': serializer.toJson<String>(category),
      'isPinned': serializer.toJson<bool>(isPinned),
      'isImported': serializer.toJson<bool>(isImported),
      'sourceCode': serializer.toJson<String?>(sourceCode),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'syncStatus': serializer.toJson<String>(syncStatus),
    };
  }

  Note copyWith({
    String? id,
    Value<String?> ownerId = const Value.absent(),
    String? title,
    String? body,
    String? category,
    bool? isPinned,
    bool? isImported,
    Value<String?> sourceCode = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    String? syncStatus,
  }) => Note(
    id: id ?? this.id,
    ownerId: ownerId.present ? ownerId.value : this.ownerId,
    title: title ?? this.title,
    body: body ?? this.body,
    category: category ?? this.category,
    isPinned: isPinned ?? this.isPinned,
    isImported: isImported ?? this.isImported,
    sourceCode: sourceCode.present ? sourceCode.value : this.sourceCode,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isDeleted: isDeleted ?? this.isDeleted,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  Note copyWithCompanion(NotesCompanion data) {
    return Note(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      category: data.category.present ? data.category.value : this.category,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isImported: data.isImported.present
          ? data.isImported.value
          : this.isImported,
      sourceCode: data.sourceCode.present
          ? data.sourceCode.value
          : this.sourceCode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Note(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('category: $category, ')
          ..write('isPinned: $isPinned, ')
          ..write('isImported: $isImported, ')
          ..write('sourceCode: $sourceCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    body,
    category,
    isPinned,
    isImported,
    sourceCode,
    createdAt,
    updatedAt,
    isDeleted,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Note &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.body == this.body &&
          other.category == this.category &&
          other.isPinned == this.isPinned &&
          other.isImported == this.isImported &&
          other.sourceCode == this.sourceCode &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.isDeleted == this.isDeleted &&
          other.syncStatus == this.syncStatus);
}

class NotesCompanion extends UpdateCompanion<Note> {
  final Value<String> id;
  final Value<String?> ownerId;
  final Value<String> title;
  final Value<String> body;
  final Value<String> category;
  final Value<bool> isPinned;
  final Value<bool> isImported;
  final Value<String?> sourceCode;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isDeleted;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const NotesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.category = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isImported = const Value.absent(),
    this.sourceCode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotesCompanion.insert({
    required String id,
    this.ownerId = const Value.absent(),
    required String title,
    required String body,
    this.category = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isImported = const Value.absent(),
    this.sourceCode = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.isDeleted = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       body = Value(body),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Note> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? category,
    Expression<bool>? isPinned,
    Expression<bool>? isImported,
    Expression<String>? sourceCode,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDeleted,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (category != null) 'category': category,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isImported != null) 'is_imported': isImported,
      if (sourceCode != null) 'source_code': sourceCode,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotesCompanion copyWith({
    Value<String>? id,
    Value<String?>? ownerId,
    Value<String>? title,
    Value<String>? body,
    Value<String>? category,
    Value<bool>? isPinned,
    Value<bool>? isImported,
    Value<String?>? sourceCode,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isDeleted,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return NotesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      isImported: isImported ?? this.isImported,
      sourceCode: sourceCode ?? this.sourceCode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isImported.present) {
      map['is_imported'] = Variable<bool>(isImported.value);
    }
    if (sourceCode.present) {
      map['source_code'] = Variable<String>(sourceCode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('category: $category, ')
          ..write('isPinned: $isPinned, ')
          ..write('isImported: $isImported, ')
          ..write('sourceCode: $sourceCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NoteVerseAnchorsTable extends NoteVerseAnchors
    with TableInfo<$NoteVerseAnchorsTable, NoteVerseAnchor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NoteVerseAnchorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<String> noteId = GeneratedColumn<String>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookNameMeta = const VerificationMeta(
    'bookName',
  );
  @override
  late final GeneratedColumn<String> bookName = GeneratedColumn<String>(
    'book_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  @override
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseStartMeta = const VerificationMeta(
    'verseStart',
  );
  @override
  late final GeneratedColumn<int> verseStart = GeneratedColumn<int>(
    'verse_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseEndMeta = const VerificationMeta(
    'verseEnd',
  );
  @override
  late final GeneratedColumn<int> verseEnd = GeneratedColumn<int>(
    'verse_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noteId,
    bookId,
    bookName,
    chapter,
    verseStart,
    verseEnd,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'note_verse_anchors';
  @override
  VerificationContext validateIntegrity(
    Insertable<NoteVerseAnchor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('note_id')) {
      context.handle(
        _noteIdMeta,
        noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('book_name')) {
      context.handle(
        _bookNameMeta,
        bookName.isAcceptableOrUnknown(data['book_name']!, _bookNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNameMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('verse_start')) {
      context.handle(
        _verseStartMeta,
        verseStart.isAcceptableOrUnknown(data['verse_start']!, _verseStartMeta),
      );
    } else if (isInserting) {
      context.missing(_verseStartMeta);
    }
    if (data.containsKey('verse_end')) {
      context.handle(
        _verseEndMeta,
        verseEnd.isAcceptableOrUnknown(data['verse_end']!, _verseEndMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NoteVerseAnchor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NoteVerseAnchor(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      noteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      bookName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_name'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      verseStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_start'],
      )!,
      verseEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_end'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $NoteVerseAnchorsTable createAlias(String alias) {
    return $NoteVerseAnchorsTable(attachedDatabase, alias);
  }
}

class NoteVerseAnchor extends DataClass implements Insertable<NoteVerseAnchor> {
  final String id;
  final String noteId;
  final int bookId;
  final String bookName;
  final int chapter;
  final int verseStart;
  final int? verseEnd;
  final int sortOrder;
  const NoteVerseAnchor({
    required this.id,
    required this.noteId,
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    this.verseEnd,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['note_id'] = Variable<String>(noteId);
    map['book_id'] = Variable<int>(bookId);
    map['book_name'] = Variable<String>(bookName);
    map['chapter'] = Variable<int>(chapter);
    map['verse_start'] = Variable<int>(verseStart);
    if (!nullToAbsent || verseEnd != null) {
      map['verse_end'] = Variable<int>(verseEnd);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  NoteVerseAnchorsCompanion toCompanion(bool nullToAbsent) {
    return NoteVerseAnchorsCompanion(
      id: Value(id),
      noteId: Value(noteId),
      bookId: Value(bookId),
      bookName: Value(bookName),
      chapter: Value(chapter),
      verseStart: Value(verseStart),
      verseEnd: verseEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(verseEnd),
      sortOrder: Value(sortOrder),
    );
  }

  factory NoteVerseAnchor.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NoteVerseAnchor(
      id: serializer.fromJson<String>(json['id']),
      noteId: serializer.fromJson<String>(json['noteId']),
      bookId: serializer.fromJson<int>(json['bookId']),
      bookName: serializer.fromJson<String>(json['bookName']),
      chapter: serializer.fromJson<int>(json['chapter']),
      verseStart: serializer.fromJson<int>(json['verseStart']),
      verseEnd: serializer.fromJson<int?>(json['verseEnd']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'noteId': serializer.toJson<String>(noteId),
      'bookId': serializer.toJson<int>(bookId),
      'bookName': serializer.toJson<String>(bookName),
      'chapter': serializer.toJson<int>(chapter),
      'verseStart': serializer.toJson<int>(verseStart),
      'verseEnd': serializer.toJson<int?>(verseEnd),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  NoteVerseAnchor copyWith({
    String? id,
    String? noteId,
    int? bookId,
    String? bookName,
    int? chapter,
    int? verseStart,
    Value<int?> verseEnd = const Value.absent(),
    int? sortOrder,
  }) => NoteVerseAnchor(
    id: id ?? this.id,
    noteId: noteId ?? this.noteId,
    bookId: bookId ?? this.bookId,
    bookName: bookName ?? this.bookName,
    chapter: chapter ?? this.chapter,
    verseStart: verseStart ?? this.verseStart,
    verseEnd: verseEnd.present ? verseEnd.value : this.verseEnd,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  NoteVerseAnchor copyWithCompanion(NoteVerseAnchorsCompanion data) {
    return NoteVerseAnchor(
      id: data.id.present ? data.id.value : this.id,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      bookName: data.bookName.present ? data.bookName.value : this.bookName,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      verseStart: data.verseStart.present
          ? data.verseStart.value
          : this.verseStart,
      verseEnd: data.verseEnd.present ? data.verseEnd.value : this.verseEnd,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NoteVerseAnchor(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('bookId: $bookId, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteId,
    bookId,
    bookName,
    chapter,
    verseStart,
    verseEnd,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoteVerseAnchor &&
          other.id == this.id &&
          other.noteId == this.noteId &&
          other.bookId == this.bookId &&
          other.bookName == this.bookName &&
          other.chapter == this.chapter &&
          other.verseStart == this.verseStart &&
          other.verseEnd == this.verseEnd &&
          other.sortOrder == this.sortOrder);
}

class NoteVerseAnchorsCompanion extends UpdateCompanion<NoteVerseAnchor> {
  final Value<String> id;
  final Value<String> noteId;
  final Value<int> bookId;
  final Value<String> bookName;
  final Value<int> chapter;
  final Value<int> verseStart;
  final Value<int?> verseEnd;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const NoteVerseAnchorsCompanion({
    this.id = const Value.absent(),
    this.noteId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.bookName = const Value.absent(),
    this.chapter = const Value.absent(),
    this.verseStart = const Value.absent(),
    this.verseEnd = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NoteVerseAnchorsCompanion.insert({
    required String id,
    required String noteId,
    required int bookId,
    required String bookName,
    required int chapter,
    required int verseStart,
    this.verseEnd = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       noteId = Value(noteId),
       bookId = Value(bookId),
       bookName = Value(bookName),
       chapter = Value(chapter),
       verseStart = Value(verseStart);
  static Insertable<NoteVerseAnchor> custom({
    Expression<String>? id,
    Expression<String>? noteId,
    Expression<int>? bookId,
    Expression<String>? bookName,
    Expression<int>? chapter,
    Expression<int>? verseStart,
    Expression<int>? verseEnd,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteId != null) 'note_id': noteId,
      if (bookId != null) 'book_id': bookId,
      if (bookName != null) 'book_name': bookName,
      if (chapter != null) 'chapter': chapter,
      if (verseStart != null) 'verse_start': verseStart,
      if (verseEnd != null) 'verse_end': verseEnd,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NoteVerseAnchorsCompanion copyWith({
    Value<String>? id,
    Value<String>? noteId,
    Value<int>? bookId,
    Value<String>? bookName,
    Value<int>? chapter,
    Value<int>? verseStart,
    Value<int?>? verseEnd,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return NoteVerseAnchorsCompanion(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      bookId: bookId ?? this.bookId,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      verseStart: verseStart ?? this.verseStart,
      verseEnd: verseEnd ?? this.verseEnd,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<String>(noteId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (bookName.present) {
      map['book_name'] = Variable<String>(bookName.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (verseStart.present) {
      map['verse_start'] = Variable<int>(verseStart.value);
    }
    if (verseEnd.present) {
      map['verse_end'] = Variable<int>(verseEnd.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NoteVerseAnchorsCompanion(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('bookId: $bookId, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingSyncQueueTable extends PendingSyncQueue
    with TableInfo<$PendingSyncQueueTable, PendingSyncQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingSyncQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _queuedAtMeta = const VerificationMeta(
    'queuedAt',
  );
  @override
  late final GeneratedColumn<DateTime> queuedAt = GeneratedColumn<DateTime>(
    'queued_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entityType,
    entityId,
    operation,
    queuedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_sync_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingSyncQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('queued_at')) {
      context.handle(
        _queuedAtMeta,
        queuedAt.isAcceptableOrUnknown(data['queued_at']!, _queuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_queuedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingSyncQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingSyncQueueData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      queuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}queued_at'],
      )!,
    );
  }

  @override
  $PendingSyncQueueTable createAlias(String alias) {
    return $PendingSyncQueueTable(attachedDatabase, alias);
  }
}

class PendingSyncQueueData extends DataClass
    implements Insertable<PendingSyncQueueData> {
  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final DateTime queuedAt;
  const PendingSyncQueueData({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.queuedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    map['queued_at'] = Variable<DateTime>(queuedAt);
    return map;
  }

  PendingSyncQueueCompanion toCompanion(bool nullToAbsent) {
    return PendingSyncQueueCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      queuedAt: Value(queuedAt),
    );
  }

  factory PendingSyncQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingSyncQueueData(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      queuedAt: serializer.fromJson<DateTime>(json['queuedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'queuedAt': serializer.toJson<DateTime>(queuedAt),
    };
  }

  PendingSyncQueueData copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? operation,
    DateTime? queuedAt,
  }) => PendingSyncQueueData(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    operation: operation ?? this.operation,
    queuedAt: queuedAt ?? this.queuedAt,
  );
  PendingSyncQueueData copyWithCompanion(PendingSyncQueueCompanion data) {
    return PendingSyncQueueData(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      queuedAt: data.queuedAt.present ? data.queuedAt.value : this.queuedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingSyncQueueData(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('queuedAt: $queuedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entityType, entityId, operation, queuedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingSyncQueueData &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.queuedAt == this.queuedAt);
}

class PendingSyncQueueCompanion extends UpdateCompanion<PendingSyncQueueData> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<DateTime> queuedAt;
  final Value<int> rowid;
  const PendingSyncQueueCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.queuedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingSyncQueueCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String operation,
    required DateTime queuedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entityType = Value(entityType),
       entityId = Value(entityId),
       operation = Value(operation),
       queuedAt = Value(queuedAt);
  static Insertable<PendingSyncQueueData> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<DateTime>? queuedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (queuedAt != null) 'queued_at': queuedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingSyncQueueCompanion copyWith({
    Value<String>? id,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? operation,
    Value<DateTime>? queuedAt,
    Value<int>? rowid,
  }) {
    return PendingSyncQueueCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      queuedAt: queuedAt ?? this.queuedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (queuedAt.present) {
      map['queued_at'] = Variable<DateTime>(queuedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingSyncQueueCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('queuedAt: $queuedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockCloudNotesTable extends MockCloudNotes
    with TableInfo<$MockCloudNotesTable, MockCloudNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockCloudNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _anchorsJsonMeta = const VerificationMeta(
    'anchorsJson',
  );
  @override
  late final GeneratedColumn<String> anchorsJson = GeneratedColumn<String>(
    'anchors_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    body,
    category,
    isPinned,
    anchorsJson,
    updatedAt,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_cloud_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockCloudNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('anchors_json')) {
      context.handle(
        _anchorsJsonMeta,
        anchorsJson.isAcceptableOrUnknown(
          data['anchors_json']!,
          _anchorsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_anchorsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MockCloudNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockCloudNote(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      anchorsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchors_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $MockCloudNotesTable createAlias(String alias) {
    return $MockCloudNotesTable(attachedDatabase, alias);
  }
}

class MockCloudNote extends DataClass implements Insertable<MockCloudNote> {
  final String id;
  final String ownerId;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final String anchorsJson;
  final DateTime updatedAt;
  final bool isDeleted;
  const MockCloudNote({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.body,
    required this.category,
    required this.isPinned,
    required this.anchorsJson,
    required this.updatedAt,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['category'] = Variable<String>(category);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['anchors_json'] = Variable<String>(anchorsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  MockCloudNotesCompanion toCompanion(bool nullToAbsent) {
    return MockCloudNotesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      body: Value(body),
      category: Value(category),
      isPinned: Value(isPinned),
      anchorsJson: Value(anchorsJson),
      updatedAt: Value(updatedAt),
      isDeleted: Value(isDeleted),
    );
  }

  factory MockCloudNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockCloudNote(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      category: serializer.fromJson<String>(json['category']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      anchorsJson: serializer.fromJson<String>(json['anchorsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'category': serializer.toJson<String>(category),
      'isPinned': serializer.toJson<bool>(isPinned),
      'anchorsJson': serializer.toJson<String>(anchorsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  MockCloudNote copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? body,
    String? category,
    bool? isPinned,
    String? anchorsJson,
    DateTime? updatedAt,
    bool? isDeleted,
  }) => MockCloudNote(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    body: body ?? this.body,
    category: category ?? this.category,
    isPinned: isPinned ?? this.isPinned,
    anchorsJson: anchorsJson ?? this.anchorsJson,
    updatedAt: updatedAt ?? this.updatedAt,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  MockCloudNote copyWithCompanion(MockCloudNotesCompanion data) {
    return MockCloudNote(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      category: data.category.present ? data.category.value : this.category,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      anchorsJson: data.anchorsJson.present
          ? data.anchorsJson.value
          : this.anchorsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockCloudNote(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('category: $category, ')
          ..write('isPinned: $isPinned, ')
          ..write('anchorsJson: $anchorsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    body,
    category,
    isPinned,
    anchorsJson,
    updatedAt,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockCloudNote &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.body == this.body &&
          other.category == this.category &&
          other.isPinned == this.isPinned &&
          other.anchorsJson == this.anchorsJson &&
          other.updatedAt == this.updatedAt &&
          other.isDeleted == this.isDeleted);
}

class MockCloudNotesCompanion extends UpdateCompanion<MockCloudNote> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String> body;
  final Value<String> category;
  final Value<bool> isPinned;
  final Value<String> anchorsJson;
  final Value<DateTime> updatedAt;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const MockCloudNotesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.category = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.anchorsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockCloudNotesCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    required String body,
    required String category,
    this.isPinned = const Value.absent(),
    required String anchorsJson,
    required DateTime updatedAt,
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       body = Value(body),
       category = Value(category),
       anchorsJson = Value(anchorsJson),
       updatedAt = Value(updatedAt);
  static Insertable<MockCloudNote> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? category,
    Expression<bool>? isPinned,
    Expression<String>? anchorsJson,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (category != null) 'category': category,
      if (isPinned != null) 'is_pinned': isPinned,
      if (anchorsJson != null) 'anchors_json': anchorsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockCloudNotesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String>? body,
    Value<String>? category,
    Value<bool>? isPinned,
    Value<String>? anchorsJson,
    Value<DateTime>? updatedAt,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return MockCloudNotesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      anchorsJson: anchorsJson ?? this.anchorsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (anchorsJson.present) {
      map['anchors_json'] = Variable<String>(anchorsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockCloudNotesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('category: $category, ')
          ..write('isPinned: $isPinned, ')
          ..write('anchorsJson: $anchorsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockSharedPacksTable extends MockSharedPacks
    with TableInfo<$MockSharedPacksTable, MockSharedPack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockSharedPacksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPublicMeta = const VerificationMeta(
    'isPublic',
  );
  @override
  late final GeneratedColumn<bool> isPublic = GeneratedColumn<bool>(
    'is_public',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_public" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteCountMeta = const VerificationMeta(
    'noteCount',
  );
  @override
  late final GeneratedColumn<int> noteCount = GeneratedColumn<int>(
    'note_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    code,
    ownerId,
    title,
    isPublic,
    payloadJson,
    noteCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_shared_packs';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockSharedPack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('is_public')) {
      context.handle(
        _isPublicMeta,
        isPublic.isAcceptableOrUnknown(data['is_public']!, _isPublicMeta),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('note_count')) {
      context.handle(
        _noteCountMeta,
        noteCount.isAcceptableOrUnknown(data['note_count']!, _noteCountMeta),
      );
    } else if (isInserting) {
      context.missing(_noteCountMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  MockSharedPack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockSharedPack(
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      isPublic: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_public'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      noteCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}note_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MockSharedPacksTable createAlias(String alias) {
    return $MockSharedPacksTable(attachedDatabase, alias);
  }
}

class MockSharedPack extends DataClass implements Insertable<MockSharedPack> {
  final String code;
  final String ownerId;
  final String title;
  final bool isPublic;
  final String payloadJson;
  final int noteCount;
  final DateTime createdAt;
  const MockSharedPack({
    required this.code,
    required this.ownerId,
    required this.title,
    required this.isPublic,
    required this.payloadJson,
    required this.noteCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    map['is_public'] = Variable<bool>(isPublic);
    map['payload_json'] = Variable<String>(payloadJson);
    map['note_count'] = Variable<int>(noteCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MockSharedPacksCompanion toCompanion(bool nullToAbsent) {
    return MockSharedPacksCompanion(
      code: Value(code),
      ownerId: Value(ownerId),
      title: Value(title),
      isPublic: Value(isPublic),
      payloadJson: Value(payloadJson),
      noteCount: Value(noteCount),
      createdAt: Value(createdAt),
    );
  }

  factory MockSharedPack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockSharedPack(
      code: serializer.fromJson<String>(json['code']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      title: serializer.fromJson<String>(json['title']),
      isPublic: serializer.fromJson<bool>(json['isPublic']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      noteCount: serializer.fromJson<int>(json['noteCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'ownerId': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'isPublic': serializer.toJson<bool>(isPublic),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'noteCount': serializer.toJson<int>(noteCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MockSharedPack copyWith({
    String? code,
    String? ownerId,
    String? title,
    bool? isPublic,
    String? payloadJson,
    int? noteCount,
    DateTime? createdAt,
  }) => MockSharedPack(
    code: code ?? this.code,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    isPublic: isPublic ?? this.isPublic,
    payloadJson: payloadJson ?? this.payloadJson,
    noteCount: noteCount ?? this.noteCount,
    createdAt: createdAt ?? this.createdAt,
  );
  MockSharedPack copyWithCompanion(MockSharedPacksCompanion data) {
    return MockSharedPack(
      code: data.code.present ? data.code.value : this.code,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      isPublic: data.isPublic.present ? data.isPublic.value : this.isPublic,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      noteCount: data.noteCount.present ? data.noteCount.value : this.noteCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockSharedPack(')
          ..write('code: $code, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('isPublic: $isPublic, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('noteCount: $noteCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    code,
    ownerId,
    title,
    isPublic,
    payloadJson,
    noteCount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockSharedPack &&
          other.code == this.code &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.isPublic == this.isPublic &&
          other.payloadJson == this.payloadJson &&
          other.noteCount == this.noteCount &&
          other.createdAt == this.createdAt);
}

class MockSharedPacksCompanion extends UpdateCompanion<MockSharedPack> {
  final Value<String> code;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<bool> isPublic;
  final Value<String> payloadJson;
  final Value<int> noteCount;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MockSharedPacksCompanion({
    this.code = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.isPublic = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.noteCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockSharedPacksCompanion.insert({
    required String code,
    required String ownerId,
    required String title,
    this.isPublic = const Value.absent(),
    required String payloadJson,
    required int noteCount,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       ownerId = Value(ownerId),
       title = Value(title),
       payloadJson = Value(payloadJson),
       noteCount = Value(noteCount),
       createdAt = Value(createdAt);
  static Insertable<MockSharedPack> custom({
    Expression<String>? code,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<bool>? isPublic,
    Expression<String>? payloadJson,
    Expression<int>? noteCount,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (isPublic != null) 'is_public': isPublic,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (noteCount != null) 'note_count': noteCount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockSharedPacksCompanion copyWith({
    Value<String>? code,
    Value<String>? ownerId,
    Value<String>? title,
    Value<bool>? isPublic,
    Value<String>? payloadJson,
    Value<int>? noteCount,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MockSharedPacksCompanion(
      code: code ?? this.code,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      isPublic: isPublic ?? this.isPublic,
      payloadJson: payloadJson ?? this.payloadJson,
      noteCount: noteCount ?? this.noteCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (isPublic.present) {
      map['is_public'] = Variable<bool>(isPublic.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (noteCount.present) {
      map['note_count'] = Variable<int>(noteCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockSharedPacksCompanion(')
          ..write('code: $code, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('isPublic: $isPublic, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('noteCount: $noteCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockProfilesTable extends MockProfiles
    with TableInfo<$MockProfilesTable, MockProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
    'bio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    displayName,
    bio,
    email,
    phone,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('bio')) {
      context.handle(
        _bioMeta,
        bio.isAcceptableOrUnknown(data['bio']!, _bioMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  MockProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      bio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MockProfilesTable createAlias(String alias) {
    return $MockProfilesTable(attachedDatabase, alias);
  }
}

class MockProfile extends DataClass implements Insertable<MockProfile> {
  final String userId;
  final String displayName;
  final String bio;
  final String? email;
  final String? phone;
  final DateTime updatedAt;
  const MockProfile({
    required this.userId,
    required this.displayName,
    required this.bio,
    this.email,
    this.phone,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['display_name'] = Variable<String>(displayName);
    map['bio'] = Variable<String>(bio);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MockProfilesCompanion toCompanion(bool nullToAbsent) {
    return MockProfilesCompanion(
      userId: Value(userId),
      displayName: Value(displayName),
      bio: Value(bio),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      updatedAt: Value(updatedAt),
    );
  }

  factory MockProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockProfile(
      userId: serializer.fromJson<String>(json['userId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      bio: serializer.fromJson<String>(json['bio']),
      email: serializer.fromJson<String?>(json['email']),
      phone: serializer.fromJson<String?>(json['phone']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'displayName': serializer.toJson<String>(displayName),
      'bio': serializer.toJson<String>(bio),
      'email': serializer.toJson<String?>(email),
      'phone': serializer.toJson<String?>(phone),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MockProfile copyWith({
    String? userId,
    String? displayName,
    String? bio,
    Value<String?> email = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    DateTime? updatedAt,
  }) => MockProfile(
    userId: userId ?? this.userId,
    displayName: displayName ?? this.displayName,
    bio: bio ?? this.bio,
    email: email.present ? email.value : this.email,
    phone: phone.present ? phone.value : this.phone,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MockProfile copyWithCompanion(MockProfilesCompanion data) {
    return MockProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      bio: data.bio.present ? data.bio.value : this.bio,
      email: data.email.present ? data.email.value : this.email,
      phone: data.phone.present ? data.phone.value : this.phone,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockProfile(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('bio: $bio, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(userId, displayName, bio, email, phone, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockProfile &&
          other.userId == this.userId &&
          other.displayName == this.displayName &&
          other.bio == this.bio &&
          other.email == this.email &&
          other.phone == this.phone &&
          other.updatedAt == this.updatedAt);
}

class MockProfilesCompanion extends UpdateCompanion<MockProfile> {
  final Value<String> userId;
  final Value<String> displayName;
  final Value<String> bio;
  final Value<String?> email;
  final Value<String?> phone;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MockProfilesCompanion({
    this.userId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.bio = const Value.absent(),
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockProfilesCompanion.insert({
    required String userId,
    required String displayName,
    this.bio = const Value.absent(),
    this.email = const Value.absent(),
    this.phone = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       displayName = Value(displayName),
       updatedAt = Value(updatedAt);
  static Insertable<MockProfile> custom({
    Expression<String>? userId,
    Expression<String>? displayName,
    Expression<String>? bio,
    Expression<String>? email,
    Expression<String>? phone,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (displayName != null) 'display_name': displayName,
      if (bio != null) 'bio': bio,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockProfilesCompanion copyWith({
    Value<String>? userId,
    Value<String>? displayName,
    Value<String>? bio,
    Value<String?>? email,
    Value<String?>? phone,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MockProfilesCompanion(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('bio: $bio, ')
          ..write('email: $email, ')
          ..write('phone: $phone, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockFriendshipsTable extends MockFriendships
    with TableInfo<$MockFriendshipsTable, MockFriendship> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockFriendshipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pairIdMeta = const VerificationMeta('pairId');
  @override
  late final GeneratedColumn<String> pairId = GeneratedColumn<String>(
    'pair_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requesterIdMeta = const VerificationMeta(
    'requesterId',
  );
  @override
  late final GeneratedColumn<String> requesterId = GeneratedColumn<String>(
    'requester_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addresseeIdMeta = const VerificationMeta(
    'addresseeId',
  );
  @override
  late final GeneratedColumn<String> addresseeId = GeneratedColumn<String>(
    'addressee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blockedByMeta = const VerificationMeta(
    'blockedBy',
  );
  @override
  late final GeneratedColumn<String> blockedBy = GeneratedColumn<String>(
    'blocked_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    pairId,
    requesterId,
    addresseeId,
    status,
    blockedBy,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_friendships';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockFriendship> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pair_id')) {
      context.handle(
        _pairIdMeta,
        pairId.isAcceptableOrUnknown(data['pair_id']!, _pairIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pairIdMeta);
    }
    if (data.containsKey('requester_id')) {
      context.handle(
        _requesterIdMeta,
        requesterId.isAcceptableOrUnknown(
          data['requester_id']!,
          _requesterIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requesterIdMeta);
    }
    if (data.containsKey('addressee_id')) {
      context.handle(
        _addresseeIdMeta,
        addresseeId.isAcceptableOrUnknown(
          data['addressee_id']!,
          _addresseeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_addresseeIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('blocked_by')) {
      context.handle(
        _blockedByMeta,
        blockedBy.isAcceptableOrUnknown(data['blocked_by']!, _blockedByMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pairId};
  @override
  MockFriendship map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockFriendship(
      pairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_id'],
      )!,
      requesterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}requester_id'],
      )!,
      addresseeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}addressee_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      blockedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}blocked_by'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MockFriendshipsTable createAlias(String alias) {
    return $MockFriendshipsTable(attachedDatabase, alias);
  }
}

class MockFriendship extends DataClass implements Insertable<MockFriendship> {
  final String pairId;
  final String requesterId;
  final String addresseeId;
  final String status;
  final String? blockedBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  const MockFriendship({
    required this.pairId,
    required this.requesterId,
    required this.addresseeId,
    required this.status,
    this.blockedBy,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pair_id'] = Variable<String>(pairId);
    map['requester_id'] = Variable<String>(requesterId);
    map['addressee_id'] = Variable<String>(addresseeId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || blockedBy != null) {
      map['blocked_by'] = Variable<String>(blockedBy);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MockFriendshipsCompanion toCompanion(bool nullToAbsent) {
    return MockFriendshipsCompanion(
      pairId: Value(pairId),
      requesterId: Value(requesterId),
      addresseeId: Value(addresseeId),
      status: Value(status),
      blockedBy: blockedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(blockedBy),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MockFriendship.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockFriendship(
      pairId: serializer.fromJson<String>(json['pairId']),
      requesterId: serializer.fromJson<String>(json['requesterId']),
      addresseeId: serializer.fromJson<String>(json['addresseeId']),
      status: serializer.fromJson<String>(json['status']),
      blockedBy: serializer.fromJson<String?>(json['blockedBy']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pairId': serializer.toJson<String>(pairId),
      'requesterId': serializer.toJson<String>(requesterId),
      'addresseeId': serializer.toJson<String>(addresseeId),
      'status': serializer.toJson<String>(status),
      'blockedBy': serializer.toJson<String?>(blockedBy),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MockFriendship copyWith({
    String? pairId,
    String? requesterId,
    String? addresseeId,
    String? status,
    Value<String?> blockedBy = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => MockFriendship(
    pairId: pairId ?? this.pairId,
    requesterId: requesterId ?? this.requesterId,
    addresseeId: addresseeId ?? this.addresseeId,
    status: status ?? this.status,
    blockedBy: blockedBy.present ? blockedBy.value : this.blockedBy,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MockFriendship copyWithCompanion(MockFriendshipsCompanion data) {
    return MockFriendship(
      pairId: data.pairId.present ? data.pairId.value : this.pairId,
      requesterId: data.requesterId.present
          ? data.requesterId.value
          : this.requesterId,
      addresseeId: data.addresseeId.present
          ? data.addresseeId.value
          : this.addresseeId,
      status: data.status.present ? data.status.value : this.status,
      blockedBy: data.blockedBy.present ? data.blockedBy.value : this.blockedBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockFriendship(')
          ..write('pairId: $pairId, ')
          ..write('requesterId: $requesterId, ')
          ..write('addresseeId: $addresseeId, ')
          ..write('status: $status, ')
          ..write('blockedBy: $blockedBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    pairId,
    requesterId,
    addresseeId,
    status,
    blockedBy,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockFriendship &&
          other.pairId == this.pairId &&
          other.requesterId == this.requesterId &&
          other.addresseeId == this.addresseeId &&
          other.status == this.status &&
          other.blockedBy == this.blockedBy &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MockFriendshipsCompanion extends UpdateCompanion<MockFriendship> {
  final Value<String> pairId;
  final Value<String> requesterId;
  final Value<String> addresseeId;
  final Value<String> status;
  final Value<String?> blockedBy;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MockFriendshipsCompanion({
    this.pairId = const Value.absent(),
    this.requesterId = const Value.absent(),
    this.addresseeId = const Value.absent(),
    this.status = const Value.absent(),
    this.blockedBy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockFriendshipsCompanion.insert({
    required String pairId,
    required String requesterId,
    required String addresseeId,
    required String status,
    this.blockedBy = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : pairId = Value(pairId),
       requesterId = Value(requesterId),
       addresseeId = Value(addresseeId),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MockFriendship> custom({
    Expression<String>? pairId,
    Expression<String>? requesterId,
    Expression<String>? addresseeId,
    Expression<String>? status,
    Expression<String>? blockedBy,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (pairId != null) 'pair_id': pairId,
      if (requesterId != null) 'requester_id': requesterId,
      if (addresseeId != null) 'addressee_id': addresseeId,
      if (status != null) 'status': status,
      if (blockedBy != null) 'blocked_by': blockedBy,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockFriendshipsCompanion copyWith({
    Value<String>? pairId,
    Value<String>? requesterId,
    Value<String>? addresseeId,
    Value<String>? status,
    Value<String?>? blockedBy,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MockFriendshipsCompanion(
      pairId: pairId ?? this.pairId,
      requesterId: requesterId ?? this.requesterId,
      addresseeId: addresseeId ?? this.addresseeId,
      status: status ?? this.status,
      blockedBy: blockedBy ?? this.blockedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pairId.present) {
      map['pair_id'] = Variable<String>(pairId.value);
    }
    if (requesterId.present) {
      map['requester_id'] = Variable<String>(requesterId.value);
    }
    if (addresseeId.present) {
      map['addressee_id'] = Variable<String>(addresseeId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (blockedBy.present) {
      map['blocked_by'] = Variable<String>(blockedBy.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockFriendshipsCompanion(')
          ..write('pairId: $pairId, ')
          ..write('requesterId: $requesterId, ')
          ..write('addresseeId: $addresseeId, ')
          ..write('status: $status, ')
          ..write('blockedBy: $blockedBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockConversationsTable extends MockConversations
    with TableInfo<$MockConversationsTable, MockConversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dmPairIdMeta = const VerificationMeta(
    'dmPairId',
  );
  @override
  late final GeneratedColumn<String> dmPairId = GeneratedColumn<String>(
    'dm_pair_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdsJsonMeta = const VerificationMeta(
    'memberIdsJson',
  );
  @override
  late final GeneratedColumn<String> memberIdsJson = GeneratedColumn<String>(
    'member_ids_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberNamesJsonMeta = const VerificationMeta(
    'memberNamesJson',
  );
  @override
  late final GeneratedColumn<String> memberNamesJson = GeneratedColumn<String>(
    'member_names_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastMessageTextMeta = const VerificationMeta(
    'lastMessageText',
  );
  @override
  late final GeneratedColumn<String> lastMessageText = GeneratedColumn<String>(
    'last_message_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastMessageSenderIdMeta =
      const VerificationMeta('lastMessageSenderId');
  @override
  late final GeneratedColumn<String> lastMessageSenderId =
      GeneratedColumn<String>(
        'last_message_sender_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastMessageTypeMeta = const VerificationMeta(
    'lastMessageType',
  );
  @override
  late final GeneratedColumn<String> lastMessageType = GeneratedColumn<String>(
    'last_message_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _lastMessageAtMeta = const VerificationMeta(
    'lastMessageAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastMessageAt =
      GeneratedColumn<DateTime>(
        'last_message_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _lastReadAtJsonMeta = const VerificationMeta(
    'lastReadAtJson',
  );
  @override
  late final GeneratedColumn<String> lastReadAtJson = GeneratedColumn<String>(
    'last_read_at_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    dmPairId,
    title,
    createdBy,
    memberIdsJson,
    memberNamesJson,
    lastMessageText,
    lastMessageSenderId,
    lastMessageType,
    lastMessageAt,
    lastReadAtJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockConversation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('dm_pair_id')) {
      context.handle(
        _dmPairIdMeta,
        dmPairId.isAcceptableOrUnknown(data['dm_pair_id']!, _dmPairIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('member_ids_json')) {
      context.handle(
        _memberIdsJsonMeta,
        memberIdsJson.isAcceptableOrUnknown(
          data['member_ids_json']!,
          _memberIdsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_memberIdsJsonMeta);
    }
    if (data.containsKey('member_names_json')) {
      context.handle(
        _memberNamesJsonMeta,
        memberNamesJson.isAcceptableOrUnknown(
          data['member_names_json']!,
          _memberNamesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_memberNamesJsonMeta);
    }
    if (data.containsKey('last_message_text')) {
      context.handle(
        _lastMessageTextMeta,
        lastMessageText.isAcceptableOrUnknown(
          data['last_message_text']!,
          _lastMessageTextMeta,
        ),
      );
    }
    if (data.containsKey('last_message_sender_id')) {
      context.handle(
        _lastMessageSenderIdMeta,
        lastMessageSenderId.isAcceptableOrUnknown(
          data['last_message_sender_id']!,
          _lastMessageSenderIdMeta,
        ),
      );
    }
    if (data.containsKey('last_message_type')) {
      context.handle(
        _lastMessageTypeMeta,
        lastMessageType.isAcceptableOrUnknown(
          data['last_message_type']!,
          _lastMessageTypeMeta,
        ),
      );
    }
    if (data.containsKey('last_message_at')) {
      context.handle(
        _lastMessageAtMeta,
        lastMessageAt.isAcceptableOrUnknown(
          data['last_message_at']!,
          _lastMessageAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastMessageAtMeta);
    }
    if (data.containsKey('last_read_at_json')) {
      context.handle(
        _lastReadAtJsonMeta,
        lastReadAtJson.isAcceptableOrUnknown(
          data['last_read_at_json']!,
          _lastReadAtJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MockConversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockConversation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      dmPairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dm_pair_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      memberIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_ids_json'],
      )!,
      memberNamesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_names_json'],
      )!,
      lastMessageText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_text'],
      )!,
      lastMessageSenderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_sender_id'],
      ),
      lastMessageType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_type'],
      )!,
      lastMessageAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_message_at'],
      )!,
      lastReadAtJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_read_at_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MockConversationsTable createAlias(String alias) {
    return $MockConversationsTable(attachedDatabase, alias);
  }
}

class MockConversation extends DataClass
    implements Insertable<MockConversation> {
  final String id;
  final String type;
  final String? dmPairId;
  final String title;
  final String createdBy;
  final String memberIdsJson;
  final String memberNamesJson;
  final String lastMessageText;
  final String? lastMessageSenderId;
  final String lastMessageType;
  final DateTime lastMessageAt;
  final String lastReadAtJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const MockConversation({
    required this.id,
    required this.type,
    this.dmPairId,
    required this.title,
    required this.createdBy,
    required this.memberIdsJson,
    required this.memberNamesJson,
    required this.lastMessageText,
    this.lastMessageSenderId,
    required this.lastMessageType,
    required this.lastMessageAt,
    required this.lastReadAtJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || dmPairId != null) {
      map['dm_pair_id'] = Variable<String>(dmPairId);
    }
    map['title'] = Variable<String>(title);
    map['created_by'] = Variable<String>(createdBy);
    map['member_ids_json'] = Variable<String>(memberIdsJson);
    map['member_names_json'] = Variable<String>(memberNamesJson);
    map['last_message_text'] = Variable<String>(lastMessageText);
    if (!nullToAbsent || lastMessageSenderId != null) {
      map['last_message_sender_id'] = Variable<String>(lastMessageSenderId);
    }
    map['last_message_type'] = Variable<String>(lastMessageType);
    map['last_message_at'] = Variable<DateTime>(lastMessageAt);
    map['last_read_at_json'] = Variable<String>(lastReadAtJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MockConversationsCompanion toCompanion(bool nullToAbsent) {
    return MockConversationsCompanion(
      id: Value(id),
      type: Value(type),
      dmPairId: dmPairId == null && nullToAbsent
          ? const Value.absent()
          : Value(dmPairId),
      title: Value(title),
      createdBy: Value(createdBy),
      memberIdsJson: Value(memberIdsJson),
      memberNamesJson: Value(memberNamesJson),
      lastMessageText: Value(lastMessageText),
      lastMessageSenderId: lastMessageSenderId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageSenderId),
      lastMessageType: Value(lastMessageType),
      lastMessageAt: Value(lastMessageAt),
      lastReadAtJson: Value(lastReadAtJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MockConversation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockConversation(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      dmPairId: serializer.fromJson<String?>(json['dmPairId']),
      title: serializer.fromJson<String>(json['title']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      memberIdsJson: serializer.fromJson<String>(json['memberIdsJson']),
      memberNamesJson: serializer.fromJson<String>(json['memberNamesJson']),
      lastMessageText: serializer.fromJson<String>(json['lastMessageText']),
      lastMessageSenderId: serializer.fromJson<String?>(
        json['lastMessageSenderId'],
      ),
      lastMessageType: serializer.fromJson<String>(json['lastMessageType']),
      lastMessageAt: serializer.fromJson<DateTime>(json['lastMessageAt']),
      lastReadAtJson: serializer.fromJson<String>(json['lastReadAtJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'dmPairId': serializer.toJson<String?>(dmPairId),
      'title': serializer.toJson<String>(title),
      'createdBy': serializer.toJson<String>(createdBy),
      'memberIdsJson': serializer.toJson<String>(memberIdsJson),
      'memberNamesJson': serializer.toJson<String>(memberNamesJson),
      'lastMessageText': serializer.toJson<String>(lastMessageText),
      'lastMessageSenderId': serializer.toJson<String?>(lastMessageSenderId),
      'lastMessageType': serializer.toJson<String>(lastMessageType),
      'lastMessageAt': serializer.toJson<DateTime>(lastMessageAt),
      'lastReadAtJson': serializer.toJson<String>(lastReadAtJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MockConversation copyWith({
    String? id,
    String? type,
    Value<String?> dmPairId = const Value.absent(),
    String? title,
    String? createdBy,
    String? memberIdsJson,
    String? memberNamesJson,
    String? lastMessageText,
    Value<String?> lastMessageSenderId = const Value.absent(),
    String? lastMessageType,
    DateTime? lastMessageAt,
    String? lastReadAtJson,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => MockConversation(
    id: id ?? this.id,
    type: type ?? this.type,
    dmPairId: dmPairId.present ? dmPairId.value : this.dmPairId,
    title: title ?? this.title,
    createdBy: createdBy ?? this.createdBy,
    memberIdsJson: memberIdsJson ?? this.memberIdsJson,
    memberNamesJson: memberNamesJson ?? this.memberNamesJson,
    lastMessageText: lastMessageText ?? this.lastMessageText,
    lastMessageSenderId: lastMessageSenderId.present
        ? lastMessageSenderId.value
        : this.lastMessageSenderId,
    lastMessageType: lastMessageType ?? this.lastMessageType,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    lastReadAtJson: lastReadAtJson ?? this.lastReadAtJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MockConversation copyWithCompanion(MockConversationsCompanion data) {
    return MockConversation(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      dmPairId: data.dmPairId.present ? data.dmPairId.value : this.dmPairId,
      title: data.title.present ? data.title.value : this.title,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      memberIdsJson: data.memberIdsJson.present
          ? data.memberIdsJson.value
          : this.memberIdsJson,
      memberNamesJson: data.memberNamesJson.present
          ? data.memberNamesJson.value
          : this.memberNamesJson,
      lastMessageText: data.lastMessageText.present
          ? data.lastMessageText.value
          : this.lastMessageText,
      lastMessageSenderId: data.lastMessageSenderId.present
          ? data.lastMessageSenderId.value
          : this.lastMessageSenderId,
      lastMessageType: data.lastMessageType.present
          ? data.lastMessageType.value
          : this.lastMessageType,
      lastMessageAt: data.lastMessageAt.present
          ? data.lastMessageAt.value
          : this.lastMessageAt,
      lastReadAtJson: data.lastReadAtJson.present
          ? data.lastReadAtJson.value
          : this.lastReadAtJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockConversation(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('dmPairId: $dmPairId, ')
          ..write('title: $title, ')
          ..write('createdBy: $createdBy, ')
          ..write('memberIdsJson: $memberIdsJson, ')
          ..write('memberNamesJson: $memberNamesJson, ')
          ..write('lastMessageText: $lastMessageText, ')
          ..write('lastMessageSenderId: $lastMessageSenderId, ')
          ..write('lastMessageType: $lastMessageType, ')
          ..write('lastMessageAt: $lastMessageAt, ')
          ..write('lastReadAtJson: $lastReadAtJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    dmPairId,
    title,
    createdBy,
    memberIdsJson,
    memberNamesJson,
    lastMessageText,
    lastMessageSenderId,
    lastMessageType,
    lastMessageAt,
    lastReadAtJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockConversation &&
          other.id == this.id &&
          other.type == this.type &&
          other.dmPairId == this.dmPairId &&
          other.title == this.title &&
          other.createdBy == this.createdBy &&
          other.memberIdsJson == this.memberIdsJson &&
          other.memberNamesJson == this.memberNamesJson &&
          other.lastMessageText == this.lastMessageText &&
          other.lastMessageSenderId == this.lastMessageSenderId &&
          other.lastMessageType == this.lastMessageType &&
          other.lastMessageAt == this.lastMessageAt &&
          other.lastReadAtJson == this.lastReadAtJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MockConversationsCompanion extends UpdateCompanion<MockConversation> {
  final Value<String> id;
  final Value<String> type;
  final Value<String?> dmPairId;
  final Value<String> title;
  final Value<String> createdBy;
  final Value<String> memberIdsJson;
  final Value<String> memberNamesJson;
  final Value<String> lastMessageText;
  final Value<String?> lastMessageSenderId;
  final Value<String> lastMessageType;
  final Value<DateTime> lastMessageAt;
  final Value<String> lastReadAtJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MockConversationsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.dmPairId = const Value.absent(),
    this.title = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.memberIdsJson = const Value.absent(),
    this.memberNamesJson = const Value.absent(),
    this.lastMessageText = const Value.absent(),
    this.lastMessageSenderId = const Value.absent(),
    this.lastMessageType = const Value.absent(),
    this.lastMessageAt = const Value.absent(),
    this.lastReadAtJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockConversationsCompanion.insert({
    required String id,
    required String type,
    this.dmPairId = const Value.absent(),
    this.title = const Value.absent(),
    required String createdBy,
    required String memberIdsJson,
    required String memberNamesJson,
    this.lastMessageText = const Value.absent(),
    this.lastMessageSenderId = const Value.absent(),
    this.lastMessageType = const Value.absent(),
    required DateTime lastMessageAt,
    this.lastReadAtJson = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       createdBy = Value(createdBy),
       memberIdsJson = Value(memberIdsJson),
       memberNamesJson = Value(memberNamesJson),
       lastMessageAt = Value(lastMessageAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MockConversation> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? dmPairId,
    Expression<String>? title,
    Expression<String>? createdBy,
    Expression<String>? memberIdsJson,
    Expression<String>? memberNamesJson,
    Expression<String>? lastMessageText,
    Expression<String>? lastMessageSenderId,
    Expression<String>? lastMessageType,
    Expression<DateTime>? lastMessageAt,
    Expression<String>? lastReadAtJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (dmPairId != null) 'dm_pair_id': dmPairId,
      if (title != null) 'title': title,
      if (createdBy != null) 'created_by': createdBy,
      if (memberIdsJson != null) 'member_ids_json': memberIdsJson,
      if (memberNamesJson != null) 'member_names_json': memberNamesJson,
      if (lastMessageText != null) 'last_message_text': lastMessageText,
      if (lastMessageSenderId != null)
        'last_message_sender_id': lastMessageSenderId,
      if (lastMessageType != null) 'last_message_type': lastMessageType,
      if (lastMessageAt != null) 'last_message_at': lastMessageAt,
      if (lastReadAtJson != null) 'last_read_at_json': lastReadAtJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockConversationsCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String?>? dmPairId,
    Value<String>? title,
    Value<String>? createdBy,
    Value<String>? memberIdsJson,
    Value<String>? memberNamesJson,
    Value<String>? lastMessageText,
    Value<String?>? lastMessageSenderId,
    Value<String>? lastMessageType,
    Value<DateTime>? lastMessageAt,
    Value<String>? lastReadAtJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MockConversationsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      dmPairId: dmPairId ?? this.dmPairId,
      title: title ?? this.title,
      createdBy: createdBy ?? this.createdBy,
      memberIdsJson: memberIdsJson ?? this.memberIdsJson,
      memberNamesJson: memberNamesJson ?? this.memberNamesJson,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageType: lastMessageType ?? this.lastMessageType,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastReadAtJson: lastReadAtJson ?? this.lastReadAtJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (dmPairId.present) {
      map['dm_pair_id'] = Variable<String>(dmPairId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (memberIdsJson.present) {
      map['member_ids_json'] = Variable<String>(memberIdsJson.value);
    }
    if (memberNamesJson.present) {
      map['member_names_json'] = Variable<String>(memberNamesJson.value);
    }
    if (lastMessageText.present) {
      map['last_message_text'] = Variable<String>(lastMessageText.value);
    }
    if (lastMessageSenderId.present) {
      map['last_message_sender_id'] = Variable<String>(
        lastMessageSenderId.value,
      );
    }
    if (lastMessageType.present) {
      map['last_message_type'] = Variable<String>(lastMessageType.value);
    }
    if (lastMessageAt.present) {
      map['last_message_at'] = Variable<DateTime>(lastMessageAt.value);
    }
    if (lastReadAtJson.present) {
      map['last_read_at_json'] = Variable<String>(lastReadAtJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockConversationsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('dmPairId: $dmPairId, ')
          ..write('title: $title, ')
          ..write('createdBy: $createdBy, ')
          ..write('memberIdsJson: $memberIdsJson, ')
          ..write('memberNamesJson: $memberNamesJson, ')
          ..write('lastMessageText: $lastMessageText, ')
          ..write('lastMessageSenderId: $lastMessageSenderId, ')
          ..write('lastMessageType: $lastMessageType, ')
          ..write('lastMessageAt: $lastMessageAt, ')
          ..write('lastReadAtJson: $lastReadAtJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MockMessagesTable extends MockMessages
    with TableInfo<$MockMessagesTable, MockMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MockMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderIdMeta = const VerificationMeta(
    'senderId',
  );
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
    'sender_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderNameMeta = const VerificationMeta(
    'senderName',
  );
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
    'sender_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyTextMeta = const VerificationMeta(
    'bodyText',
  );
  @override
  late final GeneratedColumn<String> bodyText = GeneratedColumn<String>(
    'body_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _verseAnchorJsonMeta = const VerificationMeta(
    'verseAnchorJson',
  );
  @override
  late final GeneratedColumn<String> verseAnchorJson = GeneratedColumn<String>(
    'verse_anchor_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shareCodeMeta = const VerificationMeta(
    'shareCode',
  );
  @override
  late final GeneratedColumn<String> shareCode = GeneratedColumn<String>(
    'share_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shareCodeTitleMeta = const VerificationMeta(
    'shareCodeTitle',
  );
  @override
  late final GeneratedColumn<String> shareCodeTitle = GeneratedColumn<String>(
    'share_code_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shareCodeNoteCountMeta =
      const VerificationMeta('shareCodeNoteCount');
  @override
  late final GeneratedColumn<int> shareCodeNoteCount = GeneratedColumn<int>(
    'share_code_note_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    conversationId,
    senderId,
    senderName,
    type,
    bodyText,
    verseAnchorJson,
    shareCode,
    shareCodeTitle,
    shareCodeNoteCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mock_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<MockMessage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('sender_id')) {
      context.handle(
        _senderIdMeta,
        senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_senderIdMeta);
    }
    if (data.containsKey('sender_name')) {
      context.handle(
        _senderNameMeta,
        senderName.isAcceptableOrUnknown(data['sender_name']!, _senderNameMeta),
      );
    } else if (isInserting) {
      context.missing(_senderNameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('body_text')) {
      context.handle(
        _bodyTextMeta,
        bodyText.isAcceptableOrUnknown(data['body_text']!, _bodyTextMeta),
      );
    }
    if (data.containsKey('verse_anchor_json')) {
      context.handle(
        _verseAnchorJsonMeta,
        verseAnchorJson.isAcceptableOrUnknown(
          data['verse_anchor_json']!,
          _verseAnchorJsonMeta,
        ),
      );
    }
    if (data.containsKey('share_code')) {
      context.handle(
        _shareCodeMeta,
        shareCode.isAcceptableOrUnknown(data['share_code']!, _shareCodeMeta),
      );
    }
    if (data.containsKey('share_code_title')) {
      context.handle(
        _shareCodeTitleMeta,
        shareCodeTitle.isAcceptableOrUnknown(
          data['share_code_title']!,
          _shareCodeTitleMeta,
        ),
      );
    }
    if (data.containsKey('share_code_note_count')) {
      context.handle(
        _shareCodeNoteCountMeta,
        shareCodeNoteCount.isAcceptableOrUnknown(
          data['share_code_note_count']!,
          _shareCodeNoteCountMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MockMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MockMessage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      senderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_id'],
      )!,
      senderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      bodyText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_text'],
      )!,
      verseAnchorJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_anchor_json'],
      ),
      shareCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}share_code'],
      ),
      shareCodeTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}share_code_title'],
      ),
      shareCodeNoteCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}share_code_note_count'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MockMessagesTable createAlias(String alias) {
    return $MockMessagesTable(attachedDatabase, alias);
  }
}

class MockMessage extends DataClass implements Insertable<MockMessage> {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String type;
  final String bodyText;
  final String? verseAnchorJson;
  final String? shareCode;
  final String? shareCodeTitle;
  final int? shareCodeNoteCount;
  final DateTime createdAt;
  const MockMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.bodyText,
    this.verseAnchorJson,
    this.shareCode,
    this.shareCodeTitle,
    this.shareCodeNoteCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    map['sender_id'] = Variable<String>(senderId);
    map['sender_name'] = Variable<String>(senderName);
    map['type'] = Variable<String>(type);
    map['body_text'] = Variable<String>(bodyText);
    if (!nullToAbsent || verseAnchorJson != null) {
      map['verse_anchor_json'] = Variable<String>(verseAnchorJson);
    }
    if (!nullToAbsent || shareCode != null) {
      map['share_code'] = Variable<String>(shareCode);
    }
    if (!nullToAbsent || shareCodeTitle != null) {
      map['share_code_title'] = Variable<String>(shareCodeTitle);
    }
    if (!nullToAbsent || shareCodeNoteCount != null) {
      map['share_code_note_count'] = Variable<int>(shareCodeNoteCount);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MockMessagesCompanion toCompanion(bool nullToAbsent) {
    return MockMessagesCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      senderId: Value(senderId),
      senderName: Value(senderName),
      type: Value(type),
      bodyText: Value(bodyText),
      verseAnchorJson: verseAnchorJson == null && nullToAbsent
          ? const Value.absent()
          : Value(verseAnchorJson),
      shareCode: shareCode == null && nullToAbsent
          ? const Value.absent()
          : Value(shareCode),
      shareCodeTitle: shareCodeTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(shareCodeTitle),
      shareCodeNoteCount: shareCodeNoteCount == null && nullToAbsent
          ? const Value.absent()
          : Value(shareCodeNoteCount),
      createdAt: Value(createdAt),
    );
  }

  factory MockMessage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MockMessage(
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      senderId: serializer.fromJson<String>(json['senderId']),
      senderName: serializer.fromJson<String>(json['senderName']),
      type: serializer.fromJson<String>(json['type']),
      bodyText: serializer.fromJson<String>(json['bodyText']),
      verseAnchorJson: serializer.fromJson<String?>(json['verseAnchorJson']),
      shareCode: serializer.fromJson<String?>(json['shareCode']),
      shareCodeTitle: serializer.fromJson<String?>(json['shareCodeTitle']),
      shareCodeNoteCount: serializer.fromJson<int?>(json['shareCodeNoteCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'senderId': serializer.toJson<String>(senderId),
      'senderName': serializer.toJson<String>(senderName),
      'type': serializer.toJson<String>(type),
      'bodyText': serializer.toJson<String>(bodyText),
      'verseAnchorJson': serializer.toJson<String?>(verseAnchorJson),
      'shareCode': serializer.toJson<String?>(shareCode),
      'shareCodeTitle': serializer.toJson<String?>(shareCodeTitle),
      'shareCodeNoteCount': serializer.toJson<int?>(shareCodeNoteCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MockMessage copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? senderName,
    String? type,
    String? bodyText,
    Value<String?> verseAnchorJson = const Value.absent(),
    Value<String?> shareCode = const Value.absent(),
    Value<String?> shareCodeTitle = const Value.absent(),
    Value<int?> shareCodeNoteCount = const Value.absent(),
    DateTime? createdAt,
  }) => MockMessage(
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    senderId: senderId ?? this.senderId,
    senderName: senderName ?? this.senderName,
    type: type ?? this.type,
    bodyText: bodyText ?? this.bodyText,
    verseAnchorJson: verseAnchorJson.present
        ? verseAnchorJson.value
        : this.verseAnchorJson,
    shareCode: shareCode.present ? shareCode.value : this.shareCode,
    shareCodeTitle: shareCodeTitle.present
        ? shareCodeTitle.value
        : this.shareCodeTitle,
    shareCodeNoteCount: shareCodeNoteCount.present
        ? shareCodeNoteCount.value
        : this.shareCodeNoteCount,
    createdAt: createdAt ?? this.createdAt,
  );
  MockMessage copyWithCompanion(MockMessagesCompanion data) {
    return MockMessage(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      senderName: data.senderName.present
          ? data.senderName.value
          : this.senderName,
      type: data.type.present ? data.type.value : this.type,
      bodyText: data.bodyText.present ? data.bodyText.value : this.bodyText,
      verseAnchorJson: data.verseAnchorJson.present
          ? data.verseAnchorJson.value
          : this.verseAnchorJson,
      shareCode: data.shareCode.present ? data.shareCode.value : this.shareCode,
      shareCodeTitle: data.shareCodeTitle.present
          ? data.shareCodeTitle.value
          : this.shareCodeTitle,
      shareCodeNoteCount: data.shareCodeNoteCount.present
          ? data.shareCodeNoteCount.value
          : this.shareCodeNoteCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MockMessage(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('type: $type, ')
          ..write('bodyText: $bodyText, ')
          ..write('verseAnchorJson: $verseAnchorJson, ')
          ..write('shareCode: $shareCode, ')
          ..write('shareCodeTitle: $shareCodeTitle, ')
          ..write('shareCodeNoteCount: $shareCodeNoteCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    senderId,
    senderName,
    type,
    bodyText,
    verseAnchorJson,
    shareCode,
    shareCodeTitle,
    shareCodeNoteCount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MockMessage &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.senderId == this.senderId &&
          other.senderName == this.senderName &&
          other.type == this.type &&
          other.bodyText == this.bodyText &&
          other.verseAnchorJson == this.verseAnchorJson &&
          other.shareCode == this.shareCode &&
          other.shareCodeTitle == this.shareCodeTitle &&
          other.shareCodeNoteCount == this.shareCodeNoteCount &&
          other.createdAt == this.createdAt);
}

class MockMessagesCompanion extends UpdateCompanion<MockMessage> {
  final Value<String> id;
  final Value<String> conversationId;
  final Value<String> senderId;
  final Value<String> senderName;
  final Value<String> type;
  final Value<String> bodyText;
  final Value<String?> verseAnchorJson;
  final Value<String?> shareCode;
  final Value<String?> shareCodeTitle;
  final Value<int?> shareCodeNoteCount;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MockMessagesCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.senderId = const Value.absent(),
    this.senderName = const Value.absent(),
    this.type = const Value.absent(),
    this.bodyText = const Value.absent(),
    this.verseAnchorJson = const Value.absent(),
    this.shareCode = const Value.absent(),
    this.shareCodeTitle = const Value.absent(),
    this.shareCodeNoteCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MockMessagesCompanion.insert({
    required String id,
    required String conversationId,
    required String senderId,
    required String senderName,
    required String type,
    this.bodyText = const Value.absent(),
    this.verseAnchorJson = const Value.absent(),
    this.shareCode = const Value.absent(),
    this.shareCodeTitle = const Value.absent(),
    this.shareCodeNoteCount = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       conversationId = Value(conversationId),
       senderId = Value(senderId),
       senderName = Value(senderName),
       type = Value(type),
       createdAt = Value(createdAt);
  static Insertable<MockMessage> custom({
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<String>? senderId,
    Expression<String>? senderName,
    Expression<String>? type,
    Expression<String>? bodyText,
    Expression<String>? verseAnchorJson,
    Expression<String>? shareCode,
    Expression<String>? shareCodeTitle,
    Expression<int>? shareCodeNoteCount,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (senderId != null) 'sender_id': senderId,
      if (senderName != null) 'sender_name': senderName,
      if (type != null) 'type': type,
      if (bodyText != null) 'body_text': bodyText,
      if (verseAnchorJson != null) 'verse_anchor_json': verseAnchorJson,
      if (shareCode != null) 'share_code': shareCode,
      if (shareCodeTitle != null) 'share_code_title': shareCodeTitle,
      if (shareCodeNoteCount != null)
        'share_code_note_count': shareCodeNoteCount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MockMessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? conversationId,
    Value<String>? senderId,
    Value<String>? senderName,
    Value<String>? type,
    Value<String>? bodyText,
    Value<String?>? verseAnchorJson,
    Value<String?>? shareCode,
    Value<String?>? shareCodeTitle,
    Value<int?>? shareCodeNoteCount,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MockMessagesCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      type: type ?? this.type,
      bodyText: bodyText ?? this.bodyText,
      verseAnchorJson: verseAnchorJson ?? this.verseAnchorJson,
      shareCode: shareCode ?? this.shareCode,
      shareCodeTitle: shareCodeTitle ?? this.shareCodeTitle,
      shareCodeNoteCount: shareCodeNoteCount ?? this.shareCodeNoteCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (bodyText.present) {
      map['body_text'] = Variable<String>(bodyText.value);
    }
    if (verseAnchorJson.present) {
      map['verse_anchor_json'] = Variable<String>(verseAnchorJson.value);
    }
    if (shareCode.present) {
      map['share_code'] = Variable<String>(shareCode.value);
    }
    if (shareCodeTitle.present) {
      map['share_code_title'] = Variable<String>(shareCodeTitle.value);
    }
    if (shareCodeNoteCount.present) {
      map['share_code_note_count'] = Variable<int>(shareCodeNoteCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MockMessagesCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('type: $type, ')
          ..write('bodyText: $bodyText, ')
          ..write('verseAnchorJson: $verseAnchorJson, ')
          ..write('shareCode: $shareCode, ')
          ..write('shareCodeTitle: $shareCodeTitle, ')
          ..write('shareCodeNoteCount: $shareCodeNoteCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VerseBookmarksTable extends VerseBookmarks
    with TableInfo<$VerseBookmarksTable, VerseBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VerseBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookNameMeta = const VerificationMeta(
    'bookName',
  );
  @override
  late final GeneratedColumn<String> bookName = GeneratedColumn<String>(
    'book_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterMeta = const VerificationMeta(
    'chapter',
  );
  @override
  late final GeneratedColumn<int> chapter = GeneratedColumn<int>(
    'chapter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseStartMeta = const VerificationMeta(
    'verseStart',
  );
  @override
  late final GeneratedColumn<int> verseStart = GeneratedColumn<int>(
    'verse_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseEndMeta = const VerificationMeta(
    'verseEnd',
  );
  @override
  late final GeneratedColumn<int> verseEnd = GeneratedColumn<int>(
    'verse_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<String> noteId = GeneratedColumn<String>(
    'note_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    bookName,
    chapter,
    verseStart,
    verseEnd,
    noteId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'verse_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<VerseBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('book_name')) {
      context.handle(
        _bookNameMeta,
        bookName.isAcceptableOrUnknown(data['book_name']!, _bookNameMeta),
      );
    } else if (isInserting) {
      context.missing(_bookNameMeta);
    }
    if (data.containsKey('chapter')) {
      context.handle(
        _chapterMeta,
        chapter.isAcceptableOrUnknown(data['chapter']!, _chapterMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterMeta);
    }
    if (data.containsKey('verse_start')) {
      context.handle(
        _verseStartMeta,
        verseStart.isAcceptableOrUnknown(data['verse_start']!, _verseStartMeta),
      );
    } else if (isInserting) {
      context.missing(_verseStartMeta);
    }
    if (data.containsKey('verse_end')) {
      context.handle(
        _verseEndMeta,
        verseEnd.isAcceptableOrUnknown(data['verse_end']!, _verseEndMeta),
      );
    }
    if (data.containsKey('note_id')) {
      context.handle(
        _noteIdMeta,
        noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VerseBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VerseBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      bookName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_name'],
      )!,
      chapter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter'],
      )!,
      verseStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_start'],
      )!,
      verseEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_end'],
      ),
      noteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $VerseBookmarksTable createAlias(String alias) {
    return $VerseBookmarksTable(attachedDatabase, alias);
  }
}

class VerseBookmark extends DataClass implements Insertable<VerseBookmark> {
  final String id;
  final int bookId;
  final String bookName;
  final int chapter;
  final int verseStart;
  final int? verseEnd;
  final String? noteId;
  final DateTime createdAt;
  const VerseBookmark({
    required this.id,
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    this.verseEnd,
    this.noteId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<int>(bookId);
    map['book_name'] = Variable<String>(bookName);
    map['chapter'] = Variable<int>(chapter);
    map['verse_start'] = Variable<int>(verseStart);
    if (!nullToAbsent || verseEnd != null) {
      map['verse_end'] = Variable<int>(verseEnd);
    }
    if (!nullToAbsent || noteId != null) {
      map['note_id'] = Variable<String>(noteId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  VerseBookmarksCompanion toCompanion(bool nullToAbsent) {
    return VerseBookmarksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      bookName: Value(bookName),
      chapter: Value(chapter),
      verseStart: Value(verseStart),
      verseEnd: verseEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(verseEnd),
      noteId: noteId == null && nullToAbsent
          ? const Value.absent()
          : Value(noteId),
      createdAt: Value(createdAt),
    );
  }

  factory VerseBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VerseBookmark(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<int>(json['bookId']),
      bookName: serializer.fromJson<String>(json['bookName']),
      chapter: serializer.fromJson<int>(json['chapter']),
      verseStart: serializer.fromJson<int>(json['verseStart']),
      verseEnd: serializer.fromJson<int?>(json['verseEnd']),
      noteId: serializer.fromJson<String?>(json['noteId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<int>(bookId),
      'bookName': serializer.toJson<String>(bookName),
      'chapter': serializer.toJson<int>(chapter),
      'verseStart': serializer.toJson<int>(verseStart),
      'verseEnd': serializer.toJson<int?>(verseEnd),
      'noteId': serializer.toJson<String?>(noteId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  VerseBookmark copyWith({
    String? id,
    int? bookId,
    String? bookName,
    int? chapter,
    int? verseStart,
    Value<int?> verseEnd = const Value.absent(),
    Value<String?> noteId = const Value.absent(),
    DateTime? createdAt,
  }) => VerseBookmark(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    bookName: bookName ?? this.bookName,
    chapter: chapter ?? this.chapter,
    verseStart: verseStart ?? this.verseStart,
    verseEnd: verseEnd.present ? verseEnd.value : this.verseEnd,
    noteId: noteId.present ? noteId.value : this.noteId,
    createdAt: createdAt ?? this.createdAt,
  );
  VerseBookmark copyWithCompanion(VerseBookmarksCompanion data) {
    return VerseBookmark(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      bookName: data.bookName.present ? data.bookName.value : this.bookName,
      chapter: data.chapter.present ? data.chapter.value : this.chapter,
      verseStart: data.verseStart.present
          ? data.verseStart.value
          : this.verseStart,
      verseEnd: data.verseEnd.present ? data.verseEnd.value : this.verseEnd,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VerseBookmark(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('noteId: $noteId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    bookName,
    chapter,
    verseStart,
    verseEnd,
    noteId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VerseBookmark &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.bookName == this.bookName &&
          other.chapter == this.chapter &&
          other.verseStart == this.verseStart &&
          other.verseEnd == this.verseEnd &&
          other.noteId == this.noteId &&
          other.createdAt == this.createdAt);
}

class VerseBookmarksCompanion extends UpdateCompanion<VerseBookmark> {
  final Value<String> id;
  final Value<int> bookId;
  final Value<String> bookName;
  final Value<int> chapter;
  final Value<int> verseStart;
  final Value<int?> verseEnd;
  final Value<String?> noteId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const VerseBookmarksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.bookName = const Value.absent(),
    this.chapter = const Value.absent(),
    this.verseStart = const Value.absent(),
    this.verseEnd = const Value.absent(),
    this.noteId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VerseBookmarksCompanion.insert({
    required String id,
    required int bookId,
    required String bookName,
    required int chapter,
    required int verseStart,
    this.verseEnd = const Value.absent(),
    this.noteId = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       bookName = Value(bookName),
       chapter = Value(chapter),
       verseStart = Value(verseStart),
       createdAt = Value(createdAt);
  static Insertable<VerseBookmark> custom({
    Expression<String>? id,
    Expression<int>? bookId,
    Expression<String>? bookName,
    Expression<int>? chapter,
    Expression<int>? verseStart,
    Expression<int>? verseEnd,
    Expression<String>? noteId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (bookName != null) 'book_name': bookName,
      if (chapter != null) 'chapter': chapter,
      if (verseStart != null) 'verse_start': verseStart,
      if (verseEnd != null) 'verse_end': verseEnd,
      if (noteId != null) 'note_id': noteId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VerseBookmarksCompanion copyWith({
    Value<String>? id,
    Value<int>? bookId,
    Value<String>? bookName,
    Value<int>? chapter,
    Value<int>? verseStart,
    Value<int?>? verseEnd,
    Value<String?>? noteId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return VerseBookmarksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      bookName: bookName ?? this.bookName,
      chapter: chapter ?? this.chapter,
      verseStart: verseStart ?? this.verseStart,
      verseEnd: verseEnd ?? this.verseEnd,
      noteId: noteId ?? this.noteId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (bookName.present) {
      map['book_name'] = Variable<String>(bookName.value);
    }
    if (chapter.present) {
      map['chapter'] = Variable<int>(chapter.value);
    }
    if (verseStart.present) {
      map['verse_start'] = Variable<int>(verseStart.value);
    }
    if (verseEnd.present) {
      map['verse_end'] = Variable<int>(verseEnd.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<String>(noteId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VerseBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('bookName: $bookName, ')
          ..write('chapter: $chapter, ')
          ..write('verseStart: $verseStart, ')
          ..write('verseEnd: $verseEnd, ')
          ..write('noteId: $noteId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomReadingPlansTable extends CustomReadingPlans
    with TableInfo<$CustomReadingPlansTable, CustomReadingPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomReadingPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Custom'),
  );
  static const VerificationMeta _daysJsonMeta = const VerificationMeta(
    'daysJson',
  );
  @override
  late final GeneratedColumn<String> daysJson = GeneratedColumn<String>(
    'days_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    description,
    category,
    daysJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_reading_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomReadingPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('days_json')) {
      context.handle(
        _daysJsonMeta,
        daysJson.isAcceptableOrUnknown(data['days_json']!, _daysJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_daysJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomReadingPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomReadingPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      daysJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}days_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CustomReadingPlansTable createAlias(String alias) {
    return $CustomReadingPlansTable(attachedDatabase, alias);
  }
}

class CustomReadingPlan extends DataClass
    implements Insertable<CustomReadingPlan> {
  final String id;
  final String title;
  final String description;
  final String category;
  final String daysJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CustomReadingPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.daysJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['days_json'] = Variable<String>(daysJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CustomReadingPlansCompanion toCompanion(bool nullToAbsent) {
    return CustomReadingPlansCompanion(
      id: Value(id),
      title: Value(title),
      description: Value(description),
      category: Value(category),
      daysJson: Value(daysJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CustomReadingPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomReadingPlan(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      daysJson: serializer.fromJson<String>(json['daysJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'daysJson': serializer.toJson<String>(daysJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CustomReadingPlan copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? daysJson,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CustomReadingPlan(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    daysJson: daysJson ?? this.daysJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CustomReadingPlan copyWithCompanion(CustomReadingPlansCompanion data) {
    return CustomReadingPlan(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      category: data.category.present ? data.category.value : this.category,
      daysJson: data.daysJson.present ? data.daysJson.value : this.daysJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomReadingPlan(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('daysJson: $daysJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    category,
    daysJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomReadingPlan &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.category == this.category &&
          other.daysJson == this.daysJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CustomReadingPlansCompanion extends UpdateCompanion<CustomReadingPlan> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> description;
  final Value<String> category;
  final Value<String> daysJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CustomReadingPlansCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.daysJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomReadingPlansCompanion.insert({
    required String id,
    required String title,
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    required String daysJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       daysJson = Value(daysJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CustomReadingPlan> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? category,
    Expression<String>? daysJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (daysJson != null) 'days_json': daysJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomReadingPlansCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? description,
    Value<String>? category,
    Value<String>? daysJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CustomReadingPlansCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      daysJson: daysJson ?? this.daysJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (daysJson.present) {
      map['days_json'] = Variable<String>(daysJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomReadingPlansCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('daysJson: $daysJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingPlanEnrollmentsTable extends ReadingPlanEnrollments
    with TableInfo<$ReadingPlanEnrollmentsTable, ReadingPlanEnrollment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingPlanEnrollmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastCompletedAtMeta = const VerificationMeta(
    'lastCompletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastCompletedAt =
      GeneratedColumn<DateTime>(
        'last_completed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    isActive,
    startedAt,
    lastCompletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_plan_enrollments';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingPlanEnrollment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('last_completed_at')) {
      context.handle(
        _lastCompletedAtMeta,
        lastCompletedAt.isAcceptableOrUnknown(
          data['last_completed_at']!,
          _lastCompletedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingPlanEnrollment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingPlanEnrollment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      lastCompletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_completed_at'],
      ),
    );
  }

  @override
  $ReadingPlanEnrollmentsTable createAlias(String alias) {
    return $ReadingPlanEnrollmentsTable(attachedDatabase, alias);
  }
}

class ReadingPlanEnrollment extends DataClass
    implements Insertable<ReadingPlanEnrollment> {
  final String id;
  final String planId;
  final bool isActive;
  final DateTime startedAt;
  final DateTime? lastCompletedAt;
  const ReadingPlanEnrollment({
    required this.id,
    required this.planId,
    required this.isActive,
    required this.startedAt,
    this.lastCompletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['is_active'] = Variable<bool>(isActive);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || lastCompletedAt != null) {
      map['last_completed_at'] = Variable<DateTime>(lastCompletedAt);
    }
    return map;
  }

  ReadingPlanEnrollmentsCompanion toCompanion(bool nullToAbsent) {
    return ReadingPlanEnrollmentsCompanion(
      id: Value(id),
      planId: Value(planId),
      isActive: Value(isActive),
      startedAt: Value(startedAt),
      lastCompletedAt: lastCompletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCompletedAt),
    );
  }

  factory ReadingPlanEnrollment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingPlanEnrollment(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      lastCompletedAt: serializer.fromJson<DateTime?>(json['lastCompletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'isActive': serializer.toJson<bool>(isActive),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'lastCompletedAt': serializer.toJson<DateTime?>(lastCompletedAt),
    };
  }

  ReadingPlanEnrollment copyWith({
    String? id,
    String? planId,
    bool? isActive,
    DateTime? startedAt,
    Value<DateTime?> lastCompletedAt = const Value.absent(),
  }) => ReadingPlanEnrollment(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    isActive: isActive ?? this.isActive,
    startedAt: startedAt ?? this.startedAt,
    lastCompletedAt: lastCompletedAt.present
        ? lastCompletedAt.value
        : this.lastCompletedAt,
  );
  ReadingPlanEnrollment copyWithCompanion(
    ReadingPlanEnrollmentsCompanion data,
  ) {
    return ReadingPlanEnrollment(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      lastCompletedAt: data.lastCompletedAt.present
          ? data.lastCompletedAt.value
          : this.lastCompletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPlanEnrollment(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('isActive: $isActive, ')
          ..write('startedAt: $startedAt, ')
          ..write('lastCompletedAt: $lastCompletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, planId, isActive, startedAt, lastCompletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingPlanEnrollment &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.isActive == this.isActive &&
          other.startedAt == this.startedAt &&
          other.lastCompletedAt == this.lastCompletedAt);
}

class ReadingPlanEnrollmentsCompanion
    extends UpdateCompanion<ReadingPlanEnrollment> {
  final Value<String> id;
  final Value<String> planId;
  final Value<bool> isActive;
  final Value<DateTime> startedAt;
  final Value<DateTime?> lastCompletedAt;
  final Value<int> rowid;
  const ReadingPlanEnrollmentsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.lastCompletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingPlanEnrollmentsCompanion.insert({
    required String id,
    required String planId,
    this.isActive = const Value.absent(),
    required DateTime startedAt,
    this.lastCompletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       startedAt = Value(startedAt);
  static Insertable<ReadingPlanEnrollment> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<bool>? isActive,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? lastCompletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (isActive != null) 'is_active': isActive,
      if (startedAt != null) 'started_at': startedAt,
      if (lastCompletedAt != null) 'last_completed_at': lastCompletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingPlanEnrollmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<bool>? isActive,
    Value<DateTime>? startedAt,
    Value<DateTime?>? lastCompletedAt,
    Value<int>? rowid,
  }) {
    return ReadingPlanEnrollmentsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      isActive: isActive ?? this.isActive,
      startedAt: startedAt ?? this.startedAt,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (lastCompletedAt.present) {
      map['last_completed_at'] = Variable<DateTime>(lastCompletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPlanEnrollmentsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('isActive: $isActive, ')
          ..write('startedAt: $startedAt, ')
          ..write('lastCompletedAt: $lastCompletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingPlanDayCompletionsTable extends ReadingPlanDayCompletions
    with TableInfo<$ReadingPlanDayCompletionsTable, ReadingPlanDayCompletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingPlanDayCompletionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enrollmentIdMeta = const VerificationMeta(
    'enrollmentId',
  );
  @override
  late final GeneratedColumn<String> enrollmentId = GeneratedColumn<String>(
    'enrollment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayNumberMeta = const VerificationMeta(
    'dayNumber',
  );
  @override
  late final GeneratedColumn<int> dayNumber = GeneratedColumn<int>(
    'day_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    enrollmentId,
    dayNumber,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_plan_day_completions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingPlanDayCompletion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('enrollment_id')) {
      context.handle(
        _enrollmentIdMeta,
        enrollmentId.isAcceptableOrUnknown(
          data['enrollment_id']!,
          _enrollmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enrollmentIdMeta);
    }
    if (data.containsKey('day_number')) {
      context.handle(
        _dayNumberMeta,
        dayNumber.isAcceptableOrUnknown(data['day_number']!, _dayNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_dayNumberMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingPlanDayCompletion map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingPlanDayCompletion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      enrollmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enrollment_id'],
      )!,
      dayNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_number'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      )!,
    );
  }

  @override
  $ReadingPlanDayCompletionsTable createAlias(String alias) {
    return $ReadingPlanDayCompletionsTable(attachedDatabase, alias);
  }
}

class ReadingPlanDayCompletion extends DataClass
    implements Insertable<ReadingPlanDayCompletion> {
  final String id;
  final String enrollmentId;
  final int dayNumber;
  final DateTime completedAt;
  const ReadingPlanDayCompletion({
    required this.id,
    required this.enrollmentId,
    required this.dayNumber,
    required this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['enrollment_id'] = Variable<String>(enrollmentId);
    map['day_number'] = Variable<int>(dayNumber);
    map['completed_at'] = Variable<DateTime>(completedAt);
    return map;
  }

  ReadingPlanDayCompletionsCompanion toCompanion(bool nullToAbsent) {
    return ReadingPlanDayCompletionsCompanion(
      id: Value(id),
      enrollmentId: Value(enrollmentId),
      dayNumber: Value(dayNumber),
      completedAt: Value(completedAt),
    );
  }

  factory ReadingPlanDayCompletion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingPlanDayCompletion(
      id: serializer.fromJson<String>(json['id']),
      enrollmentId: serializer.fromJson<String>(json['enrollmentId']),
      dayNumber: serializer.fromJson<int>(json['dayNumber']),
      completedAt: serializer.fromJson<DateTime>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'enrollmentId': serializer.toJson<String>(enrollmentId),
      'dayNumber': serializer.toJson<int>(dayNumber),
      'completedAt': serializer.toJson<DateTime>(completedAt),
    };
  }

  ReadingPlanDayCompletion copyWith({
    String? id,
    String? enrollmentId,
    int? dayNumber,
    DateTime? completedAt,
  }) => ReadingPlanDayCompletion(
    id: id ?? this.id,
    enrollmentId: enrollmentId ?? this.enrollmentId,
    dayNumber: dayNumber ?? this.dayNumber,
    completedAt: completedAt ?? this.completedAt,
  );
  ReadingPlanDayCompletion copyWithCompanion(
    ReadingPlanDayCompletionsCompanion data,
  ) {
    return ReadingPlanDayCompletion(
      id: data.id.present ? data.id.value : this.id,
      enrollmentId: data.enrollmentId.present
          ? data.enrollmentId.value
          : this.enrollmentId,
      dayNumber: data.dayNumber.present ? data.dayNumber.value : this.dayNumber,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPlanDayCompletion(')
          ..write('id: $id, ')
          ..write('enrollmentId: $enrollmentId, ')
          ..write('dayNumber: $dayNumber, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, enrollmentId, dayNumber, completedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingPlanDayCompletion &&
          other.id == this.id &&
          other.enrollmentId == this.enrollmentId &&
          other.dayNumber == this.dayNumber &&
          other.completedAt == this.completedAt);
}

class ReadingPlanDayCompletionsCompanion
    extends UpdateCompanion<ReadingPlanDayCompletion> {
  final Value<String> id;
  final Value<String> enrollmentId;
  final Value<int> dayNumber;
  final Value<DateTime> completedAt;
  final Value<int> rowid;
  const ReadingPlanDayCompletionsCompanion({
    this.id = const Value.absent(),
    this.enrollmentId = const Value.absent(),
    this.dayNumber = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingPlanDayCompletionsCompanion.insert({
    required String id,
    required String enrollmentId,
    required int dayNumber,
    required DateTime completedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       enrollmentId = Value(enrollmentId),
       dayNumber = Value(dayNumber),
       completedAt = Value(completedAt);
  static Insertable<ReadingPlanDayCompletion> custom({
    Expression<String>? id,
    Expression<String>? enrollmentId,
    Expression<int>? dayNumber,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (enrollmentId != null) 'enrollment_id': enrollmentId,
      if (dayNumber != null) 'day_number': dayNumber,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingPlanDayCompletionsCompanion copyWith({
    Value<String>? id,
    Value<String>? enrollmentId,
    Value<int>? dayNumber,
    Value<DateTime>? completedAt,
    Value<int>? rowid,
  }) {
    return ReadingPlanDayCompletionsCompanion(
      id: id ?? this.id,
      enrollmentId: enrollmentId ?? this.enrollmentId,
      dayNumber: dayNumber ?? this.dayNumber,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (enrollmentId.present) {
      map['enrollment_id'] = Variable<String>(enrollmentId.value);
    }
    if (dayNumber.present) {
      map['day_number'] = Variable<int>(dayNumber.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPlanDayCompletionsCompanion(')
          ..write('id: $id, ')
          ..write('enrollmentId: $enrollmentId, ')
          ..write('dayNumber: $dayNumber, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $NotesTable notes = $NotesTable(this);
  late final $NoteVerseAnchorsTable noteVerseAnchors = $NoteVerseAnchorsTable(
    this,
  );
  late final $PendingSyncQueueTable pendingSyncQueue = $PendingSyncQueueTable(
    this,
  );
  late final $MockCloudNotesTable mockCloudNotes = $MockCloudNotesTable(this);
  late final $MockSharedPacksTable mockSharedPacks = $MockSharedPacksTable(
    this,
  );
  late final $MockProfilesTable mockProfiles = $MockProfilesTable(this);
  late final $MockFriendshipsTable mockFriendships = $MockFriendshipsTable(
    this,
  );
  late final $MockConversationsTable mockConversations =
      $MockConversationsTable(this);
  late final $MockMessagesTable mockMessages = $MockMessagesTable(this);
  late final $VerseBookmarksTable verseBookmarks = $VerseBookmarksTable(this);
  late final $CustomReadingPlansTable customReadingPlans =
      $CustomReadingPlansTable(this);
  late final $ReadingPlanEnrollmentsTable readingPlanEnrollments =
      $ReadingPlanEnrollmentsTable(this);
  late final $ReadingPlanDayCompletionsTable readingPlanDayCompletions =
      $ReadingPlanDayCompletionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    notes,
    noteVerseAnchors,
    pendingSyncQueue,
    mockCloudNotes,
    mockSharedPacks,
    mockProfiles,
    mockFriendships,
    mockConversations,
    mockMessages,
    verseBookmarks,
    customReadingPlans,
    readingPlanEnrollments,
    readingPlanDayCompletions,
  ];
}

typedef $$NotesTableCreateCompanionBuilder =
    NotesCompanion Function({
      required String id,
      Value<String?> ownerId,
      required String title,
      required String body,
      Value<String> category,
      Value<bool> isPinned,
      Value<bool> isImported,
      Value<String?> sourceCode,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<bool> isDeleted,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $$NotesTableUpdateCompanionBuilder =
    NotesCompanion Function({
      Value<String> id,
      Value<String?> ownerId,
      Value<String> title,
      Value<String> body,
      Value<String> category,
      Value<bool> isPinned,
      Value<bool> isImported,
      Value<String?> sourceCode,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<bool> isDeleted,
      Value<String> syncStatus,
      Value<int> rowid,
    });

class $$NotesTableFilterComposer extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isImported => $composableBuilder(
    column: $table.isImported,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceCode => $composableBuilder(
    column: $table.sourceCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotesTableOrderingComposer
    extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isImported => $composableBuilder(
    column: $table.isImported,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceCode => $composableBuilder(
    column: $table.sourceCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotesTable> {
  $$NotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<bool> get isImported => $composableBuilder(
    column: $table.isImported,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceCode => $composableBuilder(
    column: $table.sourceCode,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$NotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotesTable,
          Note,
          $$NotesTableFilterComposer,
          $$NotesTableOrderingComposer,
          $$NotesTableAnnotationComposer,
          $$NotesTableCreateCompanionBuilder,
          $$NotesTableUpdateCompanionBuilder,
          (Note, BaseReferences<_$AppDatabase, $NotesTable, Note>),
          Note,
          PrefetchHooks Function()
        > {
  $$NotesTableTableManager(_$AppDatabase db, $NotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isImported = const Value.absent(),
                Value<String?> sourceCode = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotesCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                body: body,
                category: category,
                isPinned: isPinned,
                isImported: isImported,
                sourceCode: sourceCode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> ownerId = const Value.absent(),
                required String title,
                required String body,
                Value<String> category = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isImported = const Value.absent(),
                Value<String?> sourceCode = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<bool> isDeleted = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotesCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                body: body,
                category: category,
                isPinned: isPinned,
                isImported: isImported,
                sourceCode: sourceCode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotesTable,
      Note,
      $$NotesTableFilterComposer,
      $$NotesTableOrderingComposer,
      $$NotesTableAnnotationComposer,
      $$NotesTableCreateCompanionBuilder,
      $$NotesTableUpdateCompanionBuilder,
      (Note, BaseReferences<_$AppDatabase, $NotesTable, Note>),
      Note,
      PrefetchHooks Function()
    >;
typedef $$NoteVerseAnchorsTableCreateCompanionBuilder =
    NoteVerseAnchorsCompanion Function({
      required String id,
      required String noteId,
      required int bookId,
      required String bookName,
      required int chapter,
      required int verseStart,
      Value<int?> verseEnd,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$NoteVerseAnchorsTableUpdateCompanionBuilder =
    NoteVerseAnchorsCompanion Function({
      Value<String> id,
      Value<String> noteId,
      Value<int> bookId,
      Value<String> bookName,
      Value<int> chapter,
      Value<int> verseStart,
      Value<int?> verseEnd,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$NoteVerseAnchorsTableFilterComposer
    extends Composer<_$AppDatabase, $NoteVerseAnchorsTable> {
  $$NoteVerseAnchorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NoteVerseAnchorsTableOrderingComposer
    extends Composer<_$AppDatabase, $NoteVerseAnchorsTable> {
  $$NoteVerseAnchorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NoteVerseAnchorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NoteVerseAnchorsTable> {
  $$NoteVerseAnchorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteId =>
      $composableBuilder(column: $table.noteId, builder: (column) => column);

  GeneratedColumn<int> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get bookName =>
      $composableBuilder(column: $table.bookName, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get verseEnd =>
      $composableBuilder(column: $table.verseEnd, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$NoteVerseAnchorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NoteVerseAnchorsTable,
          NoteVerseAnchor,
          $$NoteVerseAnchorsTableFilterComposer,
          $$NoteVerseAnchorsTableOrderingComposer,
          $$NoteVerseAnchorsTableAnnotationComposer,
          $$NoteVerseAnchorsTableCreateCompanionBuilder,
          $$NoteVerseAnchorsTableUpdateCompanionBuilder,
          (
            NoteVerseAnchor,
            BaseReferences<
              _$AppDatabase,
              $NoteVerseAnchorsTable,
              NoteVerseAnchor
            >,
          ),
          NoteVerseAnchor,
          PrefetchHooks Function()
        > {
  $$NoteVerseAnchorsTableTableManager(
    _$AppDatabase db,
    $NoteVerseAnchorsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NoteVerseAnchorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NoteVerseAnchorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NoteVerseAnchorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> noteId = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<String> bookName = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<int> verseStart = const Value.absent(),
                Value<int?> verseEnd = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NoteVerseAnchorsCompanion(
                id: id,
                noteId: noteId,
                bookId: bookId,
                bookName: bookName,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String noteId,
                required int bookId,
                required String bookName,
                required int chapter,
                required int verseStart,
                Value<int?> verseEnd = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NoteVerseAnchorsCompanion.insert(
                id: id,
                noteId: noteId,
                bookId: bookId,
                bookName: bookName,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NoteVerseAnchorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NoteVerseAnchorsTable,
      NoteVerseAnchor,
      $$NoteVerseAnchorsTableFilterComposer,
      $$NoteVerseAnchorsTableOrderingComposer,
      $$NoteVerseAnchorsTableAnnotationComposer,
      $$NoteVerseAnchorsTableCreateCompanionBuilder,
      $$NoteVerseAnchorsTableUpdateCompanionBuilder,
      (
        NoteVerseAnchor,
        BaseReferences<_$AppDatabase, $NoteVerseAnchorsTable, NoteVerseAnchor>,
      ),
      NoteVerseAnchor,
      PrefetchHooks Function()
    >;
typedef $$PendingSyncQueueTableCreateCompanionBuilder =
    PendingSyncQueueCompanion Function({
      required String id,
      required String entityType,
      required String entityId,
      required String operation,
      required DateTime queuedAt,
      Value<int> rowid,
    });
typedef $$PendingSyncQueueTableUpdateCompanionBuilder =
    PendingSyncQueueCompanion Function({
      Value<String> id,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> operation,
      Value<DateTime> queuedAt,
      Value<int> rowid,
    });

class $$PendingSyncQueueTableFilterComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingSyncQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingSyncQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<DateTime> get queuedAt =>
      $composableBuilder(column: $table.queuedAt, builder: (column) => column);
}

class $$PendingSyncQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingSyncQueueTable,
          PendingSyncQueueData,
          $$PendingSyncQueueTableFilterComposer,
          $$PendingSyncQueueTableOrderingComposer,
          $$PendingSyncQueueTableAnnotationComposer,
          $$PendingSyncQueueTableCreateCompanionBuilder,
          $$PendingSyncQueueTableUpdateCompanionBuilder,
          (
            PendingSyncQueueData,
            BaseReferences<
              _$AppDatabase,
              $PendingSyncQueueTable,
              PendingSyncQueueData
            >,
          ),
          PendingSyncQueueData,
          PrefetchHooks Function()
        > {
  $$PendingSyncQueueTableTableManager(
    _$AppDatabase db,
    $PendingSyncQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingSyncQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingSyncQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingSyncQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<DateTime> queuedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingSyncQueueCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                queuedAt: queuedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entityType,
                required String entityId,
                required String operation,
                required DateTime queuedAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingSyncQueueCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                queuedAt: queuedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingSyncQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingSyncQueueTable,
      PendingSyncQueueData,
      $$PendingSyncQueueTableFilterComposer,
      $$PendingSyncQueueTableOrderingComposer,
      $$PendingSyncQueueTableAnnotationComposer,
      $$PendingSyncQueueTableCreateCompanionBuilder,
      $$PendingSyncQueueTableUpdateCompanionBuilder,
      (
        PendingSyncQueueData,
        BaseReferences<
          _$AppDatabase,
          $PendingSyncQueueTable,
          PendingSyncQueueData
        >,
      ),
      PendingSyncQueueData,
      PrefetchHooks Function()
    >;
typedef $$MockCloudNotesTableCreateCompanionBuilder =
    MockCloudNotesCompanion Function({
      required String id,
      required String ownerId,
      required String title,
      required String body,
      required String category,
      Value<bool> isPinned,
      required String anchorsJson,
      required DateTime updatedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$MockCloudNotesTableUpdateCompanionBuilder =
    MockCloudNotesCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String> title,
      Value<String> body,
      Value<String> category,
      Value<bool> isPinned,
      Value<String> anchorsJson,
      Value<DateTime> updatedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

class $$MockCloudNotesTableFilterComposer
    extends Composer<_$AppDatabase, $MockCloudNotesTable> {
  $$MockCloudNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorsJson => $composableBuilder(
    column: $table.anchorsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockCloudNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $MockCloudNotesTable> {
  $$MockCloudNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorsJson => $composableBuilder(
    column: $table.anchorsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockCloudNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockCloudNotesTable> {
  $$MockCloudNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<String> get anchorsJson => $composableBuilder(
    column: $table.anchorsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);
}

class $$MockCloudNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockCloudNotesTable,
          MockCloudNote,
          $$MockCloudNotesTableFilterComposer,
          $$MockCloudNotesTableOrderingComposer,
          $$MockCloudNotesTableAnnotationComposer,
          $$MockCloudNotesTableCreateCompanionBuilder,
          $$MockCloudNotesTableUpdateCompanionBuilder,
          (
            MockCloudNote,
            BaseReferences<_$AppDatabase, $MockCloudNotesTable, MockCloudNote>,
          ),
          MockCloudNote,
          PrefetchHooks Function()
        > {
  $$MockCloudNotesTableTableManager(
    _$AppDatabase db,
    $MockCloudNotesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockCloudNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockCloudNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockCloudNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<String> anchorsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockCloudNotesCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                body: body,
                category: category,
                isPinned: isPinned,
                anchorsJson: anchorsJson,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                required String body,
                required String category,
                Value<bool> isPinned = const Value.absent(),
                required String anchorsJson,
                required DateTime updatedAt,
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockCloudNotesCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                body: body,
                category: category,
                isPinned: isPinned,
                anchorsJson: anchorsJson,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockCloudNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockCloudNotesTable,
      MockCloudNote,
      $$MockCloudNotesTableFilterComposer,
      $$MockCloudNotesTableOrderingComposer,
      $$MockCloudNotesTableAnnotationComposer,
      $$MockCloudNotesTableCreateCompanionBuilder,
      $$MockCloudNotesTableUpdateCompanionBuilder,
      (
        MockCloudNote,
        BaseReferences<_$AppDatabase, $MockCloudNotesTable, MockCloudNote>,
      ),
      MockCloudNote,
      PrefetchHooks Function()
    >;
typedef $$MockSharedPacksTableCreateCompanionBuilder =
    MockSharedPacksCompanion Function({
      required String code,
      required String ownerId,
      required String title,
      Value<bool> isPublic,
      required String payloadJson,
      required int noteCount,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MockSharedPacksTableUpdateCompanionBuilder =
    MockSharedPacksCompanion Function({
      Value<String> code,
      Value<String> ownerId,
      Value<String> title,
      Value<bool> isPublic,
      Value<String> payloadJson,
      Value<int> noteCount,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$MockSharedPacksTableFilterComposer
    extends Composer<_$AppDatabase, $MockSharedPacksTable> {
  $$MockSharedPacksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPublic => $composableBuilder(
    column: $table.isPublic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get noteCount => $composableBuilder(
    column: $table.noteCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockSharedPacksTableOrderingComposer
    extends Composer<_$AppDatabase, $MockSharedPacksTable> {
  $$MockSharedPacksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPublic => $composableBuilder(
    column: $table.isPublic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get noteCount => $composableBuilder(
    column: $table.noteCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockSharedPacksTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockSharedPacksTable> {
  $$MockSharedPacksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<bool> get isPublic =>
      $composableBuilder(column: $table.isPublic, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get noteCount =>
      $composableBuilder(column: $table.noteCount, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MockSharedPacksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockSharedPacksTable,
          MockSharedPack,
          $$MockSharedPacksTableFilterComposer,
          $$MockSharedPacksTableOrderingComposer,
          $$MockSharedPacksTableAnnotationComposer,
          $$MockSharedPacksTableCreateCompanionBuilder,
          $$MockSharedPacksTableUpdateCompanionBuilder,
          (
            MockSharedPack,
            BaseReferences<
              _$AppDatabase,
              $MockSharedPacksTable,
              MockSharedPack
            >,
          ),
          MockSharedPack,
          PrefetchHooks Function()
        > {
  $$MockSharedPacksTableTableManager(
    _$AppDatabase db,
    $MockSharedPacksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockSharedPacksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockSharedPacksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockSharedPacksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> code = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<bool> isPublic = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> noteCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockSharedPacksCompanion(
                code: code,
                ownerId: ownerId,
                title: title,
                isPublic: isPublic,
                payloadJson: payloadJson,
                noteCount: noteCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String code,
                required String ownerId,
                required String title,
                Value<bool> isPublic = const Value.absent(),
                required String payloadJson,
                required int noteCount,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MockSharedPacksCompanion.insert(
                code: code,
                ownerId: ownerId,
                title: title,
                isPublic: isPublic,
                payloadJson: payloadJson,
                noteCount: noteCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockSharedPacksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockSharedPacksTable,
      MockSharedPack,
      $$MockSharedPacksTableFilterComposer,
      $$MockSharedPacksTableOrderingComposer,
      $$MockSharedPacksTableAnnotationComposer,
      $$MockSharedPacksTableCreateCompanionBuilder,
      $$MockSharedPacksTableUpdateCompanionBuilder,
      (
        MockSharedPack,
        BaseReferences<_$AppDatabase, $MockSharedPacksTable, MockSharedPack>,
      ),
      MockSharedPack,
      PrefetchHooks Function()
    >;
typedef $$MockProfilesTableCreateCompanionBuilder =
    MockProfilesCompanion Function({
      required String userId,
      required String displayName,
      Value<String> bio,
      Value<String?> email,
      Value<String?> phone,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MockProfilesTableUpdateCompanionBuilder =
    MockProfilesCompanion Function({
      Value<String> userId,
      Value<String> displayName,
      Value<String> bio,
      Value<String?> email,
      Value<String?> phone,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MockProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $MockProfilesTable> {
  $$MockProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $MockProfilesTable> {
  $$MockProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockProfilesTable> {
  $$MockProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MockProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockProfilesTable,
          MockProfile,
          $$MockProfilesTableFilterComposer,
          $$MockProfilesTableOrderingComposer,
          $$MockProfilesTableAnnotationComposer,
          $$MockProfilesTableCreateCompanionBuilder,
          $$MockProfilesTableUpdateCompanionBuilder,
          (
            MockProfile,
            BaseReferences<_$AppDatabase, $MockProfilesTable, MockProfile>,
          ),
          MockProfile,
          PrefetchHooks Function()
        > {
  $$MockProfilesTableTableManager(_$AppDatabase db, $MockProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> bio = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockProfilesCompanion(
                userId: userId,
                displayName: displayName,
                bio: bio,
                email: email,
                phone: phone,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String displayName,
                Value<String> bio = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MockProfilesCompanion.insert(
                userId: userId,
                displayName: displayName,
                bio: bio,
                email: email,
                phone: phone,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockProfilesTable,
      MockProfile,
      $$MockProfilesTableFilterComposer,
      $$MockProfilesTableOrderingComposer,
      $$MockProfilesTableAnnotationComposer,
      $$MockProfilesTableCreateCompanionBuilder,
      $$MockProfilesTableUpdateCompanionBuilder,
      (
        MockProfile,
        BaseReferences<_$AppDatabase, $MockProfilesTable, MockProfile>,
      ),
      MockProfile,
      PrefetchHooks Function()
    >;
typedef $$MockFriendshipsTableCreateCompanionBuilder =
    MockFriendshipsCompanion Function({
      required String pairId,
      required String requesterId,
      required String addresseeId,
      required String status,
      Value<String?> blockedBy,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MockFriendshipsTableUpdateCompanionBuilder =
    MockFriendshipsCompanion Function({
      Value<String> pairId,
      Value<String> requesterId,
      Value<String> addresseeId,
      Value<String> status,
      Value<String?> blockedBy,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MockFriendshipsTableFilterComposer
    extends Composer<_$AppDatabase, $MockFriendshipsTable> {
  $$MockFriendshipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pairId => $composableBuilder(
    column: $table.pairId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get addresseeId => $composableBuilder(
    column: $table.addresseeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get blockedBy => $composableBuilder(
    column: $table.blockedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockFriendshipsTableOrderingComposer
    extends Composer<_$AppDatabase, $MockFriendshipsTable> {
  $$MockFriendshipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pairId => $composableBuilder(
    column: $table.pairId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get addresseeId => $composableBuilder(
    column: $table.addresseeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get blockedBy => $composableBuilder(
    column: $table.blockedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockFriendshipsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockFriendshipsTable> {
  $$MockFriendshipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pairId =>
      $composableBuilder(column: $table.pairId, builder: (column) => column);

  GeneratedColumn<String> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get addresseeId => $composableBuilder(
    column: $table.addresseeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get blockedBy =>
      $composableBuilder(column: $table.blockedBy, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MockFriendshipsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockFriendshipsTable,
          MockFriendship,
          $$MockFriendshipsTableFilterComposer,
          $$MockFriendshipsTableOrderingComposer,
          $$MockFriendshipsTableAnnotationComposer,
          $$MockFriendshipsTableCreateCompanionBuilder,
          $$MockFriendshipsTableUpdateCompanionBuilder,
          (
            MockFriendship,
            BaseReferences<
              _$AppDatabase,
              $MockFriendshipsTable,
              MockFriendship
            >,
          ),
          MockFriendship,
          PrefetchHooks Function()
        > {
  $$MockFriendshipsTableTableManager(
    _$AppDatabase db,
    $MockFriendshipsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockFriendshipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockFriendshipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockFriendshipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> pairId = const Value.absent(),
                Value<String> requesterId = const Value.absent(),
                Value<String> addresseeId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> blockedBy = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockFriendshipsCompanion(
                pairId: pairId,
                requesterId: requesterId,
                addresseeId: addresseeId,
                status: status,
                blockedBy: blockedBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String pairId,
                required String requesterId,
                required String addresseeId,
                required String status,
                Value<String?> blockedBy = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MockFriendshipsCompanion.insert(
                pairId: pairId,
                requesterId: requesterId,
                addresseeId: addresseeId,
                status: status,
                blockedBy: blockedBy,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockFriendshipsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockFriendshipsTable,
      MockFriendship,
      $$MockFriendshipsTableFilterComposer,
      $$MockFriendshipsTableOrderingComposer,
      $$MockFriendshipsTableAnnotationComposer,
      $$MockFriendshipsTableCreateCompanionBuilder,
      $$MockFriendshipsTableUpdateCompanionBuilder,
      (
        MockFriendship,
        BaseReferences<_$AppDatabase, $MockFriendshipsTable, MockFriendship>,
      ),
      MockFriendship,
      PrefetchHooks Function()
    >;
typedef $$MockConversationsTableCreateCompanionBuilder =
    MockConversationsCompanion Function({
      required String id,
      required String type,
      Value<String?> dmPairId,
      Value<String> title,
      required String createdBy,
      required String memberIdsJson,
      required String memberNamesJson,
      Value<String> lastMessageText,
      Value<String?> lastMessageSenderId,
      Value<String> lastMessageType,
      required DateTime lastMessageAt,
      Value<String> lastReadAtJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MockConversationsTableUpdateCompanionBuilder =
    MockConversationsCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String?> dmPairId,
      Value<String> title,
      Value<String> createdBy,
      Value<String> memberIdsJson,
      Value<String> memberNamesJson,
      Value<String> lastMessageText,
      Value<String?> lastMessageSenderId,
      Value<String> lastMessageType,
      Value<DateTime> lastMessageAt,
      Value<String> lastReadAtJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MockConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $MockConversationsTable> {
  $$MockConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dmPairId => $composableBuilder(
    column: $table.dmPairId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberIdsJson => $composableBuilder(
    column: $table.memberIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberNamesJson => $composableBuilder(
    column: $table.memberNamesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageText => $composableBuilder(
    column: $table.lastMessageText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageSenderId => $composableBuilder(
    column: $table.lastMessageSenderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastReadAtJson => $composableBuilder(
    column: $table.lastReadAtJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $MockConversationsTable> {
  $$MockConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dmPairId => $composableBuilder(
    column: $table.dmPairId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberIdsJson => $composableBuilder(
    column: $table.memberIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberNamesJson => $composableBuilder(
    column: $table.memberNamesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageText => $composableBuilder(
    column: $table.lastMessageText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageSenderId => $composableBuilder(
    column: $table.lastMessageSenderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastReadAtJson => $composableBuilder(
    column: $table.lastReadAtJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockConversationsTable> {
  $$MockConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get dmPairId =>
      $composableBuilder(column: $table.dmPairId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<String> get memberIdsJson => $composableBuilder(
    column: $table.memberIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get memberNamesJson => $composableBuilder(
    column: $table.memberNamesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageText => $composableBuilder(
    column: $table.lastMessageText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageSenderId => $composableBuilder(
    column: $table.lastMessageSenderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastReadAtJson => $composableBuilder(
    column: $table.lastReadAtJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MockConversationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockConversationsTable,
          MockConversation,
          $$MockConversationsTableFilterComposer,
          $$MockConversationsTableOrderingComposer,
          $$MockConversationsTableAnnotationComposer,
          $$MockConversationsTableCreateCompanionBuilder,
          $$MockConversationsTableUpdateCompanionBuilder,
          (
            MockConversation,
            BaseReferences<
              _$AppDatabase,
              $MockConversationsTable,
              MockConversation
            >,
          ),
          MockConversation,
          PrefetchHooks Function()
        > {
  $$MockConversationsTableTableManager(
    _$AppDatabase db,
    $MockConversationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockConversationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> dmPairId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String> memberIdsJson = const Value.absent(),
                Value<String> memberNamesJson = const Value.absent(),
                Value<String> lastMessageText = const Value.absent(),
                Value<String?> lastMessageSenderId = const Value.absent(),
                Value<String> lastMessageType = const Value.absent(),
                Value<DateTime> lastMessageAt = const Value.absent(),
                Value<String> lastReadAtJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockConversationsCompanion(
                id: id,
                type: type,
                dmPairId: dmPairId,
                title: title,
                createdBy: createdBy,
                memberIdsJson: memberIdsJson,
                memberNamesJson: memberNamesJson,
                lastMessageText: lastMessageText,
                lastMessageSenderId: lastMessageSenderId,
                lastMessageType: lastMessageType,
                lastMessageAt: lastMessageAt,
                lastReadAtJson: lastReadAtJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                Value<String?> dmPairId = const Value.absent(),
                Value<String> title = const Value.absent(),
                required String createdBy,
                required String memberIdsJson,
                required String memberNamesJson,
                Value<String> lastMessageText = const Value.absent(),
                Value<String?> lastMessageSenderId = const Value.absent(),
                Value<String> lastMessageType = const Value.absent(),
                required DateTime lastMessageAt,
                Value<String> lastReadAtJson = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MockConversationsCompanion.insert(
                id: id,
                type: type,
                dmPairId: dmPairId,
                title: title,
                createdBy: createdBy,
                memberIdsJson: memberIdsJson,
                memberNamesJson: memberNamesJson,
                lastMessageText: lastMessageText,
                lastMessageSenderId: lastMessageSenderId,
                lastMessageType: lastMessageType,
                lastMessageAt: lastMessageAt,
                lastReadAtJson: lastReadAtJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockConversationsTable,
      MockConversation,
      $$MockConversationsTableFilterComposer,
      $$MockConversationsTableOrderingComposer,
      $$MockConversationsTableAnnotationComposer,
      $$MockConversationsTableCreateCompanionBuilder,
      $$MockConversationsTableUpdateCompanionBuilder,
      (
        MockConversation,
        BaseReferences<
          _$AppDatabase,
          $MockConversationsTable,
          MockConversation
        >,
      ),
      MockConversation,
      PrefetchHooks Function()
    >;
typedef $$MockMessagesTableCreateCompanionBuilder =
    MockMessagesCompanion Function({
      required String id,
      required String conversationId,
      required String senderId,
      required String senderName,
      required String type,
      Value<String> bodyText,
      Value<String?> verseAnchorJson,
      Value<String?> shareCode,
      Value<String?> shareCodeTitle,
      Value<int?> shareCodeNoteCount,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MockMessagesTableUpdateCompanionBuilder =
    MockMessagesCompanion Function({
      Value<String> id,
      Value<String> conversationId,
      Value<String> senderId,
      Value<String> senderName,
      Value<String> type,
      Value<String> bodyText,
      Value<String?> verseAnchorJson,
      Value<String?> shareCode,
      Value<String?> shareCodeTitle,
      Value<int?> shareCodeNoteCount,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$MockMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $MockMessagesTable> {
  $$MockMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verseAnchorJson => $composableBuilder(
    column: $table.verseAnchorJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shareCode => $composableBuilder(
    column: $table.shareCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shareCodeTitle => $composableBuilder(
    column: $table.shareCodeTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shareCodeNoteCount => $composableBuilder(
    column: $table.shareCodeNoteCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MockMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $MockMessagesTable> {
  $$MockMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verseAnchorJson => $composableBuilder(
    column: $table.verseAnchorJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shareCode => $composableBuilder(
    column: $table.shareCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shareCodeTitle => $composableBuilder(
    column: $table.shareCodeTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shareCodeNoteCount => $composableBuilder(
    column: $table.shareCodeNoteCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MockMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MockMessagesTable> {
  $$MockMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get bodyText =>
      $composableBuilder(column: $table.bodyText, builder: (column) => column);

  GeneratedColumn<String> get verseAnchorJson => $composableBuilder(
    column: $table.verseAnchorJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shareCode =>
      $composableBuilder(column: $table.shareCode, builder: (column) => column);

  GeneratedColumn<String> get shareCodeTitle => $composableBuilder(
    column: $table.shareCodeTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get shareCodeNoteCount => $composableBuilder(
    column: $table.shareCodeNoteCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MockMessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MockMessagesTable,
          MockMessage,
          $$MockMessagesTableFilterComposer,
          $$MockMessagesTableOrderingComposer,
          $$MockMessagesTableAnnotationComposer,
          $$MockMessagesTableCreateCompanionBuilder,
          $$MockMessagesTableUpdateCompanionBuilder,
          (
            MockMessage,
            BaseReferences<_$AppDatabase, $MockMessagesTable, MockMessage>,
          ),
          MockMessage,
          PrefetchHooks Function()
        > {
  $$MockMessagesTableTableManager(_$AppDatabase db, $MockMessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MockMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MockMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MockMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> senderId = const Value.absent(),
                Value<String> senderName = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> bodyText = const Value.absent(),
                Value<String?> verseAnchorJson = const Value.absent(),
                Value<String?> shareCode = const Value.absent(),
                Value<String?> shareCodeTitle = const Value.absent(),
                Value<int?> shareCodeNoteCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MockMessagesCompanion(
                id: id,
                conversationId: conversationId,
                senderId: senderId,
                senderName: senderName,
                type: type,
                bodyText: bodyText,
                verseAnchorJson: verseAnchorJson,
                shareCode: shareCode,
                shareCodeTitle: shareCodeTitle,
                shareCodeNoteCount: shareCodeNoteCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String conversationId,
                required String senderId,
                required String senderName,
                required String type,
                Value<String> bodyText = const Value.absent(),
                Value<String?> verseAnchorJson = const Value.absent(),
                Value<String?> shareCode = const Value.absent(),
                Value<String?> shareCodeTitle = const Value.absent(),
                Value<int?> shareCodeNoteCount = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MockMessagesCompanion.insert(
                id: id,
                conversationId: conversationId,
                senderId: senderId,
                senderName: senderName,
                type: type,
                bodyText: bodyText,
                verseAnchorJson: verseAnchorJson,
                shareCode: shareCode,
                shareCodeTitle: shareCodeTitle,
                shareCodeNoteCount: shareCodeNoteCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MockMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MockMessagesTable,
      MockMessage,
      $$MockMessagesTableFilterComposer,
      $$MockMessagesTableOrderingComposer,
      $$MockMessagesTableAnnotationComposer,
      $$MockMessagesTableCreateCompanionBuilder,
      $$MockMessagesTableUpdateCompanionBuilder,
      (
        MockMessage,
        BaseReferences<_$AppDatabase, $MockMessagesTable, MockMessage>,
      ),
      MockMessage,
      PrefetchHooks Function()
    >;
typedef $$VerseBookmarksTableCreateCompanionBuilder =
    VerseBookmarksCompanion Function({
      required String id,
      required int bookId,
      required String bookName,
      required int chapter,
      required int verseStart,
      Value<int?> verseEnd,
      Value<String?> noteId,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$VerseBookmarksTableUpdateCompanionBuilder =
    VerseBookmarksCompanion Function({
      Value<String> id,
      Value<int> bookId,
      Value<String> bookName,
      Value<int> chapter,
      Value<int> verseStart,
      Value<int?> verseEnd,
      Value<String?> noteId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$VerseBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $VerseBookmarksTable> {
  $$VerseBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VerseBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $VerseBookmarksTable> {
  $$VerseBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookName => $composableBuilder(
    column: $table.bookName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapter => $composableBuilder(
    column: $table.chapter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseEnd => $composableBuilder(
    column: $table.verseEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteId => $composableBuilder(
    column: $table.noteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VerseBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $VerseBookmarksTable> {
  $$VerseBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get bookName =>
      $composableBuilder(column: $table.bookName, builder: (column) => column);

  GeneratedColumn<int> get chapter =>
      $composableBuilder(column: $table.chapter, builder: (column) => column);

  GeneratedColumn<int> get verseStart => $composableBuilder(
    column: $table.verseStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get verseEnd =>
      $composableBuilder(column: $table.verseEnd, builder: (column) => column);

  GeneratedColumn<String> get noteId =>
      $composableBuilder(column: $table.noteId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$VerseBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VerseBookmarksTable,
          VerseBookmark,
          $$VerseBookmarksTableFilterComposer,
          $$VerseBookmarksTableOrderingComposer,
          $$VerseBookmarksTableAnnotationComposer,
          $$VerseBookmarksTableCreateCompanionBuilder,
          $$VerseBookmarksTableUpdateCompanionBuilder,
          (
            VerseBookmark,
            BaseReferences<_$AppDatabase, $VerseBookmarksTable, VerseBookmark>,
          ),
          VerseBookmark,
          PrefetchHooks Function()
        > {
  $$VerseBookmarksTableTableManager(
    _$AppDatabase db,
    $VerseBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VerseBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VerseBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VerseBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<String> bookName = const Value.absent(),
                Value<int> chapter = const Value.absent(),
                Value<int> verseStart = const Value.absent(),
                Value<int?> verseEnd = const Value.absent(),
                Value<String?> noteId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VerseBookmarksCompanion(
                id: id,
                bookId: bookId,
                bookName: bookName,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                noteId: noteId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int bookId,
                required String bookName,
                required int chapter,
                required int verseStart,
                Value<int?> verseEnd = const Value.absent(),
                Value<String?> noteId = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => VerseBookmarksCompanion.insert(
                id: id,
                bookId: bookId,
                bookName: bookName,
                chapter: chapter,
                verseStart: verseStart,
                verseEnd: verseEnd,
                noteId: noteId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VerseBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VerseBookmarksTable,
      VerseBookmark,
      $$VerseBookmarksTableFilterComposer,
      $$VerseBookmarksTableOrderingComposer,
      $$VerseBookmarksTableAnnotationComposer,
      $$VerseBookmarksTableCreateCompanionBuilder,
      $$VerseBookmarksTableUpdateCompanionBuilder,
      (
        VerseBookmark,
        BaseReferences<_$AppDatabase, $VerseBookmarksTable, VerseBookmark>,
      ),
      VerseBookmark,
      PrefetchHooks Function()
    >;
typedef $$CustomReadingPlansTableCreateCompanionBuilder =
    CustomReadingPlansCompanion Function({
      required String id,
      required String title,
      Value<String> description,
      Value<String> category,
      required String daysJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CustomReadingPlansTableUpdateCompanionBuilder =
    CustomReadingPlansCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> description,
      Value<String> category,
      Value<String> daysJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CustomReadingPlansTableFilterComposer
    extends Composer<_$AppDatabase, $CustomReadingPlansTable> {
  $$CustomReadingPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get daysJson => $composableBuilder(
    column: $table.daysJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomReadingPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomReadingPlansTable> {
  $$CustomReadingPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get daysJson => $composableBuilder(
    column: $table.daysJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomReadingPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomReadingPlansTable> {
  $$CustomReadingPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get daysJson =>
      $composableBuilder(column: $table.daysJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CustomReadingPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomReadingPlansTable,
          CustomReadingPlan,
          $$CustomReadingPlansTableFilterComposer,
          $$CustomReadingPlansTableOrderingComposer,
          $$CustomReadingPlansTableAnnotationComposer,
          $$CustomReadingPlansTableCreateCompanionBuilder,
          $$CustomReadingPlansTableUpdateCompanionBuilder,
          (
            CustomReadingPlan,
            BaseReferences<
              _$AppDatabase,
              $CustomReadingPlansTable,
              CustomReadingPlan
            >,
          ),
          CustomReadingPlan,
          PrefetchHooks Function()
        > {
  $$CustomReadingPlansTableTableManager(
    _$AppDatabase db,
    $CustomReadingPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomReadingPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomReadingPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomReadingPlansTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> daysJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomReadingPlansCompanion(
                id: id,
                title: title,
                description: description,
                category: category,
                daysJson: daysJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                required String daysJson,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomReadingPlansCompanion.insert(
                id: id,
                title: title,
                description: description,
                category: category,
                daysJson: daysJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomReadingPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomReadingPlansTable,
      CustomReadingPlan,
      $$CustomReadingPlansTableFilterComposer,
      $$CustomReadingPlansTableOrderingComposer,
      $$CustomReadingPlansTableAnnotationComposer,
      $$CustomReadingPlansTableCreateCompanionBuilder,
      $$CustomReadingPlansTableUpdateCompanionBuilder,
      (
        CustomReadingPlan,
        BaseReferences<
          _$AppDatabase,
          $CustomReadingPlansTable,
          CustomReadingPlan
        >,
      ),
      CustomReadingPlan,
      PrefetchHooks Function()
    >;
typedef $$ReadingPlanEnrollmentsTableCreateCompanionBuilder =
    ReadingPlanEnrollmentsCompanion Function({
      required String id,
      required String planId,
      Value<bool> isActive,
      required DateTime startedAt,
      Value<DateTime?> lastCompletedAt,
      Value<int> rowid,
    });
typedef $$ReadingPlanEnrollmentsTableUpdateCompanionBuilder =
    ReadingPlanEnrollmentsCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<bool> isActive,
      Value<DateTime> startedAt,
      Value<DateTime?> lastCompletedAt,
      Value<int> rowid,
    });

class $$ReadingPlanEnrollmentsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingPlanEnrollmentsTable> {
  $$ReadingPlanEnrollmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingPlanEnrollmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingPlanEnrollmentsTable> {
  $$ReadingPlanEnrollmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingPlanEnrollmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingPlanEnrollmentsTable> {
  $$ReadingPlanEnrollmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => column,
  );
}

class $$ReadingPlanEnrollmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingPlanEnrollmentsTable,
          ReadingPlanEnrollment,
          $$ReadingPlanEnrollmentsTableFilterComposer,
          $$ReadingPlanEnrollmentsTableOrderingComposer,
          $$ReadingPlanEnrollmentsTableAnnotationComposer,
          $$ReadingPlanEnrollmentsTableCreateCompanionBuilder,
          $$ReadingPlanEnrollmentsTableUpdateCompanionBuilder,
          (
            ReadingPlanEnrollment,
            BaseReferences<
              _$AppDatabase,
              $ReadingPlanEnrollmentsTable,
              ReadingPlanEnrollment
            >,
          ),
          ReadingPlanEnrollment,
          PrefetchHooks Function()
        > {
  $$ReadingPlanEnrollmentsTableTableManager(
    _$AppDatabase db,
    $ReadingPlanEnrollmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingPlanEnrollmentsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ReadingPlanEnrollmentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReadingPlanEnrollmentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> lastCompletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPlanEnrollmentsCompanion(
                id: id,
                planId: planId,
                isActive: isActive,
                startedAt: startedAt,
                lastCompletedAt: lastCompletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                Value<bool> isActive = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> lastCompletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPlanEnrollmentsCompanion.insert(
                id: id,
                planId: planId,
                isActive: isActive,
                startedAt: startedAt,
                lastCompletedAt: lastCompletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingPlanEnrollmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingPlanEnrollmentsTable,
      ReadingPlanEnrollment,
      $$ReadingPlanEnrollmentsTableFilterComposer,
      $$ReadingPlanEnrollmentsTableOrderingComposer,
      $$ReadingPlanEnrollmentsTableAnnotationComposer,
      $$ReadingPlanEnrollmentsTableCreateCompanionBuilder,
      $$ReadingPlanEnrollmentsTableUpdateCompanionBuilder,
      (
        ReadingPlanEnrollment,
        BaseReferences<
          _$AppDatabase,
          $ReadingPlanEnrollmentsTable,
          ReadingPlanEnrollment
        >,
      ),
      ReadingPlanEnrollment,
      PrefetchHooks Function()
    >;
typedef $$ReadingPlanDayCompletionsTableCreateCompanionBuilder =
    ReadingPlanDayCompletionsCompanion Function({
      required String id,
      required String enrollmentId,
      required int dayNumber,
      required DateTime completedAt,
      Value<int> rowid,
    });
typedef $$ReadingPlanDayCompletionsTableUpdateCompanionBuilder =
    ReadingPlanDayCompletionsCompanion Function({
      Value<String> id,
      Value<String> enrollmentId,
      Value<int> dayNumber,
      Value<DateTime> completedAt,
      Value<int> rowid,
    });

class $$ReadingPlanDayCompletionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingPlanDayCompletionsTable> {
  $$ReadingPlanDayCompletionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enrollmentId => $composableBuilder(
    column: $table.enrollmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayNumber => $composableBuilder(
    column: $table.dayNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingPlanDayCompletionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingPlanDayCompletionsTable> {
  $$ReadingPlanDayCompletionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enrollmentId => $composableBuilder(
    column: $table.enrollmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayNumber => $composableBuilder(
    column: $table.dayNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingPlanDayCompletionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingPlanDayCompletionsTable> {
  $$ReadingPlanDayCompletionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get enrollmentId => $composableBuilder(
    column: $table.enrollmentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dayNumber =>
      $composableBuilder(column: $table.dayNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $$ReadingPlanDayCompletionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingPlanDayCompletionsTable,
          ReadingPlanDayCompletion,
          $$ReadingPlanDayCompletionsTableFilterComposer,
          $$ReadingPlanDayCompletionsTableOrderingComposer,
          $$ReadingPlanDayCompletionsTableAnnotationComposer,
          $$ReadingPlanDayCompletionsTableCreateCompanionBuilder,
          $$ReadingPlanDayCompletionsTableUpdateCompanionBuilder,
          (
            ReadingPlanDayCompletion,
            BaseReferences<
              _$AppDatabase,
              $ReadingPlanDayCompletionsTable,
              ReadingPlanDayCompletion
            >,
          ),
          ReadingPlanDayCompletion,
          PrefetchHooks Function()
        > {
  $$ReadingPlanDayCompletionsTableTableManager(
    _$AppDatabase db,
    $ReadingPlanDayCompletionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingPlanDayCompletionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ReadingPlanDayCompletionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ReadingPlanDayCompletionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> enrollmentId = const Value.absent(),
                Value<int> dayNumber = const Value.absent(),
                Value<DateTime> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPlanDayCompletionsCompanion(
                id: id,
                enrollmentId: enrollmentId,
                dayNumber: dayNumber,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String enrollmentId,
                required int dayNumber,
                required DateTime completedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReadingPlanDayCompletionsCompanion.insert(
                id: id,
                enrollmentId: enrollmentId,
                dayNumber: dayNumber,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingPlanDayCompletionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingPlanDayCompletionsTable,
      ReadingPlanDayCompletion,
      $$ReadingPlanDayCompletionsTableFilterComposer,
      $$ReadingPlanDayCompletionsTableOrderingComposer,
      $$ReadingPlanDayCompletionsTableAnnotationComposer,
      $$ReadingPlanDayCompletionsTableCreateCompanionBuilder,
      $$ReadingPlanDayCompletionsTableUpdateCompanionBuilder,
      (
        ReadingPlanDayCompletion,
        BaseReferences<
          _$AppDatabase,
          $ReadingPlanDayCompletionsTable,
          ReadingPlanDayCompletion
        >,
      ),
      ReadingPlanDayCompletion,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$NotesTableTableManager get notes =>
      $$NotesTableTableManager(_db, _db.notes);
  $$NoteVerseAnchorsTableTableManager get noteVerseAnchors =>
      $$NoteVerseAnchorsTableTableManager(_db, _db.noteVerseAnchors);
  $$PendingSyncQueueTableTableManager get pendingSyncQueue =>
      $$PendingSyncQueueTableTableManager(_db, _db.pendingSyncQueue);
  $$MockCloudNotesTableTableManager get mockCloudNotes =>
      $$MockCloudNotesTableTableManager(_db, _db.mockCloudNotes);
  $$MockSharedPacksTableTableManager get mockSharedPacks =>
      $$MockSharedPacksTableTableManager(_db, _db.mockSharedPacks);
  $$MockProfilesTableTableManager get mockProfiles =>
      $$MockProfilesTableTableManager(_db, _db.mockProfiles);
  $$MockFriendshipsTableTableManager get mockFriendships =>
      $$MockFriendshipsTableTableManager(_db, _db.mockFriendships);
  $$MockConversationsTableTableManager get mockConversations =>
      $$MockConversationsTableTableManager(_db, _db.mockConversations);
  $$MockMessagesTableTableManager get mockMessages =>
      $$MockMessagesTableTableManager(_db, _db.mockMessages);
  $$VerseBookmarksTableTableManager get verseBookmarks =>
      $$VerseBookmarksTableTableManager(_db, _db.verseBookmarks);
  $$CustomReadingPlansTableTableManager get customReadingPlans =>
      $$CustomReadingPlansTableTableManager(_db, _db.customReadingPlans);
  $$ReadingPlanEnrollmentsTableTableManager get readingPlanEnrollments =>
      $$ReadingPlanEnrollmentsTableTableManager(
        _db,
        _db.readingPlanEnrollments,
      );
  $$ReadingPlanDayCompletionsTableTableManager get readingPlanDayCompletions =>
      $$ReadingPlanDayCompletionsTableTableManager(
        _db,
        _db.readingPlanDayCompletions,
      );
}
