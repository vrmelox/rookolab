# Garder l'APK léger malgré Python embarqué

Chaquopy + numpy + pandas + matplotlib, ça pèse. Voici comment on contrôle la taille de l'APK Rookolab.

---

## Estimation des tailles

| Composant | Taille APK |
|-----------|-----------|
| Flutter Engine | ~8MB |
| Code Dart compilé | ~2MB |
| Python 3.11 (ARM64) | ~8MB |
| numpy | ~10MB |
| pandas | ~12MB |
| matplotlib | ~8MB |
| **Total estimé** | **~48MB** |

C'est acceptable — la médiane des apps Android est ~40MB, et les apps data science de référence (Jupyter, VS Code) dépassent 100MB.

---

## Stratégie 1 — une seule architecture

Par défaut, Chaquopy compile pour toutes les architectures ARM. On cible uniquement ARM64 — ça couvre 95% des appareils Android modernes :

```groovy
// android/app/build.gradle
android {
    defaultConfig {
        ndk {
            // ARM64 uniquement — exclut les vieux appareils 32-bit
            abiFilters "arm64-v8a"
        }
    }
}
```

Ajouter `armeabi-v7a` double la taille du Python embarqué. Si on veut couvrir les vieux appareils plus tard, on utilisera les Android App Bundles qui livrent l'architecture appropriée à chaque appareil.

---

## Stratégie 2 — deux variantes d'APK

On crée deux variantes de build :

```groovy
// android/app/build.gradle
android {
    flavorDimensions "version"

    productFlavors {
        // Version légère — viewer + éditeur seulement, sans Python
        lite {
            dimension "version"
            applicationIdSuffix ".lite"
            versionNameSuffix "-lite"
        }

        // Version complète — avec Python pour l'exécution Pro
        full {
            dimension "version"
        }
    }
}

// Chaquopy seulement pour la version full
if (project.android.productFlavors.any { it.name == "full" }) {
    android.defaultConfig.python {
        version "3.11"
        pip {
            install "numpy"
            install "pandas"
            install "matplotlib"
        }
    }
}
```

Sur le Play Store, on publie d'abord la version `lite` (viewer/éditeur). La version `full` avec Python est téléchargée optionnellement quand l'utilisateur upgrades vers Pro.

---

## Stratégie 3 — Android App Bundle

Au lieu de publier un APK, on publie un **Android App Bundle (.aab)**. Le Play Store optimise automatiquement — chaque appareil ne télécharge que les ressources dont il a besoin (architecture CPU, densité d'écran, langue) :

```powershell
# Construire un App Bundle au lieu d'un APK
flutter build appbundle --release
```

L'`.aab` est ce que le Play Store exige depuis 2021. Flutter le supporte nativement.

---

## Stratégie 4 — compresser les assets

```groovy
// android/app/build.gradle
android {
    buildTypes {
        release {
            // Minification Kotlin
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'),
                          'proguard-rules.pro'
        }
    }
}
```

Et dans `proguard-rules.pro`, garder Chaquopy intact :

```
# Ne pas obfusquer Chaquopy
-keep class com.chaquo.python.** { *; }
-keep class com.chaquo.python.android.** { *; }
```

---

## Ce qu'on publie en v1

Pour la v1 (viewer + éditeur, pas d'exécution) :

- **Variante lite** sans Chaquopy
- APK estimé : ~12MB
- Taille Play Store (compressé) : ~8MB

L'exécution Python arrive en v2 avec la variante full et le paywall Pro.

---

**Prochain fichier →** `../05_release/01_signing_apk.md`
