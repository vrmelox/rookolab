import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../features/notebook/viewer/ipynb_parser.dart';
import 'local_db.dart';

// ─── Modèle de liste ──────────────────────────────────────────────────────────

class NotebookFile {
  final String path;
  final String name;
  final DateTime? modifiedAt;
  final int cellCount;
  final String kernelName;

  const NotebookFile({
    required this.path,
    required this.name,
    this.modifiedAt,
    this.cellCount = 0,
    this.kernelName = 'python3',
  });
}

// ─── Repository ───────────────────────────────────────────────────────────────

class FileRepository {
  final LocalDb _db;

  FileRepository(this._db);

  Future<Directory> get _notebooksDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'notebooks'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  // ── Liste ──────────────────────────────────────────────────────────────────

  Future<List<NotebookFile>> listNotebooks() async {
    final dir = await _notebooksDir;
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.ipynb'))
        .toList()
      ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

    return files.map(_toNotebookFile).toList();
  }

  NotebookFile _toNotebookFile(File file) {
    try {
      final content = file.readAsStringSync();
      final notebook = parseNotebook(content);
      return NotebookFile(
        path: file.path,
        name: p.basename(file.path),
        modifiedAt: file.statSync().modified,
        cellCount: notebook.cells.length,
        kernelName: notebook.metadata.kernelspec.name,
      );
    } catch (_) {
      return NotebookFile(
        path: file.path,
        name: p.basename(file.path),
        modifiedAt: file.statSync().modified,
      );
    }
  }

  // ── Récents (depuis SQLite) ────────────────────────────────────────────────

  Future<List<NotebookFile>> listRecent({int limit = 10}) async {
    final rows = await _db.getRecentNotebooks(limit: limit);
    return rows
        .where((r) => File(r['path'] as String).existsSync())
        .map((r) => NotebookFile(
              path: r['path'] as String,
              name: r['name'] as String,
              modifiedAt: r['last_opened'] != null
                  ? DateTime.fromMillisecondsSinceEpoch(r['last_opened'] as int)
                  : null,
              kernelName: r['kernel_name'] as String? ?? 'python3',
            ))
        .toList();
  }

  // ── Lire ──────────────────────────────────────────────────────────────────

  Future<Notebook> readNotebook(String path) async {
    final content = await File(path).readAsString();
    final notebook = parseNotebook(content);
    await _db.recordOpen(
      path,
      p.basename(path),
      kernelName: notebook.metadata.kernelspec.name,
    );
    return notebook;
  }

  // ── Sauvegarder ───────────────────────────────────────────────────────────

  Future<void> saveNotebook(String path, Notebook notebook) async {
    final json = const JsonEncoder.withIndent('  ').convert(notebook.toJson());
    await File(path).writeAsString(json);
  }

  // ── Créer ─────────────────────────────────────────────────────────────────

  Future<String> createNotebook(String name) async {
    final dir = await _notebooksDir;
    final safeName = name.endsWith('.ipynb') ? name : '$name.ipynb';
    final path = p.join(dir.path, safeName);

    final notebook = Notebook(
      nbformat: 4,
      metadata: const NotebookMetadata(
        kernelspec: KernelSpec.python3,
        languageName: 'python',
      ),
      cells: [
        NotebookCell(
          id: 'a1b2c3d4',
          type: CellType.code,
          source: '',
        ),
      ],
    );

    await saveNotebook(path, notebook);
    await _db.recordOpen(path, safeName);
    return path;
  }

  // ── Importer via file picker ───────────────────────────────────────────────

  Future<String?> importNotebook() async {
    // FileType.any car Android ne reconnaît pas .ipynb comme MIME type
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;

    final picked = result.files.first;

    // Vérification côté Dart — seuls les .ipynb sont acceptés
    if (!picked.name.endsWith('.ipynb')) return null;
    final content = utf8.decode(picked.bytes!);
    final dir = await _notebooksDir;
    final destPath = p.join(dir.path, picked.name);

    await File(destPath).writeAsString(content);

    final notebook = parseNotebook(content);
    await _db.recordOpen(
      destPath,
      picked.name,
      kernelName: notebook.metadata.kernelspec.name,
    );

    return destPath;
  }

  // ── Supprimer ─────────────────────────────────────────────────────────────

  Future<void> deleteNotebook(String path) async {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    await _db.deleteNotebookMeta(path);
  }
}
