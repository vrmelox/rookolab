# Le pattern Repository — séparer data et UI

---

## Le problème

Un provider Riverpod ne devrait pas savoir comment les données sont stockées. Il devrait juste demander "donne-moi la liste des notebooks" et recevoir une réponse.

Si demain on change SQLite pour une autre base de données, ou si on ajoute une source cloud, seul le repository change — les providers et les widgets ne bougent pas.

---

## Le pattern dans Rookolab

```
Widget (ConsumerWidget)
    ↓ ref.watch
Provider (StateNotifier)
    ↓ appelle
Repository (abstract class)
    ↓ implémente
FileRepository / DriveRepository / GitHubRepository
    ↓ utilise
File system / Google Drive API / GitHub API
```

---

## Exemple : FileRepository

```dart
// lib/core/storage/file_repository.dart

// Contrat — ce que tout repository de fichiers doit pouvoir faire
abstract class FileRepository {
  Future<List<NotebookFile>> listNotebooks();
  Future<String> readNotebook(String path);
  Future<void> saveNotebook(String path, Notebook notebook);
  Future<void> deleteNotebook(String path);
}

// Implémentation locale — lit les vrais fichiers Android
class LocalFileRepository implements FileRepository {
  @override
  Future<List<NotebookFile>> listNotebooks() async {
    final dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.ipynb'))
      .toList();

    return Future.wait(files.map(_fileToNotebookFile));
  }

  @override
  Future<String> readNotebook(String path) async {
    return File(path).readAsString();
  }

  @override
  Future<void> saveNotebook(String path, Notebook notebook) async {
    final json = jsonEncode(notebook.toJson());
    await File(path).writeAsString(json);
  }

  @override
  Future<void> deleteNotebook(String path) async {
    await File(path).delete();
  }
}

// Implémentation Drive — lit depuis Google Drive
class DriveFileRepository implements FileRepository {
  final DriveApi _api;

  DriveFileRepository(this._api);

  @override
  Future<List<NotebookFile>> listNotebooks() async {
    final files = await _api.files.list(
      q: "mimeType='application/x-ipynb+json'",
    );
    return files.files?.map(_driveFileToNotebookFile).toList() ?? [];
  }
  // ...
}
```

---

## Comment le provider utilise le repository

```dart
// lib/features/files/files_provider.dart

final fileRepositoryProvider = Provider<FileRepository>((ref) {
  final source = ref.watch(filesSourceProvider);
  return switch (source) {
    FilesSource.local  => LocalFileRepository(),
    FilesSource.drive  => DriveFileRepository(ref.watch(driveApiProvider)),
    FilesSource.github => GitHubFileRepository(ref.watch(githubApiProvider)),
  };
});

class FilesNotifier extends StateNotifier<FilesState> {
  FilesNotifier(this._repository) : super(FilesState.loading()) {
    loadFiles();
  }

  final FileRepository _repository;  // ne sait pas si c'est local ou Drive

  Future<void> loadFiles() async {
    try {
      final files = await _repository.listNotebooks();  // même appel partout
      state = FilesState.loaded(files);
    } catch (e) {
      state = FilesState.error(e.toString());
    }
  }
}
```

Quand l'utilisateur bascule de "Local" à "Drive" dans les onglets, `filesSourceProvider` change, `fileRepositoryProvider` retourne une nouvelle implémentation, et `FilesNotifier` recharge avec le bon repository. Le widget ne sait pas ce qui s'est passé.

---

## Les bénéfices concrets pour Rookolab

- **Testabilité** : on peut tester les providers avec un `MockFileRepository` sans toucher au système de fichiers
- **Extensibilité** : ajouter GitHub ou Dropbox = ajouter une implémentation, rien d'autre
- **Lisibilité** : un provider ne fait jamais d'I/O directement — si tu vois `File()` dans un provider, c'est un bug

---

**Prochain fichier →** `../03_features/01_ipynb_parser.md`
