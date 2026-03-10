# Gestion des fichiers sur Android

Lire et écrire des fichiers sur Android est plus contraignant que sur desktop. Ce fichier explique les règles d'Android et comment Rookolab les gère.

---

## Les règles de stockage Android

Android isole chaque app dans son propre espace. Il existe deux zones :

### Stockage interne (privé)
Accessible uniquement par Rookolab. Pas de permission nécessaire.

```
/data/data/com.rookolab/files/     ← getApplicationDocumentsDirectory()
```

C'est là qu'on stocke les notebooks créés dans l'app et les métadonnées (SQLite).

### Stockage externe (partagé)
La carte SD ou le stockage partagé `/sdcard/`. Accessible par toutes les apps. Nécessite une permission.

```
/sdcard/Documents/
/sdcard/Downloads/
```

C'est de là que l'utilisateur peut importer un `.ipynb` existant.

---

## Les permissions dans AndroidManifest.xml

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"
    android:maxSdkVersion="29" />

<!-- Android 13+ utilise des permissions granulaires -->
<uses-permission android:name="android.permission.READ_MEDIA_DOCUMENTS" />

<!-- Accès internet pour Drive et GitHub -->
<uses-permission android:name="android.permission.INTERNET" />
```

Sur Android 13+, les permissions de stockage ont changé. On utilise le système de file picker qui contourne ce problème.

---

## Importer un fichier — le file picker

Au lieu de demander l'accès au stockage complet, on utilise le file picker Android qui laisse l'utilisateur choisir :

```dart
// lib/features/files/drive_import.dart — mais aussi pour les fichiers locaux
import 'package:file_picker/file_picker.dart';

Future<NotebookFile?> pickNotebookFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['ipynb'],
    withData: true,  // charge le contenu en mémoire
  );

  if (result == null || result.files.isEmpty) return null;

  final file = result.files.first;

  // file.bytes contient le contenu du fichier
  // file.name contient le nom
  // file.path contient le chemin (peut être null sur certains Android)

  return NotebookFile(
    name: file.name,
    content: utf8.decode(file.bytes!),
    path: file.path,
  );
}
```

L'utilisateur voit le file picker système Android — Rookolab ne demande jamais de permission de stockage directement.

---

## Lire et écrire des fichiers

```dart
// lib/core/storage/file_repository.dart
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class LocalFileRepository implements FileRepository {

  Future<Directory> get _notebooksDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/notebooks');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<List<NotebookFile>> listNotebooks() async {
    final dir = await _notebooksDir;
    final files = dir.listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.ipynb'))
      .toList();

    return Future.wait(files.map(_toNotebookFile));
  }

  Future<NotebookFile> _toNotebookFile(File file) async {
    final stat = await file.stat();
    final content = await file.readAsString();
    final notebook = parseNotebook(content);

    return NotebookFile(
      name: file.path.split('/').last,
      path: file.path,
      modifiedAt: stat.modified,
      cellCount: notebook.cells.length,
      kernelName: notebook.metadata.kernelspec.name,
    );
  }

  @override
  Future<String> readNotebook(String path) async {
    return File(path).readAsString();
  }

  @override
  Future<void> saveNotebook(String path, Notebook notebook) async {
    final json = const JsonEncoder.withIndent('  ').convert(notebook.toJson());
    await File(path).writeAsString(json);
  }

  @override
  Future<void> deleteNotebook(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
    // Supprimer aussi les métadonnées SQLite
    await _db.deleteNotebookMeta(path);
  }

  // Copier un notebook importé vers le stockage interne
  Future<String> importNotebook(String sourcePath, String content) async {
    final dir = await _notebooksDir;
    final name = sourcePath.split('/').last;
    final destPath = '${dir.path}/$name';
    await File(destPath).writeAsString(content);
    return destPath;
  }
}
```

---

## La base SQLite — métadonnées et historique

On ne stocke pas le contenu des notebooks en SQLite — ils vivent dans des fichiers `.ipynb`. SQLite stocke les métadonnées :

```dart
// lib/core/storage/local_db.dart
class LocalDb {
  static Database? _db;

  Future<Database> get db async {
    _db ??= await openDatabase(
      'rookolab.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notebooks (
            path TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            last_opened INTEGER,   -- timestamp Unix
            is_pinned INTEGER DEFAULT 0,
            kernel_name TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE recent_files (
            path TEXT PRIMARY KEY,
            opened_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> recordOpen(String path) async {
    final database = await db;
    await database.insert(
      'recent_files',
      {'path': path, 'opened_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getRecentPaths({int limit = 10}) async {
    final database = await db;
    final rows = await database.query(
      'recent_files',
      orderBy: 'opened_at DESC',
      limit: limit,
    );
    return rows.map((r) => r['path'] as String).toList();
  }
}
```

---

**Prochain fichier →** `05_drive_integration.md`
