# Platform Channels — le bridge Flutter ↔ Kotlin

Flutter tourne dans son propre moteur d'exécution. Pour appeler du code Android natif (Kotlin), il faut un "pont" — les Platform Channels.

---

## Le concept

```
Flutter (Dart)                    Android (Kotlin)
     │                                   │
     │  MethodChannel.invokeMethod()     │
     │ ─────────────────────────────→    │
     │                           handler appelé
     │                                   │
     │        résultat retourné          │
     │ ←─────────────────────────────    │
     │                                   │
```

Les deux côtés s'accordent sur un nom de canal (`"com.rookolab/python_kernel"`) et des noms de méthodes (`"executeCell"`, `"interruptKernel"`).

---

## Côté Dart — appeler Kotlin depuis Flutter

```dart
// lib/features/notebook/executor/kernel_local.dart

class LocalKernelService {
  // Le canal doit correspondre exactement à ce qui est déclaré en Kotlin
  static const _channel = MethodChannel('com.rookolab/python_kernel');

  /// Exécute le code d'une cellule et retourne les outputs
  Future<List<Map<String, dynamic>>> executeCell(String code) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'executeCell',
        {'code': code},
      );
      return result?.cast<Map<String, dynamic>>() ?? [];
    } on PlatformException catch (e) {
      // Erreur côté Kotlin — ex: Chaquopy non initialisé
      throw KernelException(e.message ?? 'Erreur kernel inconnue');
    }
  }

  /// Interrompt l'exécution en cours (Ctrl+C)
  Future<void> interruptKernel() async {
    await _channel.invokeMethod('interruptKernel');
  }

  /// Installe un package Python (pip install)
  Future<bool> installPackage(String packageName) async {
    final success = await _channel.invokeMethod<bool>(
      'installPackage',
      {'package': packageName},
    );
    return success ?? false;
  }

  /// Vérifie que Chaquopy est prêt
  Future<bool> isReady() async {
    return await _channel.invokeMethod<bool>('isReady') ?? false;
  }
}
```

---

## Côté Kotlin — recevoir les appels de Flutter

```kotlin
// android/app/src/main/kotlin/com/rookolab/PythonKernelPlugin.kt

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodCall

class PythonKernelPlugin(private val flutterEngine: FlutterEngine) {

    companion object {
        const val CHANNEL = "com.rookolab/python_kernel"
    }

    private val bridge = ChaquopyBridge()

    fun register() {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isReady" -> {
                result.success(bridge.isInitialized)
            }

            "executeCell" -> {
                val code = call.argument<String>("code")
                if (code == null) {
                    result.error("INVALID_ARGS", "code est requis", null)
                    return
                }
                // Exécution dans un thread séparé — ne pas bloquer le main thread
                Thread {
                    try {
                        val outputs = bridge.execute(code)
                        result.success(outputs)
                    } catch (e: Exception) {
                        result.error("EXECUTION_ERROR", e.message, null)
                    }
                }.start()
            }

            "interruptKernel" -> {
                bridge.interrupt()
                result.success(null)
            }

            "installPackage" -> {
                val pkg = call.argument<String>("package")
                if (pkg == null) {
                    result.error("INVALID_ARGS", "package est requis", null)
                    return
                }
                Thread {
                    val success = bridge.installPackage(pkg)
                    result.success(success)
                }.start()
            }

            else -> result.notImplemented()
        }
    }
}
```

---

## Enregistrer le plugin dans MainActivity

```kotlin
// android/app/src/main/kotlin/com/rookolab/MainActivity.kt

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Enregistrer notre plugin Kotlin
        PythonKernelPlugin(flutterEngine).register()
    }
}
```

C'est tout ce que `MainActivity` fait — elle délègue tout à Flutter et enregistre les plugins natifs.

---

## Les règles des Platform Channels

**Types supportés** entre Dart et Kotlin :
| Dart | Kotlin |
|------|--------|
| `String` | `String` |
| `int` | `Int` / `Long` |
| `double` | `Double` |
| `bool` | `Boolean` |
| `List<T>` | `List<Any>` |
| `Map<K, V>` | `HashMap<Any, Any>` |
| `null` | `null` |

Pas d'objets complexes — tout doit être sérialisé en types primitifs ou en Map/List.

**Thread safety** : `result.success()` et `result.error()` doivent être appelés sur le main thread Android. Si on fait du travail en background (comme l'exécution Python), on utilise `runOnUiThread {}` :

```kotlin
Thread {
    val outputs = bridge.execute(code)
    runOnUiThread {
        result.success(outputs)
    }
}.start()
```

---

**Prochain fichier →** `02_chaquopy_setup.md`
