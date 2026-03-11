# Riverpod — state management sans la douleur

Riverpod résout un problème simple : comment faire circuler des données entre des widgets qui ne se connaissent pas ?

---

## Le problème sans Riverpod

Dans Rookolab, la cellule active doit être connue de :
- `CellList` — pour surligner la bonne cellule
- `Toolbar` — pour activer le bouton Run
- `KeyboardStrip` — pour s'afficher

Sans Riverpod, il faudrait passer cette information à travers chaque widget intermédiaire :

```dart
// Cauchemar du prop drilling — à éviter
NotebookScreen(activeCellId: id)
  └── Column(activeCellId: id)
        └── CellList(activeCellId: id)
              └── CellWidget(activeCellId: id, isActive: id == cell.id)
```

Dès 4-5 niveaux, c'est ingérable.

---

## Le modèle Riverpod

Riverpod introduit des **providers** — des sources de données accessibles depuis n'importe quel widget sans prop drilling.

```
Provider (source de vérité)
    ↑ lit / modifie
Widget A ←→ Widget B ←→ Widget C
```

Les widgets lisent directement le provider. Quand le provider change, tous les widgets qui l'écoutent se reconstruisent automatiquement.

---

## Les providers dans Rookolab

### StateProvider — état simple

```dart
// lib/features/notebook/notebook_provider.dart

// La cellule active — null si aucune
final activeCellProvider = StateProvider<String?>((ref) => null);

// Le mode d'affichage de la vue fichiers
final filesSourceProvider = StateProvider<FilesSource>(
  (ref) => FilesSource.local,
);
```

### StateNotifierProvider — état complexe avec logique

```dart
// L'état complet d'un notebook ouvert
class NotebookNotifier extends StateNotifier<NotebookState> {
  NotebookNotifier() : super(NotebookState.empty());

  void loadFromFile(String path) async {
    state = state.copyWith(isLoading: true);
    try {
      final content = await File(path).readAsString();
      final notebook = Notebook.fromJson(jsonDecode(content));
      state = state.copyWith(notebook: notebook, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  void setActiveCell(String cellId) {
    state = state.copyWith(activeCellId: cellId);
  }

  void updateCellSource(String cellId, String source) {
    final cells = state.notebook!.cells.map((cell) {
      return cell.id == cellId ? cell.copyWith(source: source) : cell;
    }).toList();
    state = state.copyWith(
      notebook: state.notebook!.copyWith(cells: cells),
    );
  }
}

final notebookProvider = StateNotifierProvider<NotebookNotifier, NotebookState>(
  (ref) => NotebookNotifier(),
);
```

---

## Lire un provider dans un widget

```dart
// ConsumerWidget — le widget lit des providers
class NotebookToolbar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref.watch — écoute les changements, reconstruit quand ça change
    final state = ref.watch(notebookProvider);
    final hasActiveCell = state.activeCellId != null;

    return Row(
      children: [
        RunButton(
          onPressed: hasActiveCell ? () => _runCell(ref) : null,
          isRunning: state.isExecuting,
        ),
        // ...
      ],
    );
  }

  void _runCell(WidgetRef ref) {
    // ref.read — lit sans écouter (pour les actions one-shot)
    final cellId = ref.read(notebookProvider).activeCellId!;
    ref.read(notebookProvider.notifier).executeCell(cellId);
  }
}
```

**`ref.watch`** → lit et s'abonne. Le widget se reconstruit si la valeur change.
**`ref.read`** → lit une seule fois. Utilisé dans les callbacks (onPressed, onTap).

---

## L'état dans Rookolab — vue d'ensemble

```
notebookProvider          ← notebook ouvert, cellule active, état d'exécution
filesProvider             ← liste des fichiers, source active (local/Drive/GitHub)
activeCellProvider        ← id de la cellule sélectionnée
themeProvider             ← light / dark mode
proStatusProvider         ← l'utilisateur a le Pro ?
executionProvider         ← kernel en cours, outputs en streaming
```

Chaque provider est défini dans le fichier `*_provider.dart` de sa feature. Ils sont tous accessibles depuis n'importe quel `ConsumerWidget` de l'app.

---

## Pourquoi pas setState() ?

`setState()` existe en Flutter mais il est local — il ne peut modifier que l'état du widget qui l'appelle. Pour Rookolab où plusieurs widgets distants partagent le même état, Riverpod est la seule approche maintenable.

---

**Prochain fichier →** `02_feature_first.md`
