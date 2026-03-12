# Le système de thème Rookolab

La charte graphique définie au design (couleurs, typographie, dark mode) est implémentée ici.

---

## app_colors.dart

```dart
// lib/core/theme/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  // Couleurs brand — immuables, définies une seule fois
  static const blue   = Color(0xFF1B8FFF);
  static const orange = Color(0xFFF37726);
  static const green  = Color(0xFF00BC7D);
  static const black  = Color(0xFF000000);

  // Surfaces light
  static const surfaceLight       = Color(0xFFFFFFFF);
  static const surfaceSecLight    = Color(0xFFF7F7F7);
  static const surfaceActiveLight = Color(0xFFEDF6FF); // cellule active

  // Surfaces dark
  static const surfaceDark       = Color(0xFF111111);
  static const surfaceSecDark    = Color(0xFF1A1A1A);
  static const surfaceActiveDark = Color(0xFF0D2540); // cellule active dark

  // Bordures
  static const borderLight = Color(0xFFE0E0E0);
  static const borderDark  = Color(0xFF2A2A2A);

  // Texte — toujours noir/blanc, jamais de couleur brand pour le texte courant
  static const textLight   = Color(0xFF000000);
  static const textDark    = Color(0xFFFFFFFF);
  static const textMuted   = Color(0xFF666666);   // secondaire light
  static const textMutedDk = Color(0xFFAAAAAA);   // secondaire dark
}
```

Pas de couleurs en dur dans les widgets — toujours `AppColors.blue`, jamais `Color(0xFF1B8FFF)`. Si la couleur brand change, on change une seule ligne.

---

## app_theme.dart

Flutter utilise `ThemeData` pour définir l'apparence globale de l'app. Plutôt que de surcharger chaque widget, on définit les valeurs par défaut ici :

```dart
// lib/core/theme/app_theme.dart
class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      primary: AppColors.blue,
      secondary: AppColors.green,
      tertiary: AppColors.orange,
      surface: AppColors.surfaceLight,
      onSurface: AppColors.textLight,
    ),
    scaffoldBackgroundColor: AppColors.surfaceLight,
    dividerColor: AppColors.borderLight,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surfaceLight,
      foregroundColor: AppColors.textLight,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppTypography.appBarTitle,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceLight,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: AppColors.textMuted,
    ),
    textTheme: AppTypography.textTheme(Brightness.light),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary: AppColors.blue,
      secondary: AppColors.green,
      tertiary: AppColors.orange,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.textDark,
    ),
    scaffoldBackgroundColor: AppColors.surfaceDark,
    dividerColor: AppColors.borderDark,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surfaceDark,
      foregroundColor: AppColors.textDark,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceDark,
      selectedItemColor: AppColors.blue,
      unselectedItemColor: Color(0xFF555555),
    ),
    textTheme: AppTypography.textTheme(Brightness.dark),
  );
}
```

---

## app_typography.dart

```dart
// lib/core/theme/app_typography.dart
class AppTypography {
  // Tailles de base
  static const _fontFamily = 'Inter'; // ou system font

  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );

  static const bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );

  static const labelSmall = TextStyle(
    fontSize: 9,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.06,
  );

  static const h1 = TextStyle(fontSize: 22, fontWeight: FontWeight.w500);
  static const h2 = TextStyle(fontSize: 18, fontWeight: FontWeight.w500);
  static const h3 = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);

  // Monospace pour le code
  static const code = TextStyle(
    fontFamily: 'JetBrainsMono',  // bundlé dans assets/
    fontSize: 12,
    height: 1.7,
  );

  static const appBarTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );

  static TextTheme textTheme(Brightness brightness) {
    final color = brightness == Brightness.light
        ? AppColors.textLight
        : AppColors.textDark;
    return TextTheme(
      bodyMedium: body.copyWith(color: color),
      bodySmall: bodySmall.copyWith(color: color),
      labelMedium: label.copyWith(color: color),
    );
  }
}
```

---

## Utiliser le thème dans un widget

```dart
// Accéder au thème courant (light ou dark selon les réglages système)
final theme = Theme.of(context);
final colorScheme = theme.colorScheme;

// Couleur de surface qui s'adapte automatiquement
Container(color: colorScheme.surface)

// Texte qui s'adapte automatiquement
Text('Rookolab', style: theme.textTheme.bodyMedium)

// Couleur brand — toujours la même, peu importe le mode
Container(color: AppColors.blue)
```

La règle : pour les couleurs qui changent entre light et dark (fond, texte), on utilise `Theme.of(context)`. Pour les couleurs brand fixes (bleu, orange, vert), on utilise `AppColors` directement.

---

**Prochain fichier →** `04_file_management.md`
