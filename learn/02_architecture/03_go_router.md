# Navigation avec go_router

---

## Pourquoi un router ?

Sur mobile, naviguer entre écrans = empiler et dépiler des écrans sur une pile. Flutter a un système de navigation natif (`Navigator`) mais il devient vite verbeux. `go_router` simplifie ça avec une approche déclarative basée sur des URLs — comme React Router.

---

## Les routes de Rookolab

Fichier : `lib/core/router/app_router.dart`

```dart
final appRouter = GoRouter(
  initialLocation: '/onboarding',  // premier écran au lancement
  redirect: (context, state) {
    // Si l'onboarding est déjà fait, aller à /home
    final onboardingDone = prefs.getBool('onboarding_done') ?? false;
    if (!onboardingDone) return '/onboarding';
    if (state.location == '/onboarding') return '/home';
    return null; // pas de redirect
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => OnboardingScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => HomeScreen(),
    ),
    GoRoute(
      path: '/files',
      builder: (context, state) => FilesScreen(),
    ),
    GoRoute(
      path: '/notebook/:path',   // :path = paramètre dynamique
      builder: (context, state) {
        final path = state.pathParameters['path']!;
        return NotebookScreen(notebookPath: Uri.decodeComponent(path));
      },
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => SettingsScreen(),
    ),
  ],
);
```

---

## Naviguer dans le code

```dart
// Aller à l'écran fichiers
context.go('/files');

// Ouvrir un notebook — le path est encodé pour l'URL
context.go('/notebook/${Uri.encodeComponent(notebookPath)}');

// Revenir en arrière
context.pop();

// Aller à /home en effaçant tout l'historique
context.go('/home');

// Pousser un écran par-dessus (garde l'historique)
context.push('/settings');
```

---

## Deep links

`go_router` gère les deep links Android automatiquement. Si un utilisateur clique sur un lien `rookolab://notebook/...` depuis une autre app (email, Drive), Rookolab s'ouvre directement sur le notebook.

Configuration dans `AndroidManifest.xml` :

```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="rookolab" />
</intent-filter>
```

---

## La bottom navigation

La navigation par onglets (Accueil / Fichiers / Réglages) est gérée par un `ShellRoute` qui enveloppe les trois écrans :

```dart
ShellRoute(
  builder: (context, state, child) {
    return RookolabScaffold(child: child); // scaffold avec bottom nav
  },
  routes: [
    GoRoute(path: '/home',     builder: (_, __) => HomeScreen()),
    GoRoute(path: '/files',    builder: (_, __) => FilesScreen()),
    GoRoute(path: '/settings', builder: (_, __) => SettingsScreen()),
  ],
)
```

`RookolabScaffold` contient la bottom nav. Quand on change d'onglet, seul `child` change — la bottom nav reste en place.

---

**Prochain fichier →** `04_repository_pattern.md`
