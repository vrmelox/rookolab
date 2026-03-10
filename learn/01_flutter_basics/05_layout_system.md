# Le système de layout Flutter — Row, Column, Stack, Flexible

Le layout en Flutter est très différent du CSS. Pas de flexbox, pas de grid CSS — tout passe par des widgets de layout imbriqués.

---

## Le modèle de contraintes

Flutter fonctionne avec un système de **contraintes descendantes** et de **tailles remontantes** :

```
Parent dit à l'enfant : "tu as entre 0 et 300px de large"
Enfant décide de sa taille : "j'en prends 200"
Parent positionne l'enfant selon sa propre logique
```

C'est différent du CSS où un enfant peut "déborder" de son parent. En Flutter, un widget ne peut pas être plus grand que ce que son parent lui autorise.

---

## Column et Row

Les deux widgets de layout les plus utilisés dans Rookolab.

```dart
// Column — empile verticalement (comme flex-direction: column)
Column(
  mainAxisAlignment: MainAxisAlignment.start,   // axe vertical
  crossAxisAlignment: CrossAxisAlignment.stretch, // axe horizontal
  children: [
    NotebookToolbar(),
    Expanded(
      child: CellList(),  // prend tout l'espace restant
    ),
    KeyboardStrip(),
  ],
)
```

```dart
// Row — aligne horizontalement (comme flex-direction: row)
Row(
  children: [
    // Barre latérale colorée — largeur fixe
    Container(width: 4, color: AppColors.blue),

    // Contenu — prend tout l'espace restant
    Expanded(
      child: CellContent(),
    ),
  ],
)
```

`Expanded` = `flex: 1` en CSS. Sans `Expanded`, les enfants prennent leur taille naturelle.

---

## Expanded vs Flexible

```dart
Row(
  children: [
    // Flexible — prend de l'espace mais peut être plus petit
    Flexible(
      child: Text('Nom du notebook très long qui pourrait déborder'),
    ),

    // Expanded — prend TOUT l'espace disponible
    Expanded(
      child: SearchBar(),
    ),

    // Taille fixe — ne participe pas au calcul flex
    IconButton(icon: Icon(Icons.add)),
  ],
)
```

Dans la topbar de Rookolab, le titre du notebook est `Flexible` (peut se tronquer), et les boutons d'action ont une taille fixe.

---

## Stack — superposition

Pour superposer des widgets. Utilisé dans Rookolab pour le badge "Pro" sur les features verrouillées.

```dart
Stack(
  children: [
    // Widget de base
    NotebookCard(notebook: nb),

    // Badge par-dessus, positionné en haut à droite
    Positioned(
      top: 8,
      right: 8,
      child: ProBadge(),
    ),
  ],
)
```

---

## Padding et SizedBox

```dart
// Padding — ajoute de l'espace intérieur
Padding(
  padding: EdgeInsets.all(16),           // tous les côtés
  padding: EdgeInsets.symmetric(         // horizontal / vertical
    horizontal: 14,
    vertical: 8,
  ),
  padding: EdgeInsets.fromLTRB(16, 8, 12, 8), // left, top, right, bottom
  child: CellContent(),
)

// SizedBox — espace vide ou contrainte de taille
SizedBox(height: 8)              // séparateur vertical de 8px
SizedBox(width: double.infinity) // largeur maximale
SizedBox.shrink()                // widget invisible de taille 0
```

---

## Comment lire un layout Rookolab

Voici la structure complète d'une cellule code dans la vue notebook :

```dart
// lib/features/notebook/viewer/cell_code_widget.dart
Container(                              // cellule entière
  color: isActive ? bgBlue : null,
  child: Row(                           // barre latérale + contenu
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(width: 4, color: blue), // ← barre latérale colorée
      Expanded(
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(                // header + code + output
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(                      // tag "In [2]" + arrows ↑↓
                children: [
                  CellTag(label: 'In [2]'),
                  Spacer(),
                  Text('↑ ↓'),
                ],
              ),
              SizedBox(height: 4),
              CodeEditor(source: cell.source),
              if (cell.outputs.isNotEmpty) ...[
                SizedBox(height: 6),
                Divider(height: 0.5),
                CellOutputWidget(outputs: cell.outputs),
              ],
            ],
          ),
        ),
      ),
    ],
  ),
)
```

Lis ce code de l'extérieur vers l'intérieur : `Container` → `Row` (barre + contenu) → `Expanded` + `Padding` → `Column` (header + code + output). C'est exactement ce que tu vois dans le mockup.

---

**Prochain fichier →** `../02_architecture/01_riverpod_explained.md`
