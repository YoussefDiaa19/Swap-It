import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite entity representing an unpublished listing draft.
class ListingDraft {
  final int? id;
  final String title;
  final String category;
  final String condition;
  final String description;
  final List<String> photoPaths;
  final List<String> priorities;
  final bool cashOffsetAllowed;
  final DateTime updatedAt;

  const ListingDraft({
    this.id,
    required this.title,
    required this.category,
    required this.condition,
    required this.description,
    this.photoPaths = const [],
    this.priorities = const [],
    this.cashOffsetAllowed = true,
    required this.updatedAt,
  });

  ListingDraft copyWith({
    int? id,
    String? title,
    String? category,
    String? condition,
    String? description,
    List<String>? photoPaths,
    List<String>? priorities,
    bool? cashOffsetAllowed,
    DateTime? updatedAt,
  }) {
    return ListingDraft(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      description: description ?? this.description,
      photoPaths: photoPaths ?? this.photoPaths,
      priorities: priorities ?? this.priorities,
      cashOffsetAllowed: cashOffsetAllowed ?? this.cashOffsetAllowed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category,
      'condition': condition,
      'description': description,
      'photo_paths': jsonEncode(photoPaths),
      'priorities': jsonEncode(priorities),
      'cash_offset_allowed': cashOffsetAllowed ? 1 : 0,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ListingDraft.fromMap(Map<String, dynamic> map) {
    return ListingDraft(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? '',
      condition: map['condition'] as String? ?? '',
      description: map['description'] as String? ?? '',
      photoPaths: List<String>.from(
        jsonDecode(map['photo_paths'] as String? ?? '[]') as List<dynamic>,
      ),
      priorities: List<String>.from(
        jsonDecode(map['priorities'] as String? ?? '[]') as List<dynamic>,
      ),
      cashOffsetAllowed: (map['cash_offset_allowed'] as int? ?? 1) == 1,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// SQLite helper providing full CRUD operations for [ListingDraft] records.
class DraftsDatabase {
  DraftsDatabase._();

  static final DraftsDatabase instance = DraftsDatabase._();
  static const String _tableName = 'listing_drafts';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'swapit_local.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            condition TEXT NOT NULL,
            description TEXT NOT NULL,
            photo_paths TEXT NOT NULL,
            priorities TEXT NOT NULL,
            cash_offset_allowed INTEGER NOT NULL DEFAULT 1,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  /// CREATE
  Future<ListingDraft> insertDraft(ListingDraft draft) async {
    final db = await database;
    final id = await db.insert(
      _tableName,
      draft.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return draft.copyWith(id: id);
  }

  /// READ
  Future<List<ListingDraft>> getAllDrafts() async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      orderBy: 'updated_at DESC',
    );
    return rows.map(ListingDraft.fromMap).toList();
  }

  /// UPDATE
  Future<int> updateDraft(ListingDraft draft) async {
    if (draft.id == null) return 0;
    final db = await database;
    return db.update(
      _tableName,
      draft.toMap(),
      where: 'id = ?',
      whereArgs: [draft.id],
    );
  }

  /// DELETE
  Future<int> deleteDraft(int id) async {
    final db = await database;
    return db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
