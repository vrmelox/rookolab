# Lire l'arborescence de Rookolab

Quand tu ouvres le projet pour la première fois, voici ce que tu vois. Ce fichier explique le rôle de chaque dossier.

---

## Vue d'ensemble

```
rookolab/
├── android/          ← projet Android natif (Kotlin + Chaquopy)
├── lib/              ← tout le code Flutter/Dart
│   ├── core/         ← fondations partagées (thème, router, storage)
│   ├── features/     ← une feature = un dossier autonome
│   └── main.dart     ← point d'entrée
├── learn/            ← ce dossier — documentation d'apprentissage
├── pubspec.yaml      ← dépendances et metadata du projet
└── .gitignore
```

---

## `android/` — le projet natif

Tu n'ouvriras ce dossier que pour deux raisons :
1. Configurer Chaquopy (le runtime Python embarqué)
2. Modifier `AndroidManifest.xml` pour les permissions (accès fichiers, internet)

```
android/
└── app/
    └── src/main/
        ├── kotlin/com/rookolab/
        │   ├── MainActivity.kt         ← point d'entrée Android
        │   ├── PythonKernelPlugin.kt   ← expose Chaquopy à Flutter
        │   └── ChaquopyBridge.kt       ← exécute le code Python
        ├── python/
        │   ├── kernel_runner.py        ← orchestre l'exécution d'une cellule
        │   └── output_formatter.py     ← formate les outputs pour Flutter
        └── AndroidManifest.xml         ← permissions de l'app
```

Les fichiers Kotlin font le pont entre Flutter et Python. Flutter appelle `PythonKernelPlugin`, qui appelle `ChaquopyBridge`, qui exécute le Python. Le résultat remonte dans l'autre sens.

---

## `lib/` — le cœur de l'app

### `lib/core/` — fondations partagées

Ce qui est utilisé partout dans l'app vit ici.

```
core/
├── theme/
│   ├── app_colors.dart      ← #1B8FFF, #F37726, #00BC7D, #000000
│   ├── app_theme.dart       ← thème light + dark Material 3
│   └── app_typography.dart  ← tailles et graisses de texte
├── router/
│   └── app_router.dart      ← toutes les routes de l'app (go_router)
└── storage/
    ├── local_db.dart         ← base SQLite (sqflite)
    └── file_repository.dart  ← lire/écrire des fichiers .ipynb
```

**Règle :** si un widget ou une fonction est utilisé dans plus d'une feature, il va dans `core/`.

### `lib/features/` — une feature = un dossier

Chaque écran de Rookolab est une feature autonome. Une feature contient toujours :
- `*_screen.dart` — le widget Flutter de l'écran
- `*_provider.dart` — l'état de cet écran (Riverpod)

```
features/
├── home/           ← écran d'accueil (notebooks récents)
├── files/          ← vue fichiers (local, Drive, GitHub)
├── notebook/
│   ├── viewer/     ← affichage des cellules
│   ├── editor/     ← édition des cellules
│   └── executor/   ← exécution Python (Pro)
├── onboarding/     ← premier lancement
└── settings/       ← réglages + paywall Pro
```

**Pourquoi cette organisation ?** Si tu cherches un bug dans la vue fichiers, tu vas dans `features/files/`. Tu n'as pas besoin de connaître le reste du projet.

---

## `pubspec.yaml` — les dépendances

C'est l'équivalent de `package.json` en JavaScript ou `requirements.txt` en Python.

```yaml
dependencies:
  flutter_markdown: ^0.7.0      # rendu Markdown dans les cellules
  flutter_math_fork: ^0.7.2     # rendu LaTeX / équations
  flutter_code_editor: ^0.3.2   # éditeur de code avec highlight
  flutter_inappwebview: ^6.0.0  # WebView pour les outputs HTML
  riverpod: ^2.5.0              # state management
  go_router: ^14.0.0            # navigation
  sqflite: ^2.3.0               # base de données locale
```

Quand tu ajoutes une dépendance, tu l'écris ici puis tu lances `flutter pub get` dans le terminal.

---

## `learn/` — ce dossier

La documentation d'apprentissage du projet. Pas généré automatiquement — écrit manuellement, mis à jour à chaque nouvelle feature.

---

**Prochain fichier →** `03_windows_setup.md`
