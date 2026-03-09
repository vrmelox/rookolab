import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/storage_providers.dart';
import 'ipynb_parser.dart';

/// Notebook chargé depuis le disque
final notebookProvider = FutureProvider.family<Notebook, String>((ref, path) {
  return ref.watch(fileRepositoryProvider).readNotebook(path);
});

/// ID de la cellule active (null = aucune)
final activeCellProvider = StateProvider<String?>((ref) => null);

/// TextEditingController de la cellule en cours d'édition
/// → utilisé par le keyboard strip pour insérer des snippets
final activeEditorProvider = StateProvider<TextEditingController?>((ref) => null);

// ─── Notifier ─────────────────────────────────────────────────────────────────

class NotebookNotifier extends Notifier<Notebook?> {
  String? _path;
  Timer? _saveTimer;

  @override
  Notebook? build() {
    ref.onDispose(() => _saveTimer?.cancel());
    return null;
  }

  void load(Notebook notebook, String path) {
    _path = path;
    state = notebook;
  }

  void updateCellSource(String cellId, String newSource) {
    final nb = state;
    if (nb == null) return;
    state = Notebook(
      nbformat: nb.nbformat,
      metadata: nb.metadata,
      cells: nb.cells.map((c) {
        if (c.id == cellId) c.source = newSource;
        return c;
      }).toList(),
    );
    _scheduleSave();
  }

  /// Ajoute une cellule après la cellule indiquée (ou à la fin si afterCellId est null)
  void addCellAfter(String? afterCellId, CellType type) {
    final nb = state;
    if (nb == null) return;

    final newCell = NotebookCell(
      id: generateCellId(),
      type: type,
      source: '',
    );

    final cells = [...nb.cells];
    if (afterCellId == null) {
      cells.add(newCell);
    } else {
      final idx = cells.indexWhere((c) => c.id == afterCellId);
      cells.insert(idx == -1 ? cells.length : idx + 1, newCell);
    }

    state = Notebook(nbformat: nb.nbformat, metadata: nb.metadata, cells: cells);
    _scheduleSave();

    // Active la nouvelle cellule immédiatement
    ref.read(activeCellProvider.notifier).state = newCell.id;
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1500), saveNow);
  }

  Future<void> saveNow() async {
    final nb = state;
    final path = _path;
    if (nb == null || path == null) return;
    try {
      await ref.read(fileRepositoryProvider).saveNotebook(path, nb);
    } catch (_) {}
  }
}

final notebookNotifierProvider =
    NotifierProvider<NotebookNotifier, Notebook?>(NotebookNotifier.new);
