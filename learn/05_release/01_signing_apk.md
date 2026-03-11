# Signer l'APK — étape obligatoire avant le Play Store

Android refuse d'installer une app non signée. La signature prouve que l'APK vient bien de toi et pas d'un tiers.

---

## Ce qu'est un keystore

Un keystore est un fichier `.jks` qui contient ta clé de signature privée. Tu en as besoin pour :
- Publier sur le Play Store
- Mettre à jour l'app (Google vérifie que les mises à jour viennent du même keystore)

**⚠️ Si tu perds ton keystore, tu ne peux plus mettre à jour ton app sur le Play Store. Garde-le dans un endroit sûr.**

---

## Créer le keystore sur Windows

Dans PowerShell, `keytool` est inclus avec le JDK installé par Android Studio :

```powershell
# Trouver keytool
& "$env:LOCALAPPDATA\Android\Sdk\ndk\*\toolchains\llvm\*\bin\keytool.exe"

# En général, keytool est dans le JDK d'Android Studio
$jdkPath = "C:\Program Files\Android\Android Studio\jbr\bin"
& "$jdkPath\keytool.exe" -genkey -v `
  -keystore rookolab-release.jks `
  -alias rookolab `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000
```

Le terminal te demande :
- Un mot de passe pour le keystore
- Ton nom, organisation, ville, pays
- Un mot de passe pour la clé (peut être le même)

Ça crée `rookolab-release.jks` dans le dossier courant.

---

## Configurer Flutter pour signer

### 1. Créer `android/key.properties`

```properties
storePassword=TON_MOT_DE_PASSE_KEYSTORE
keyPassword=TON_MOT_DE_PASSE_CLE
keyAlias=rookolab
storeFile=../rookolab-release.jks
```

Mets `rookolab-release.jks` à la racine du projet (à côté de `android/`).

### 2. Ajouter `key.properties` au `.gitignore`

```gitignore
# .gitignore — NE JAMAIS committer ces fichiers
android/key.properties
*.jks
*.keystore
```

**Ne commit jamais ton keystore ni tes mots de passe.**

### 3. Modifier `android/app/build.gradle`

```groovy
// Lire key.properties
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ?
                      file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
        }
    }
}
```

---

## Builder l'APK de release

```powershell
# App Bundle pour le Play Store (recommandé)
flutter build appbundle --release

# APK signé pour distribution directe
flutter build apk --release
```

Les fichiers générés :
- `build/app/outputs/bundle/release/app-release.aab` — pour le Play Store
- `build/app/outputs/flutter-apk/app-release.apk` — pour distribution directe

---

## Vérifier la signature

```powershell
$jdkPath = "C:\Program Files\Android\Android Studio\jbr\bin"
& "$jdkPath\keytool.exe" -printcert `
  -jarfile build/app/outputs/flutter-apk/app-release.apk
```

Tu verras les infos du certificat — vérifie que c'est bien le bon alias et la bonne date d'expiration.

---

**Prochain fichier →** `02_play_store.md`
