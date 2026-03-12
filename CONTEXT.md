# Rookolab — Contexte projet pour Claude

## Rôles
- **Claude** : chef produit + dev principal
- **Utilisateur** : product owner / reviewer — valide les décisions, ne code pas

---

## Ce qu'est Rookolab

App Android de lecture, édition et exécution de notebooks Jupyter (.ipynb).
Positionnement : le Juno (iOS) d'Android. UI premium, UX simple, charte graphique forte.
Différenciateur principal : qualité visuelle + UX mobile-native vs Termux/Pydroid.

---

## Charte graphique — NON NÉGOCIABLE

```
Bleu   #1B8FFF   — accent principal, cellules code, bouton Run
Orange #F37726   — outputs / résultats / graphiques
Vert   #00BC7D   — markdown / kernel actif / succès
Noir   #000000   — tout le texte en light mode, sans exception
Blanc  #FFFFFF   — fond light mode
```

**Règles absolues :**
- Jamais de texte blanc sur fond blanc
- Jamais de texte de couleur brand (bleu/orange/vert) pour du texte courant
- Dark mode : fond #111111, surfaces #1A1A1A, cellule active #0D2540
- Direction UI validée : B (coloré structuré) — chaque type de cellule a sa couleur

---

## Stack technique validé

| Couche | Technologie | Statut |
|--------|-------------|--------|
| UI | Flutter 3.x + Dart | ✅ validé |
| State | Riverpod 2.x | ✅ validé |
| Navigation | go_router | ✅ validé |
| Rendu outputs | flutter_inappwebview | ✅ validé |
| Markdown | flutter_markdown | ✅ validé |
| LaTeX | flutter_math_fork | ✅ validé |
| Code editor | flutter_code_editor | ✅ validé |
| Storage local | sqflite | ✅ validé |
| Cloud | Google Drive API | ✅ validé (v1) |
| Runtime Python | Chaquopy 17 (module Kotlin isolé) | ✅ validé (Pro) |
| Monétisation | RevenueCat | ✅ validé |
| GitHub sync | GitHub API | 🔜 v2 |

**Décision clé :** Flutter pour toute l'UI + module Kotlin natif isolé (~200 lignes) uniquement pour Chaquopy. Pas de Kotlin natif pur.

---

## Architecture du projet

```
rookolab/
├── android/
│   └── app/src/main/
│       ├── kotlin/com/rookolab/
│       │   ├── MainActivity.kt
│       │   ├── PythonKernelPlugin.kt   ← Platform Channel Flutter↔Kotlin
│       │   └── ChaquopyBridge.kt       ← exécute Python via Chaquopy
│       └── python/
│           ├── kernel_runner.py
│           └── output_formatter.py
├── lib/
│   ├── core/
│   │   ├── theme/                      ← app_colors, app_theme, app_typography
│   │   ├── router/                     ← app_router (go_router)
│   │   └── storage/                    ← local_db (sqflite), file_repository
│   ├── features/
│   │   ├── home/                       ← écran d'accueil
│   │   ├── files/                      ← vue fichiers (local/Drive/GitHub)
│   │   ├── notebook/
│   │   │   ├── viewer/                 ← affichage cellules
│   │   │   ├── editor/                 ← édition cellules
│   │   │   └── executor/               ← exécution Python (Pro)
│   │   ├── onboarding/
│   │   └── settings/                   ← réglages + paywall Pro
│   └── main.dart
├── learn/                              ← documentation d'apprentissage
└── CONTEXT.md                          ← ce fichier
```

**Convention :** feature-first. Chaque feature = dossier autonome avec `*_screen.dart` + `*_provider.dart`. Les features ne se connaissent pas — elles passent par `core/`.

---

## Écrans validés (design finalisé)

| Écran | Statut | Notes |
|-------|--------|-------|
| Accueil | ✅ validé | Notebooks récents + actions rapides + bottom nav |
| Vue fichiers | ✅ validé | Onglets Local/Drive/GitHub + filtres + FAB + bottom sheet contextuel |
| Vue notebook | ✅ validé | Toolbar + cellules colorées + keyboard strip |
| Onboarding | ✅ validé | 3 écrans : bienvenue → import → prêt |
| Settings | 🔜 à faire | |
| Paywall Pro | 🔜 à faire | |

Light mode et dark mode validés pour tous les écrans ci-dessus.

---

## Icône app

Variante A validée : grille 2×2 sur fond #111111
- Carré haut-gauche : #1B8FFF (plein)
- Carré haut-droite : #1B8FFF (opacity 0.35)
- Carré bas-gauche : #00BC7D
- Carré bas-droite : #F37726
- Border radius : rx=4 sur chaque carré

---

## Modèle freemium

**Gratuit :** lecture, édition Markdown + code, fichiers locaux, Google Drive (lecture)
**Pro (abonnement) :** exécution Python locale, kernel distant, Drive écriture, GitHub sync
- Prix : 3,99€/mois ou 29,99€/an
- Géré via RevenueCat
- Entitlement ID : `pro`
- Product IDs : `rookolab_pro_monthly`, `rookolab_pro_yearly`

---

## État d'avancement

| Phase | Statut |
|-------|--------|
| Design system | ✅ complet |
| Dossier learn/ | ✅ complet (27 fichiers) |
| Structure repo | ✅ définie |
| Code Flutter | 🔜 à démarrer |
| Module Kotlin/Chaquopy | 🔜 à démarrer |
| Tests | 🔜 à planifier |
| Play Store | 🔜 à planifier |

---

## Conventions de code

- **Dart :** camelCase variables/fonctions, PascalCase classes, snake_case fichiers
- **Widgets :** `ConsumerWidget` par défaut (Riverpod), `StatelessWidget` si pas de provider, `StatefulWidget` évité sauf état vraiment local
- **Couleurs :** toujours `AppColors.blue` — jamais `Color(0xFF1B8FFF)` en dur dans les widgets
- **Texte :** toujours `AppTypography.*` — jamais de `TextStyle` inline avec des valeurs arbitraires
- **Imports :** relatifs pour les fichiers du même package (`../core/theme/app_colors.dart`)
- **Commentaires :** en français pour la logique métier, en anglais pour la doc technique Dart

---

## Package name
`com.rookolab`

## Nom de l'app
Rookolab

---

*Ce fichier est la source de vérité du projet. Mis à jour à chaque décision majeure.*
