# Dart pour les développeurs JavaScript / TypeScript

Si tu viens de JS/TS, Dart va te sembler familier en 10 minutes. Ce fichier couvre uniquement ce dont tu as besoin pour lire le code de Rookolab.

---

## Les similitudes

### Variables

```dart
// Dart
var name = 'Rookolab';       // inférence de type
String name = 'Rookolab';    // type explicite
final name = 'Rookolab';     // const en JS — ne peut pas être réassigné
const name = 'Rookolab';     // compile-time constant (plus restrictif que final)
```

```javascript
// JavaScript équivalent
let name = 'Rookolab';
const name = 'Rookolab';
```

> **Règle dans Rookolab :** on utilise `final` pour tout ce qui ne change pas après initialisation. `var` seulement si le type n'est vraiment pas clair.

### Fonctions

```dart
// Dart — fonction normale
String formatCellType(String type) {
  return type.toUpperCase();
}

// Dart — arrow function (même syntaxe que JS)
String formatCellType(String type) => type.toUpperCase();

// Dart — fonction anonyme
final format = (String type) => type.toUpperCase();
```

### Null safety

C'est la différence principale avec JS. En Dart, **rien n'est null par défaut**.

```dart
String name = 'Rookolab';   // ne peut PAS être null
String? name = null;         // peut être null — le ? le déclare explicitement
```

Dans le code de Rookolab, tu verras souvent :

```dart
// Opérateur ?. — accès sécurisé (comme le ?. de TypeScript)
final cells = notebook?.cells;

// Opérateur ?? — valeur par défaut si null
final title = notebook?.metadata?.title ?? 'Sans titre';

// ! — assert que la valeur n'est pas null (à utiliser avec prudence)
final kernel = notebook!.kernelSpec;
```

### Async / await

Identique à JavaScript :

```dart
// Dart
Future<List<Notebook>> loadNotebooks() async {
  final files = await fileRepository.listFiles();
  return files.map((f) => Notebook.fromFile(f)).toList();
}
```

```javascript
// JavaScript équivalent
async function loadNotebooks() {
  const files = await fileRepository.listFiles();
  return files.map(f => Notebook.fromFile(f));
}
```

`Future<T>` en Dart = `Promise<T>` en TypeScript.

---

## Les différences importantes

### Les classes sont omniprésentes

En Dart, tout est objet. On n'écrit pas de fonctions "standalone" comme en JS — tout vit dans une classe ou est un widget Flutter.

```dart
// Dans Rookolab — lib/core/theme/app_colors.dart
class AppColors {
  // Toutes les couleurs sont des constantes statiques
  static const blue = Color(0xFF1B8FFF);
  static const orange = Color(0xFFF37726);
  static const green = Color(0xFF00BC7D);
  static const black = Color(0xFF000000);
}

// Utilisation
Container(color: AppColors.blue)
```

### Les listes et maps

```dart
// List (comme Array en JS)
final cells = <Cell>[];
cells.add(Cell(type: 'code'));
final first = cells[0];
final len = cells.length;   // pas .length() — c'est une propriété

// Map (comme Object/Map en JS)
final metadata = <String, dynamic>{
  'kernelspec': 'python3',
  'cells': 42,
};
final kernel = metadata['kernelspec']; // 'python3'
```

### Les enums

Très utilisés dans Rookolab pour typer les types de cellules :

```dart
enum CellType {
  code,
  markdown,
  raw,
}

// Utilisation
final type = CellType.code;

switch (type) {
  case CellType.code:
    return CodeCellWidget();
  case CellType.markdown:
    return MarkdownCellWidget();
  case CellType.raw:
    return RawCellWidget();
}
```

---

## Ce que tu ne verras PAS dans Rookolab

- `prototype` — Dart est orienté objet pur, pas de prototype chain
- `this` binding bizarre — `this` en Dart est toujours l'instance courante
- `undefined` — n'existe pas. C'est soit une valeur, soit `null`
- `==` vs `===` — en Dart, `==` compare toujours par valeur

---

**Prochain fichier →** `02_dart_for_python_devs.md`
