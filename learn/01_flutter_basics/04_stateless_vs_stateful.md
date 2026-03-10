# StatelessWidget vs StatefulWidget

C'est la distinction fondamentale de Flutter. Dans Rookolab, on fait un choix délibéré sur lequel utiliser — et dans la plupart des cas, on évite `StatefulWidget`.

---

## StatelessWidget — widget sans état interne

Un `StatelessWidget` s'affiche en fonction de ce qu'on lui passe. Il ne change jamais de lui-même.

```dart
// Une cellule markdown — elle affiche juste ce qu'on lui donne
class MarkdownCellWidget extends StatelessWidget {
  final NotebookCell cell;

  const MarkdownCellWidget({required this.cell});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CellTag(label: 'markdown', color: AppColors.green),
        MarkdownBody(data: cell.source),
      ],
    );
  }
}
```

Si `cell.source` change, le widget parent reconstruit `MarkdownCellWidget` avec une nouvelle valeur. Le widget lui-même ne "sait" pas qu'il a changé.

**Quand l'utiliser :** presque tout dans Rookolab. La barre de navigation, les tags de cellule, les boutons de la toolbar, les cartes de la vue fichiers.

---

## StatefulWidget — widget avec état interne

Un `StatefulWidget` maintient un état qui peut changer au fil du temps via `setState()`.

```dart
// La keyboard strip — s'affiche/se cache selon le focus
class KeyboardStrip extends StatefulWidget {
  @override
  State<KeyboardStrip> createState() => _KeyboardStripState();
}

class _KeyboardStripState extends State<KeyboardStrip> {
  bool _isVisible = false;

  void _onFocusChange(bool hasFocus) {
    setState(() {
      _isVisible = hasFocus;  // déclenche un rebuild
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return SizedBox.shrink(); // widget invisible

    return Container(
      // ... la strip de touches Tab ( ) [ ] : = →
    );
  }
}
```

`setState()` dit à Flutter : "mon état a changé, rappelle `build()`".

**Quand l'utiliser :** état très local et temporaire (animation en cours, champ de texte focus, dropdown ouvert). État qui n'a aucun sens en dehors de ce widget précis.

---

## Le problème du StatefulWidget à grande échelle

Imagine l'écran notebook de Rookolab :

```
NotebookScreen
├── Toolbar       ← doit savoir si une cellule est en cours d'exécution
├── CellList
│   ├── Cell 1   ← doit savoir si elle est active
│   ├── Cell 2   ← doit savoir si elle est active
│   └── Cell 3
└── KeyboardStrip ← doit savoir quelle cellule est active
```

Si `Cell 2` devient active, `Toolbar`, `Cell 1`, `Cell 3` et `KeyboardStrip` doivent tous le savoir. Comment faire circuler cette information entre des widgets qui ne se "voient" pas ?

**Solution naïve** : passer des callbacks et des valeurs à travers tous les widgets (`prop drilling`). Ça devient incontrôlable dès 3 niveaux.

**Notre solution : Riverpod.**

---

## Pourquoi Rookolab n'utilise presque pas StatefulWidget

Dans Rookolab, l'état de l'app (cellule active, contenu du notebook, état d'exécution) vit dans des **providers Riverpod**, pas dans des widgets.

```dart
// L'état de la cellule active vit dans un provider
final activeCellProvider = StateProvider<String?>((ref) => null);

// N'importe quel widget peut le lire
class CellWidget extends ConsumerWidget {  // ConsumerWidget = StatelessWidget + Riverpod
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeId = ref.watch(activeCellProvider);
    final isActive = activeId == cell.id;

    return Container(
      color: isActive ? AppColors.blue.withOpacity(0.08) : null,
      // ...
    );
  }
}
```

`ConsumerWidget` est comme `StatelessWidget` mais avec accès aux providers. C'est ce qu'on utilise dans 90% des widgets de Rookolab.

Le détail complet de Riverpod est dans `02_architecture/01_riverpod_explained.md`.

---

## Résumé

| | StatelessWidget | StatefulWidget | ConsumerWidget |
|---|---|---|---|
| État interne | Non | Oui | Non |
| Accès aux providers | Non | Non | Oui |
| Utilisation dans Rookolab | Composants simples | Très rare | La majorité |

---

**Prochain fichier →** `05_layout_system.md`
