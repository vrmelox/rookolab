# Organisation feature-first — pourquoi et comment

---

## Deux façons d'organiser un projet Flutter

### Par type de fichier (à éviter)

```
lib/
├── screens/
│   ├── home_screen.dart
│   ├── files_screen.dart
│   └── notebook_screen.dart
├── widgets/
│   ├── cell_widget.dart
│   ├── toolbar_widget.dart
│   └── file_card_widget.dart
├── providers/
│   ├── notebook_provider.dart
│   └── files_provider.dart
└── models/
    ├── notebook.dart
    └── cell.dart
```

Le problème : pour comprendre la feature "notebook", tu dois ouvrir 4 dossiers différents. Un changement dans la feature touche des fichiers éparpillés partout.

### Par feature (notre choix)

```
lib/
└── features/
    ├── notebook/
    │   ├── notebook_screen.dart    ← tout ce qui concerne le notebook
    │   ├── notebook_provider.dart
    │   ├── viewer/
    │   ├── editor/
    │   └── executor/
    └── files/
        ├── files_screen.dart       ← tout ce qui concerne les fichiers
        ├── files_provider.dart
        └── drive_import.dart
```

Pour comprendre la feature "notebook", tu ouvres `features/notebook/`. C'est tout.

---

## La règle des trois fichiers

Chaque feature de Rookolab suit cette structure minimale :

```
feature_name/
├── feature_screen.dart    ← le widget Flutter de l'écran
├── feature_provider.dart  ← l'état de cet écran (Riverpod)
└── feature_model.dart     ← les modèles de données (si nécessaire)
```

Exemple pour la feature `files` :

```dart
// files_screen.dart — ce que l'utilisateur voit
class FilesScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(filesProvider);
    return Scaffold(
      body: FilesBody(state: state),
      floatingActionButton: NewNotebookButton(),
    );
  }
}

// files_provider.dart — l'état et la logique
class FilesNotifier extends StateNotifier<FilesState> {
  FilesNotifier() : super(FilesState.empty());

  Future<void> loadFiles(FilesSource source) async { ... }
  Future<void> deleteFile(String path) async { ... }
  Future<void> importFromDrive() async { ... }
}

// files_model.dart — les données
class NotebookFile {
  final String name;
  final String path;
  final DateTime modifiedAt;
  final int cellCount;
  final String kernelName;
  // ...
}
```

---

## La règle de dépendance

Les features ne se connaissent pas entre elles. Elles communiquent uniquement via `core/`.

```
✅ Autorisé
feature/notebook → core/theme/app_colors.dart
feature/files    → core/storage/file_repository.dart
feature/notebook → core/router/app_router.dart

❌ Interdit
feature/notebook → feature/files/files_provider.dart
feature/files    → feature/notebook/notebook_screen.dart
```

Si tu trouves qu'une feature a besoin de quelque chose d'une autre feature, c'est le signal que ce quelque chose appartient à `core/`.

---

## core/ — les fondations partagées

```
core/
├── theme/
│   ├── app_colors.dart      ← couleurs brand Rookolab
│   ├── app_theme.dart       ← thème Material 3 complet
│   └── app_typography.dart  ← styles de texte
├── router/
│   └── app_router.dart      ← toutes les routes
├── storage/
│   ├── local_db.dart        ← SQLite
│   └── file_repository.dart ← CRUD fichiers .ipynb
└── widgets/
    ├── cell_tag.dart        ← le badge "In [2]" / "markdown" / "output"
    ├── pro_badge.dart       ← badge Pro sur les features verrouillées
    └── rookolab_app_bar.dart ← AppBar standardisé
```

`core/widgets/` contient les widgets utilisés dans plusieurs features. `CellTag` par exemple est utilisé dans le viewer, l'éditeur et la vue fichiers.

---

## Ajouter une nouvelle feature

Si on ajoute demain une feature "collaboration" :

1. Créer `lib/features/collaboration/`
2. Créer `collaboration_screen.dart`, `collaboration_provider.dart`
3. Ajouter la route dans `core/router/app_router.dart`
4. Ajouter l'onglet dans la bottom nav si nécessaire

Aucun autre fichier existant n'est modifié.

---

**Prochain fichier →** `03_go_router.md`
