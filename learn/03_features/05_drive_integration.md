# Intégration Google Drive

L'utilisateur peut ouvrir, sauvegarder et synchroniser ses notebooks directement depuis Drive. Voici comment ça marche.

---

## Le flux complet

```
1. Utilisateur tape "Drive" dans les onglets sources
2. Rookolab demande l'autorisation Google (OAuth2)
3. L'utilisateur choisit son compte dans le popup Google
4. Rookolab reçoit un token d'accès
5. On liste les fichiers .ipynb via l'API Drive
6. L'utilisateur ouvre un notebook — on le télécharge
7. Les modifications sont sauvegardées sur Drive
```

---

## OAuth2 sur Android

On n'implémente pas OAuth2 manuellement — c'est complexe et sensible. On utilise `google_sign_in` :

```dart
// pubspec.yaml
dependencies:
  google_sign_in: ^6.2.0
  googleapis: ^13.0.0       // client API Google officiel
```

### Configuration Android

Dans `android/app/src/main/res/values/strings.xml` :

```xml
<resources>
  <string name="default_web_client_id">TON_CLIENT_ID.apps.googleusercontent.com</string>
</resources>
```

Le `CLIENT_ID` vient de Google Cloud Console — tu crées un projet, actives l'API Drive, et télécharges les credentials.

### Connexion

```dart
// lib/features/files/drive_import.dart
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

class DriveService {
  final _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveReadonlyScope],
    // driveReadonlyScope pour la v1 — on demande le minimum
    // driveFileScope pour la v2 (écriture)
  );

  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;

  Future<bool> signIn() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser == null) return false;

      final authHeaders = await _currentUser!.authHeaders;
      final client = GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(client);
      return true;
    } catch (e) {
      debugPrint('Drive sign in error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
  }

  bool get isConnected => _currentUser != null && _driveApi != null;
}

// Petit client HTTP qui ajoute les headers d'auth à chaque requête
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}
```

---

## Lister les notebooks Drive

```dart
// lib/core/storage/drive_file_repository.dart
class DriveFileRepository implements FileRepository {
  final drive.DriveApi _api;

  DriveFileRepository(this._api);

  @override
  Future<List<NotebookFile>> listNotebooks() async {
    final result = await _api.files.list(
      // Filtre : seulement les .ipynb, pas dans la corbeille
      q: "name contains '.ipynb' and trashed = false",
      // Champs qu'on veut récupérer — moins de données = plus rapide
      $fields: 'files(id, name, modifiedTime, size)',
      orderBy: 'modifiedTime desc',
      pageSize: 100,
    );

    return (result.files ?? []).map((f) => NotebookFile(
      name: f.name ?? 'Sans nom',
      path: 'drive://${f.id}',  // id Drive comme chemin virtuel
      modifiedAt: f.modifiedTime ?? DateTime.now(),
      driveId: f.id,
    )).toList();
  }

  @override
  Future<String> readNotebook(String path) async {
    // path = 'drive://FILE_ID'
    final fileId = path.replaceFirst('drive://', '');
    final media = await _api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    // Lire le stream et convertir en String
    final bytes = <int>[];
    await for (final chunk in media.stream) {
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  @override
  Future<void> saveNotebook(String path, Notebook notebook) async {
    final fileId = path.replaceFirst('drive://', '');
    final content = jsonEncode(notebook.toJson());
    final bytes = utf8.encode(content);

    await _api.files.update(
      drive.File(),
      fileId,
      uploadMedia: drive.Media(
        Stream.value(bytes),
        bytes.length,
        contentType: 'application/json',
      ),
    );
  }
}
```

---

## Le provider Drive

```dart
// lib/features/files/files_provider.dart
final driveServiceProvider = Provider<DriveService>((ref) => DriveService());

final driveConnectedProvider = StateProvider<bool>((ref) => false);

// Action de connexion — appelée quand l'utilisateur tape l'onglet Drive
Future<void> connectDrive(WidgetRef ref) async {
  final service = ref.read(driveServiceProvider);
  final connected = await service.signIn();
  ref.read(driveConnectedProvider.notifier).state = connected;

  if (connected) {
    // Recharger la liste des fichiers avec le repo Drive
    ref.read(filesProvider.notifier).loadFiles(FilesSource.drive);
  }
}
```

---

## Ce que l'utilisateur voit

Dans la vue fichiers, l'onglet "Drive" :
- Si non connecté → bouton "Connecter Google Drive" → ouvre le popup OAuth Google
- Si connecté → liste des notebooks Drive avec le même design que les fichiers locaux
- Un badge subtil indique que le fichier vient de Drive

On ne fait jamais apparaître de tokens ou d'URLs d'API à l'utilisateur.

---

## Sécurité — ce qu'on demande comme permissions

Pour la v1, on demande uniquement `driveReadonlyScope` — lecture seule. L'utilisateur sait que Rookolab ne peut pas modifier ses autres fichiers Drive.

Pour la v2 (écriture), on upgradea vers `driveFileScope` qui limite l'accès aux fichiers **créés par Rookolab** uniquement. Pas d'accès à tous les fichiers Drive de l'utilisateur.

---

**Prochain fichier →** `../04_android_native/01_kotlin_bridge.md`
