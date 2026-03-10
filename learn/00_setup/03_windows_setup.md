# Installer Flutter + Android Studio sur Windows

Suis ces étapes dans l'ordre. Compte environ 1h pour tout installer.

---

## 1. Installer Git

Si tu n'as pas Git :

1. Va sur https://git-scm.com/download/win
2. Télécharge et installe avec les options par défaut
3. Vérifie dans un terminal PowerShell :

```powershell
git --version
# git version 2.x.x
```

---

## 2. Installer Flutter SDK

1. Va sur https://flutter.dev/docs/get-started/install/windows
2. Télécharge le fichier `.zip` Flutter (ex: `flutter_windows_3.x.x-stable.zip`)
3. Extrais dans `C:\flutter` — **pas** dans `C:\Program Files` (problèmes de permissions)

### Ajouter Flutter au PATH

1. Cherche "Variables d'environnement" dans le menu Démarrer
2. Clique sur "Variables d'environnement..."
3. Dans "Variables système", trouve `Path` → Modifier
4. Ajoute une nouvelle entrée : `C:\flutter\bin`
5. OK, OK, OK — puis **redémarre** ton terminal

### Vérifier

```powershell
flutter --version
# Flutter 3.x.x • channel stable
```

---

## 3. Installer Android Studio

1. Va sur https://developer.android.com/studio
2. Télécharge et installe Android Studio
3. Au premier lancement, l'assistant d'installation démarre automatiquement

### Dans l'assistant d'installation Android Studio

Coche bien ces composants :
- ✅ Android SDK
- ✅ Android SDK Platform (API 34 minimum)
- ✅ Android Virtual Device

Laisse le chemin d'installation par défaut (`C:\Users\TON_NOM\AppData\Local\Android\Sdk`).

### Accepter les licences Android

Dans un terminal PowerShell :

```powershell
flutter doctor --android-licenses
# Réponds "y" à chaque question
```

---

## 4. Configurer un émulateur Android

Dans Android Studio :

1. Menu → Tools → Device Manager
2. Clique "Create Virtual Device"
3. Choisis **Pixel 7** (ou similaire)
4. Sélectionne une image système **API 34** (télécharge si nécessaire)
5. Finish

Pour lancer l'émulateur : clique le bouton ▶ à côté du device.

> **Astuce Windows :** si l'émulateur est lent, active la virtualisation matérielle dans le BIOS (option Intel VT-x ou AMD-V). Android Studio t'avertira si elle est désactivée.

---

## 5. Cloner Rookolab

```powershell
git clone https://github.com/ton-org/rookolab.git
cd rookolab
flutter pub get
```

`flutter pub get` télécharge toutes les dépendances listées dans `pubspec.yaml`.

---

## 6. Vérifier avec flutter doctor

```powershell
flutter doctor
```

Résultat attendu :

```
[✓] Flutter (Channel stable, 3.x.x)
[✓] Windows version
[✓] Android toolchain - develop for Android devices
[✓] Android Studio (version 2023.x)
[✓] Connected device (1 available)
```

Si une ligne est en `[!]` ou `[✗]`, le message te dit exactement quoi faire.

---

## Problèmes fréquents sur Windows

**`flutter` n'est pas reconnu comme commande**
→ Le PATH n'est pas bien configuré. Redémarre le terminal après avoir modifié les variables d'environnement.

**Android SDK non trouvé**
→ Dans Android Studio : File → Settings → Appearance & Behavior → System Settings → Android SDK. Vérifie que le chemin est correct.

**Émulateur ne démarre pas**
→ Active la virtualisation dans le BIOS, ou utilise un device physique Android branché en USB avec le débogage USB activé.

---

**Prochain fichier →** `04_first_run.md`
