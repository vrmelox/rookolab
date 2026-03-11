# Publier Rookolab sur le Play Store

---

## Prérequis

- Un compte Google Play Developer (~25$ one-time fee)
- L'`.aab` signé (voir `01_signing_apk.md`)
- Des screenshots et une description

---

## Créer l'app sur Play Console

1. Va sur https://play.google.com/console
2. "Créer une application"
3. Nom : **Rookolab**
4. Langue par défaut : français (ou anglais)
5. Type : Application
6. Catégorie : Productivité

---

## Les métadonnées à préparer

### Description courte (80 caractères max)
```
Lisez, éditez et exécutez vos notebooks Jupyter sur Android.
```

### Description complète (4000 caractères max)
```
Rookolab est le premier lecteur et éditeur de notebooks Jupyter 
conçu pour Android.

LIRE ET NAVIGUER
• Ouvrez vos fichiers .ipynb depuis le stockage local ou Google Drive
• Rendu Markdown, LaTeX et code avec coloration syntaxique
• Visualisez les outputs : graphiques Matplotlib, tableaux pandas, HTML

ÉDITER
• Modifiez vos cellules code et Markdown directement sur mobile
• Clavier enrichi avec les caractères fréquents : (), [], :, =, Tab
• Réorganisez vos cellules par glisser-déposer

EXÉCUTER (Pro)
• Exécutez du Python directement sur votre appareil, sans connexion
• numpy, pandas, matplotlib inclus
• Connectez-vous à votre serveur JupyterHub distant

Parfait pour les étudiants en data science, chercheurs et 
développeurs qui travaillent sur mobile.
```

### Screenshots requis

- 2 screenshots minimum pour téléphones
- Format : PNG ou JPEG, 16:9 ou 9:16
- Tailles recommandées : 1080×1920px

Prendre des screenshots de l'émulateur :

```powershell
# Via adb
adb exec-out screencap -p > screenshot.png
```

Ou directement dans l'émulateur Android Studio (bouton screenshot dans la barre latérale).

---

## Configurer `pubspec.yaml` avant le build

```yaml
# pubspec.yaml
name: rookolab
description: Lecteur et éditeur de notebooks Jupyter pour Android

# Version format : major.minor.patch+buildNumber
# Le buildNumber doit être incrémenté à chaque publication Play Store
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'
  flutter: '>=3.10.0'
```

À chaque mise à jour, incrementer le `+buildNumber` :
- `1.0.0+1` → première publication
- `1.0.0+2` → hotfix
- `1.1.0+3` → nouvelle feature

---

## Publication

Dans Play Console :

1. **Production** → "Créer une release"
2. Uploader l'`.aab` : `build/app/outputs/bundle/release/app-release.aab`
3. Notes de version (release notes)
4. "Examiner la release"
5. "Déployer en production"

La review Google prend généralement 1 à 3 jours pour une première publication.

---

## Politique de contenu à remplir

Play Console demande des déclarations sur :

- **Publicités** : Rookolab n'en affiche pas
- **Données collectées** : emails pour les comptes (si on implémente), aucune autre donnée
- **Public cible** : 13 ans et plus (data science = adultes)
- **Permissions** : justifier chaque permission déclarée dans le manifest

---

## Mises à jour

Pour publier une mise à jour :

```powershell
# 1. Incrémenter la version dans pubspec.yaml
# version: 1.0.1+2

# 2. Rebuilder
flutter build appbundle --release

# 3. Uploader le nouvel .aab dans Play Console
```

Le Play Store vérifie que le nouvel `.aab` est signé avec le même keystore que la version précédente. C'est pour ça qu'on ne perd jamais le keystore.

---

**Prochain fichier →** `03_revenuecat.md`
