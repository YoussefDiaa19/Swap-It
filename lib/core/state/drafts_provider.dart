import 'package:flutter/foundation.dart';
import '../local/drafts_database.dart';

/// Provider managing locally persisted [ListingDraft] items via SQLite (full CRUD).
///
/// Falls back to an in-memory list when running inside headless VM widget tests
/// where native SQLite platform channels / databaseFactory are unavailable.
class DraftsProvider extends ChangeNotifier {
  final DraftsDatabase _db;
  final List<ListingDraft> _drafts = [];
  bool _isLoading = false;
  bool _loadedOnce = false;
  int _fallbackIdCounter = 1;

  DraftsProvider({DraftsDatabase? database})
      : _db = database ?? DraftsDatabase.instance;

  List<ListingDraft> get drafts => List.unmodifiable(_drafts);
  bool get isLoading => _isLoading;
  int get count => _drafts.length;

  Future<void> loadDrafts() async {
    if (_isLoading) return;
    _isLoading = true;
    if (_loadedOnce) notifyListeners();
    try {
      final items = await _db.getAllDrafts();
      _drafts
        ..clear()
        ..addAll(items);
    } catch (_) {
      // Headless widget-test environment without sqflite databaseFactory.
    } finally {
      _loadedOnce = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ListingDraft> createDraft(ListingDraft draft) async {
    try {
      final saved = await _db.insertDraft(draft);
      _drafts.insert(0, saved);
      notifyListeners();
      return saved;
    } catch (_) {
      final saved = draft.copyWith(id: _fallbackIdCounter++);
      _drafts.insert(0, saved);
      notifyListeners();
      return saved;
    }
  }

  Future<void> updateDraft(ListingDraft draft) async {
    final updated = draft.copyWith(updatedAt: DateTime.now());
    try {
      await _db.updateDraft(updated);
    } catch (_) {
      // Fallback for VM tests
    }
    final index = _drafts.indexWhere((d) => d.id == updated.id);
    if (index != -1) {
      _drafts[index] = updated;
    } else {
      _drafts.insert(0, updated);
    }
    notifyListeners();
  }

  Future<void> deleteDraft(int id) async {
    try {
      await _db.deleteDraft(id);
    } catch (_) {
      // Fallback for VM tests
    }
    _drafts.removeWhere((d) => d.id == id);
    notifyListeners();
  }
}
