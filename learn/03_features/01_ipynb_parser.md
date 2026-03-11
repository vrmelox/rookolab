# Parser un fichier .ipynb — du JSON, rien de plus

C'est la feature fondamentale de Rookolab. Sans elle, rien ne s'affiche.

---

## Ce qu'est un fichier .ipynb

Un `.ipynb` est du JSON pur. Ouvre n'importe quel notebook dans un éditeur de texte — tu verras ça :

```json
{
  "nbformat": 4,
  "nbformat_minor": 5,
  "metadata": {
    "kernelspec": {
      "display_name": "Python 3",
      "language": "python",
      "name": "python3"
    },
    "language_info": {
      "name": "python",
      "version": "3.11.0"
    }
  },
  "cells": [
    {
      "cell_type": "markdown",
      "id": "a1b2c3d4",
      "metadata": {},
      "source": ["# Data exploration\n", "Loading the dataset."]
    },
    {
      "cell_type": "code",
      "id": "e5f6g7h8",
      "metadata": {},
      "execution_count": 2,
      "source": ["import pandas as pd\n", "df = pd.read_csv('data.csv')\n", "df.head()"],
      "outputs": [
        {
          "output_type": "execute_result",
          "data": {
            "text/plain": ["   A    B    C\n", "0  1.2  3.4  5.6"]
          }
        }
      ]
    }
  ]
}
```

Trois points importants :
1. `source` est une **liste de strings** — chaque ligne est une entrée. On les joint pour afficher.
2. `cell_type` vaut `"markdown"`, `"code"` ou `"raw"`
3. Les outputs ont plusieurs types (`execute_result`, `stream`, `display_data`, `error`)

---

## Les modèles Dart

Fichier : `lib/features/notebook/viewer/ipynb_parser.dart`

```dart
// Le notebook entier
class Notebook {
  final int nbformat;
  final NotebookMetadata metadata;
  final List<NotebookCell> cells;

  const Notebook({
    required this.nbformat,
    required this.metadata,
    required this.cells,
  });

  factory Notebook.fromJson(Map<String, dynamic> json) {
    return Notebook(
      nbformat: json['nbformat'] as int,
      metadata: NotebookMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>,
      ),
      cells: (json['cells'] as List)
          .map((c) => NotebookCell.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'nbformat': nbformat,
    'nbformat_minor': 5,
    'metadata': metadata.toJson(),
    'cells': cells.map((c) => c.toJson()).toList(),
  };
}

// Une cellule
class NotebookCell {
  final String id;
  final CellType type;
  String source;              // mutable — l'utilisateur peut éditer
  int? executionCount;
  List<CellOutput> outputs;

  NotebookCell({
    required this.id,
    required this.type,
    this.source = '',
    this.executionCount,
    this.outputs = const [],
  });

  factory NotebookCell.fromJson(Map<String, dynamic> json) {
    return NotebookCell(
      id: json['id'] as String? ?? _generateId(),
      type: CellType.fromString(json['cell_type'] as String),
      // source est une liste de strings — on les joint
      source: (json['source'] as List).cast<String>().join(''),
      executionCount: json['execution_count'] as int?,
      outputs: (json['outputs'] as List? ?? [])
          .map((o) => CellOutput.fromJson(o as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'cell_type': type.name,
    'metadata': {},
    // Pour sauvegarder, on recoupe en lignes
    'source': source.split('\n').map((l) => '$l\n').toList()
      ..last = source.split('\n').last, // dernière ligne sans \n
    'execution_count': executionCount,
    'outputs': outputs.map((o) => o.toJson()).toList(),
  };
}

enum CellType {
  code,
  markdown,
  raw;

  static CellType fromString(String value) {
    return CellType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CellType.raw,
    );
  }
}
```

---

## Les outputs — la partie la plus complexe

Un output peut être du texte, une image, un graphique HTML, ou une erreur :

```dart
sealed class CellOutput {
  factory CellOutput.fromJson(Map<String, dynamic> json) {
    return switch (json['output_type'] as String) {
      'stream'         => StreamOutput.fromJson(json),
      'execute_result' => ExecuteResultOutput.fromJson(json),
      'display_data'   => DisplayDataOutput.fromJson(json),
      'error'          => ErrorOutput.fromJson(json),
      _                => RawOutput.fromJson(json),
    };
  }
}

// print("hello") → stream output
class StreamOutput extends CellOutput {
  final String name;   // 'stdout' ou 'stderr'
  final String text;

  StreamOutput({required this.name, required this.text});

  factory StreamOutput.fromJson(Map<String, dynamic> json) {
    return StreamOutput(
      name: json['name'] as String,
      text: (json['text'] as List).cast<String>().join(''),
    );
  }
}

// df.head() → execute_result avec text/plain et/ou text/html
class ExecuteResultOutput extends CellOutput {
  final int executionCount;
  final Map<String, dynamic> data;  // 'text/plain', 'text/html', 'image/png'...

  ExecuteResultOutput({required this.executionCount, required this.data});

  // Priorité d'affichage : HTML > image > texte
  String? get html => data['text/html'] as String?;
  String? get imagePng => data['image/png'] as String?;  // base64
  String? get text => (data['text/plain'] as List?)?.cast<String>().join('');
}

// Traceback d'erreur
class ErrorOutput extends CellOutput {
  final String ename;
  final String evalue;
  final List<String> traceback;
}
```

---

## Le point d'entrée du parser

```dart
// Utilisé par le repository pour charger un notebook
Notebook parseNotebook(String jsonContent) {
  try {
    final json = jsonDecode(jsonContent) as Map<String, dynamic>;
    return Notebook.fromJson(json);
  } on FormatException catch (e) {
    throw NotebookParseException('JSON invalide : ${e.message}');
  } on TypeError catch (e) {
    throw NotebookParseException('Structure inattendue : $e');
  }
}
```

C'est tout. Pas de dépendance externe — `jsonDecode` est dans la stdlib Dart.

---

**Prochain fichier →** `02_cell_rendering.md`
