# Dart pour les développeurs Python

Si tu viens de Python, Dart demande un peu plus d'adaptation qu'avec JS — principalement à cause du typage statique. Mais la logique reste lisible.

---

## Les bases

### Variables et types

```dart
// Dart — typage statique
String name = 'Rookolab';
int cellCount = 12;
double version = 4.2;
bool isDarkMode = true;

// Inférence de type — Dart devine le type
var name = 'Rookolab';      // String inféré
final count = 12;            // int inféré, non réassignable
```

```python
# Python — typage dynamique
name = 'Rookolab'
cell_count = 12
version = 4.2
is_dark_mode = True
```

> En Python tu peux faire `name = 42` après `name = 'Rookolab'`. En Dart c'est une erreur de compilation — le type est fixé.

### Conventions de nommage

```dart
// Dart — camelCase partout (pas snake_case comme Python)
var cellCount = 12;          // variables
void loadNotebook() {}       // fonctions
class NotebookViewer {}      // classes — PascalCase
const maxCellHeight = 400;   // constantes — camelCase aussi
```

### Fonctions

```dart
// Dart
String formatOutput(String text, {bool truncate = false}) {
  if (truncate && text.length > 100) {
    return text.substring(0, 100) + '...';
  }
  return text;
}

// Appel
formatOutput('hello');
formatOutput('hello', truncate: true);  // paramètre nommé
```

```python
# Python équivalent
def format_output(text: str, truncate: bool = False) -> str:
    if truncate and len(text) > 100:
        return text[:100] + '...'
    return text
```

Les paramètres nommés avec `{}` en Dart fonctionnent exactement comme les keyword arguments en Python.

---

## Les classes

```dart
// Dart
class NotebookCell {
  final String id;
  final CellType type;
  String source;           // mutable
  List<dynamic> outputs;

  // Constructeur
  NotebookCell({
    required this.id,
    required this.type,
    this.source = '',
    this.outputs = const [],
  });

  // Méthode
  bool get isEmpty => source.trim().isEmpty;

  // Factory — pattern très utilisé dans Rookolab
  factory NotebookCell.fromJson(Map<String, dynamic> json) {
    return NotebookCell(
      id: json['id'] as String,
      type: CellType.values.byName(json['cell_type']),
      source: (json['source'] as List).join(''),
    );
  }
}
```

```python
# Python équivalent avec dataclass
from dataclasses import dataclass, field
from typing import List, Any

@dataclass
class NotebookCell:
    id: str
    type: str
    source: str = ''
    outputs: List[Any] = field(default_factory=list)

    @property
    def is_empty(self) -> bool:
        return not self.source.strip()

    @classmethod
    def from_json(cls, json: dict) -> 'NotebookCell':
        return cls(
            id=json['id'],
            type=json['cell_type'],
            source=''.join(json['source']),
        )
```

Le pattern `factory` en Dart = `@classmethod` en Python. Dans Rookolab, on l'utilise partout pour construire des objets depuis le JSON d'un `.ipynb`.

---

## Listes et maps

```dart
// Dart
final cells = <NotebookCell>[];          // liste vide typée
cells.add(cell);
final first = cells.first;               // pas cells[0] — mais ça marche aussi
final count = cells.length;

// List comprehension — pas de syntaxe dédiée, on utilise .map()
final types = cells.map((c) => c.type).toList();

// Filtrer
final codeCells = cells.where((c) => c.type == CellType.code).toList();

// Map (dict en Python)
final metadata = <String, dynamic>{
  'kernel': 'python3',
  'language': 'python',
};
```

```python
# Python équivalent
cells = []
cells.append(cell)
first = cells[0]
count = len(cells)

types = [c.type for c in cells]
code_cells = [c for c in cells if c.type == 'code']

metadata = {
    'kernel': 'python3',
    'language': 'python',
}
```

---

## Async / await

```dart
// Dart
Future<String> readNotebook(String path) async {
  final file = File(path);
  return await file.readAsString();
}

// Gérer les erreurs
Future<Notebook?> loadSafely(String path) async {
  try {
    final content = await readNotebook(path);
    return Notebook.fromJson(jsonDecode(content));
  } catch (e) {
    print('Erreur: $e');
    return null;
  }
}
```

```python
# Python équivalent
import asyncio
import json

async def read_notebook(path: str) -> str:
    with open(path) as f:
        return f.read()

async def load_safely(path: str):
    try:
        content = await read_notebook(path)
        return Notebook.from_json(json.loads(content))
    except Exception as e:
        print(f'Erreur: {e}')
        return None
```

`Future<T>` = `Coroutine[T]`. La syntaxe async/await est identique.

---

## Ce qui va te dérouter au début

**Pas d'indentation significative** — les blocs sont délimités par `{}`. Une ligne oubliée ne change pas le comportement.

**Tout se termine par `;`** — chaque instruction.

**Pas de `len()`, `print()` globaux** — c'est `.length` (propriété), `print()` existe mais tu utiliseras plutôt `debugPrint()` dans Flutter.

**Les imports sont explicites** — pas de `from x import *`. Chaque fichier importe exactement ce dont il a besoin.

---

**Prochain fichier →** `03_widgets_explained.md`
