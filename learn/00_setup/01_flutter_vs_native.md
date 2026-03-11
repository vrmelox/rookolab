# Flutter vs développement natif — pourquoi Flutter pour Rookolab

## Le problème du développement mobile

Contrairement au web où un seul navigateur lit ton HTML/CSS/JS, il existe deux plateformes mobiles majeures avec des langages, des outils et des conventions complètement différents :

| | Android | iOS |
|---|---|---|
| Langage | Kotlin / Java | Swift / Objective-C |
| UI Framework | Jetpack Compose | SwiftUI |
| IDE | Android Studio | Xcode (Mac uniquement) |

Sans Flutter, faire une app pour les deux plateformes = deux projets distincts, deux équipes, deux fois le travail.

---

## Ce qu'est Flutter

Flutter est un framework créé par Google qui permet d'écrire **une seule codebase** en Dart et de compiler vers Android, iOS, web et desktop.

La clé : Flutter ne s'appuie **pas** sur les composants UI natifs de chaque plateforme. Il dessine lui-même chaque pixel via son moteur graphique Skia/Impeller. C'est pour ça que l'UI est identique sur Android et iOS — et c'est pour ça que la charte Rookolab (nos couleurs, nos cellules, notre design) s'implémente exactement comme on l'a conçue.

```
Ton code Dart
     ↓
Flutter Engine (C++)
     ↓
Skia / Impeller (dessin GPU)
     ↓
Écran Android / iOS
```

---

## Pourquoi pas Kotlin natif pur ?

On a évalué les deux options. Kotlin natif a un avantage réel : l'intégration Android est totale, sans couche d'abstraction. C'est important pour Rookolab parce qu'on embarque un runtime Python (Chaquopy) qui tourne directement sur Android.

Mais Rookolab est une **app UI-first**. La qualité visuelle est notre différenciateur principal face à Termux et Pydroid. Flutter gagne sur ce terrain sans discussion.

**Notre décision : Flutter pour toute l'UI + un module Kotlin isolé uniquement pour Chaquopy.**

Le module Kotlin fait ~200 lignes. Tout le reste est en Dart.

---

## Ce que Dart ressemble

Si tu viens de JavaScript/TypeScript ou Python, Dart te semblera familier :

```dart
// Dart
void main() {
  var name = 'Rookolab';
  print('Hello from $name');
}
```

```javascript
// JavaScript équivalent
function main() {
  const name = 'Rookolab';
  console.log(`Hello from ${name}`);
}
```

Dart est typé statiquement (comme TypeScript), orienté objet, et compilé en code natif ARM. Pas de runtime à installer sur le téléphone — l'app est autonome.

---

## Fichiers concernés dans Rookolab

- `pubspec.yaml` — le `package.json` de Flutter. Liste les dépendances.
- `lib/main.dart` — le point d'entrée de l'app.
- `android/` — le projet Android natif. On y touche peu sauf pour Chaquopy.

**Prochain fichier →** `02_project_structure.md`
