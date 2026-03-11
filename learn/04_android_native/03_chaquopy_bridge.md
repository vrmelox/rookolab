# ChaquopyBridge — appeler Python depuis Kotlin

C'est la colle entre le Platform Channel Kotlin et l'interpréteur Python. Un fichier, ~80 lignes.

---

## Le fichier complet

```kotlin
// android/app/src/main/kotlin/com/rookolab/ChaquopyBridge.kt

import com.chaquo.python.Python
import com.chaquo.python.PyObject

class ChaquopyBridge {

    // L'interpréteur Python — initialisé une seule fois
    private val py: Python get() = Python.getInstance()

    // Le module kernel_runner.py
    private val kernelRunner: PyObject by lazy {
        py.getModule("kernel_runner")
    }

    val isInitialized: Boolean
        get() = Python.isStarted()

    /**
     * Exécute du code Python et retourne une liste d'outputs
     * au format Jupyter (List<Map<String, Any>>).
     */
    fun execute(code: String): List<Map<String, Any>> {
        // Appel Python : kernel_runner.execute_cell(code)
        val result = kernelRunner.callAttr("execute_cell", code)

        // Convertir le résultat Python en types Kotlin
        return result.asList().map { item ->
            item.asMap().mapKeys { it.key.toString() }
                        .mapValues { convertPyObject(it.value) }
        }
    }

    /**
     * Interrompt l'exécution en cours.
     * Chaquopy ne supporte pas l'interruption vraie — on reset le namespace.
     */
    fun interrupt() {
        try {
            kernelRunner.callAttr("reset_namespace")
        } catch (e: Exception) {
            // Silencieux — l'interruption est best-effort
        }
    }

    /**
     * Installe un package Python.
     * Note : sur Android avec Chaquopy, pip install ne fonctionne pas
     * en runtime. Cette méthode retourne toujours false en production.
     * Elle existe pour la compatibilité future.
     */
    fun installPackage(packageName: String): Boolean {
        return false // pip install non supporté en runtime — voir 02_chaquopy_setup.md
    }

    /**
     * Convertit un PyObject Python en type Kotlin natif.
     * Nécessaire car les Platform Channels ne comprennent que les types primitifs.
     */
    private fun convertPyObject(obj: PyObject): Any {
        return when {
            obj.toJava(String::class.java) != null  -> obj.toString()
            obj.toJava(Int::class.java) != null     -> obj.toInt()
            obj.toJava(Double::class.java) != null  -> obj.toDouble()
            obj.toJava(Boolean::class.java) != null -> obj.toBoolean()
            obj.isList()  -> obj.asList().map { convertPyObject(it) }
            obj.isDict()  -> obj.asMap()
                               .mapKeys { it.key.toString() }
                               .mapValues { convertPyObject(it.value) }
            else -> obj.toString()
        }
    }
}
```

---

## Le flux complet d'une exécution

```
Utilisateur tape "Run"
        ↓
Flutter : LocalKernelService.executeCell(code)
        ↓
MethodChannel.invokeMethod('executeCell', {'code': code})
        ↓
Kotlin : PythonKernelPlugin.handleMethodCall()
        ↓
Thread background → ChaquopyBridge.execute(code)
        ↓
Python : kernel_runner.execute_cell(code)
        ↓
exec(code, _namespace)  ← le code Python s'exécute
        ↓
Outputs collectés (stdout, résultats, erreurs)
        ↓
Retour Kotlin → convertPyObject() → List<Map>
        ↓
result.success(outputs) → main thread Android
        ↓
Flutter reçoit la List<Map>
        ↓
Riverpod : notebookProvider.notifier.updateOutputs()
        ↓
Widget reconstruit → outputs affichés
```

---

## Gestion du namespace persistant

Le namespace Python (`_namespace = {}`) persiste entre les cellules — exactement comme un kernel Jupyter. Si la cellule 1 définit `df = pd.read_csv(...)`, la cellule 2 peut utiliser `df.head()`.

Si l'utilisateur veut repartir de zéro, on expose un "Restart kernel" qui vide le namespace :

```python
# kernel_runner.py
def reset_namespace():
    global _namespace
    _namespace = {}
```

```dart
// Dans Flutter
Future<void> restartKernel() async {
  await _channel.invokeMethod('interruptKernel');
  // Le provider réinitialise aussi les execution_counts
  ref.read(notebookProvider.notifier).resetExecutionCounts();
}
```

---

## Déboguer le bridge

Si quelque chose ne fonctionne pas, Chaquopy redirige stdout/stderr Python vers Logcat :

```powershell
# Dans le terminal Windows — filtrer les logs Python
adb logcat -s python.stdout python.stderr
```

Tu verras exactement ce que Python imprime, y compris les tracebacks.

---

**Prochain fichier →** `04_apk_size.md`
