# Tout est widget — ce que ça veut vraiment dire

C'est la phrase qu'on lit partout sur Flutter. Voilà ce qu'elle signifie concrètement dans le code de Rookolab.

---

## Un widget = une description de l'UI

En Flutter, un widget n'est pas un objet mutable avec des méthodes. C'est une **description immuable** de ce que l'UI doit afficher.

```dart
// Ce n'est PAS un bouton qui existe en mémoire
// C'est une DESCRIPTION d'un bouton
ElevatedButton(
  onPressed: () => runCell(),
  child: Text('Run'),
)
```

Flutter lit cette description et dessine le bouton. Quand l'état change, Flutter crée une nouvelle description et redessine.

---

## L'arborescence de widgets de Rookolab

Chaque écran de Rookolab est une arborescence de widgets imbriqués. Voici la vue notebook simplifiée :

```
NotebookScreen
└── Scaffold
    ├── AppBar (topbar + toolbar)
    └── Column
        ├── NotebookToolbar
        └── ListView
            ├── MarkdownCellWidget  (cellule markdown)
            ├── CodeCellWidget      (cellule code — active)
            │   └── OutputWidget    (output de la cellule)
            ├── CodeCellWidget      (cellule code)
            │   └── OutputWidget
            └── AddCellBar
```

Chaque nœud de cet arbre est un widget. `Scaffold` est un widget. `Column` est un widget. `Text('Run')` est un widget.

---

## Les widgets de base que tu verras partout

### Layout

```dart
// Colonne — empile verticalement
Column(
  children: [
    CellWidget(),
    CellWidget(),
    AddCellBar(),
  ],
)

// Row — aligne horizontalement
Row(
  children: [
    Icon(Icons.play_arrow),
    Text('Run'),
  ],
)

// Container — boîte avec style
Container(
  padding: EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: AppColors.blue.withOpacity(0.1),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text('In [2]'),
)
```

### Listes

```dart
// ListView.builder — performant pour les longues listes
// Flutter ne construit que les cellules visibles à l'écran
ListView.builder(
  itemCount: notebook.cells.length,
  itemBuilder: (context, index) {
    final cell = notebook.cells[index];
    return CellWidget(cell: cell);
  },
)
```

Dans Rookolab, on utilise `ListView.builder` pour afficher les cellules. Un notebook avec 200 cellules ne construit que les ~10 visibles — les autres sont créées à la volée au scroll.

---

## Comment Rookolab construit une cellule

Fichier : `lib/features/notebook/viewer/cell_code_widget.dart`

```dart
class CodeCellWidget extends StatelessWidget {
  final NotebookCell cell;
  final bool isActive;

  const CodeCellWidget({
    required this.cell,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.blue.withOpacity(0.08)  // fond bleu si active
            : Colors.transparent,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Barre latérale colorée — le signal visuel principal
          Container(
            width: isActive ? 4 : 3,
            color: AppColors.blue,
          ),
          // Contenu de la cellule
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CellHeader(cell: cell, isActive: isActive),
                  CodeEditor(source: cell.source),
                  if (cell.outputs.isNotEmpty)
                    CellOutputWidget(outputs: cell.outputs),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

Lis ce code et regarde le mockup de la vue notebook — tu reconnais exactement la structure : barre latérale bleue, header avec le tag "In [2]", éditeur de code, output en dessous.

---

## La méthode `build()`

Chaque widget a une méthode `build()` qui retourne d'autres widgets. Flutter appelle `build()` chaque fois que l'UI doit être mise à jour.

```
Flutter détecte un changement d'état
         ↓
Appelle build() sur les widgets affectés
         ↓
Compare la nouvelle description avec l'ancienne (diffing)
         ↓
Redessine seulement ce qui a changé
```

C'est pourquoi les widgets sont immuables — Flutter peut comparer deux descriptions et décider efficacement quoi redessiner.

---

**Prochain fichier →** `04_stateless_vs_stateful.md`
