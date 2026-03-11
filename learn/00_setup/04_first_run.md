# Lancer Rookolab sur émulateur

---

## Lancer l'émulateur

Dans Android Studio → Device Manager → clique ▶ sur ton Pixel 7.

Attends que l'émulateur soit complètement démarré (tu vois l'écran d'accueil Android).

---

## Lancer Rookolab

Dans un terminal PowerShell à la racine du projet :

```powershell
flutter run
```

Flutter détecte l'émulateur automatiquement, compile l'app et la déploie. La première compilation prend 1-2 minutes. Les suivantes sont quasi-instantanées grâce au hot reload.

Tu devrais voir Rookolab s'ouvrir sur l'émulateur.

---

## Les commandes essentielles pendant le développement

Une fois l'app lancée via `flutter run`, ton terminal écoute des raccourcis :

| Touche | Action |
|--------|--------|
| `r` | **Hot reload** — recharge l'UI sans perdre l'état. Utilisé 100x par jour. |
| `R` | **Hot restart** — redémarre l'app complètement. Nécessaire si tu changes l'état initial. |
| `q` | Quitte |
| `p` | Affiche la grille de layout (debug) |
| `o` | Bascule entre Android et iOS (si les deux sont configurés) |

---

## VS Code vs Android Studio — lequel utiliser ?

Les deux fonctionnent. Notre recommandation pour Rookolab :

**VS Code** pour écrire le code Dart/Flutter — plus léger, meilleur support Flutter avec l'extension officielle.

**Android Studio** pour le module Kotlin et pour gérer l'émulateur.

### Installer l'extension Flutter dans VS Code

1. Ouvre VS Code
2. Extensions (Ctrl+Shift+X)
3. Cherche "Flutter" — installe l'extension officielle de flutter.dev
4. Elle installe automatiquement l'extension Dart

Avec cette extension, tu as : autocomplétion, hot reload intégré, débogage, et un widget inspector pour visualiser l'arborescence de l'UI.

---

## Comprendre ce qui se passe au lancement

Quand tu lances `flutter run`, voici la chaîne :

```
1. Flutter compile lib/main.dart → bytecode Dart
2. Le bytecode est packagé avec le Flutter Engine dans un APK
3. L'APK est installé sur l'émulateur
4. Android lance MainActivity.kt (notre point d'entrée natif)
5. MainActivity démarre le Flutter Engine
6. Flutter Engine exécute main.dart → l'app s'affiche
```

Le fichier `lib/main.dart` ressemble à ça dans Rookolab :

```dart
void main() {
  runApp(
    ProviderScope(        // initialise Riverpod (state management)
      child: RookolabApp(),
    ),
  );
}

class RookolabApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rookolab',
      theme: AppTheme.light,    // notre thème light (lib/core/theme/)
      darkTheme: AppTheme.dark, // notre thème dark
      routerConfig: appRouter,  // nos routes (lib/core/router/)
    );
  }
}
```

Trois lignes qui font beaucoup : elles initialisent Riverpod, appliquent la charte Rookolab, et configurent la navigation. Tout le reste de l'app découle de là.

---

**Prochain fichier →** `../01_flutter_basics/01_dart_for_js_devs.md`
