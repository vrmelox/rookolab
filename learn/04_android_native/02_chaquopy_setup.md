# Configurer Chaquopy — Python embarqué dans l'APK

Chaquopy est un SDK Android qui embarque un interpréteur Python directement dans l'app. Pas de serveur, pas d'internet requis pour exécuter du code.

---

## Ce que Chaquopy fait

```
APK Rookolab
├── code Flutter (UI)
├── code Kotlin (bridge)
└── Chaquopy
    ├── Python 3.11 interpreter (ARM64, ~8MB)
    ├── stdlib Python complète
    └── packages bundlés
        ├── numpy
        ├── pandas
        └── matplotlib
```

Quand l'utilisateur tape "Run", Chaquopy démarre l'interpréteur Python, exécute le code, et retourne les outputs à Kotlin qui les passe à Flutter.

---

## Configuration Gradle

```groovy
// android/build.gradle — niveau projet
buildscript {
    repositories {
        google()
        mavenCentral()
        maven { url "https://chaquo.com/maven" }  // ← repo Chaquopy
    }
    dependencies {
        classpath "com.android.tools.build:gradle:8.2.0"
        classpath "com.chaquo.python:gradle:17.0.0"  // ← plugin Chaquopy
    }
}
```

```groovy
// android/app/build.gradle — niveau module
plugins {
    id 'com.android.application'
    id 'kotlin-android'
    id 'com.chaquo.python'  // ← activer Chaquopy pour ce module
}

android {
    defaultConfig {
        // Architecture ARM64 uniquement pour garder l'APK léger
        // armeabi-v7a pour les vieux appareils si nécessaire
        ndk {
            abiFilters "arm64-v8a"
        }

        python {
            // Version Python — 3.11 est la plus récente supportée
            version "3.11"

            // Packages bundlés dans l'APK
            // Attention : chaque package augmente la taille de l'APK
            pip {
                install "numpy"         // +10MB
                install "pandas"        // +12MB
                install "matplotlib"    // +8MB
                // scikit-learn         // +25MB — désactivé en v1, trop lourd
            }
        }
    }
}
```

---

## Initialiser Chaquopy au démarrage

Chaquopy doit être initialisé **avant** tout appel Python. On le fait dans `MainActivity` :

```kotlin
// android/app/src/main/kotlin/com/rookolab/MainActivity.kt
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Initialiser Chaquopy dès le démarrage de l'app
        if (!Python.isStarted()) {
            Python.start(AndroidPlatform(this))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PythonKernelPlugin(flutterEngine).register()
    }
}
```

---

## Où mettre les scripts Python

Les scripts Python bundlés vivent dans `android/app/src/main/python/`. Chaquopy les compile et les inclut dans l'APK.

```
android/app/src/main/python/
├── kernel_runner.py      ← orchestre l'exécution d'une cellule
└── output_formatter.py   ← formate les outputs pour Flutter
```

```python
# android/app/src/main/python/kernel_runner.py
import sys
import io
import traceback
import base64
from output_formatter import format_output

# Namespace persistant entre les cellules — simule un kernel Jupyter
_namespace = {}

def execute_cell(code: str) -> list:
    """
    Exécute du code Python et retourne une liste d'outputs
    compatibles avec le format Jupyter.
    """
    outputs = []

    # Capturer stdout (print())
    old_stdout = sys.stdout
    sys.stdout = io.StringIO()

    try:
        # exec() exécute le code dans notre namespace persistant
        # C'est ainsi que les variables persistent entre les cellules
        exec(compile(code, '<cell>', 'exec'), _namespace)

        # Récupérer ce qui a été printé
        stdout_output = sys.stdout.getvalue()
        if stdout_output:
            outputs.append({
                'output_type': 'stream',
                'name': 'stdout',
                'text': stdout_output,
            })

        # Récupérer la dernière expression évaluée (comme Jupyter)
        last_expr = _get_last_expression(code)
        if last_expr is not None:
            result = eval(last_expr, _namespace)
            if result is not None:
                outputs.append(format_output(result))

    except Exception:
        # Erreur Python — on capture le traceback complet
        outputs.append({
            'output_type': 'error',
            'ename': type(sys.exc_info()[1]).__name__,
            'evalue': str(sys.exc_info()[1]),
            'traceback': traceback.format_exc().splitlines(),
        })
    finally:
        sys.stdout = old_stdout

    return outputs


def _get_last_expression(code: str) -> str | None:
    """
    Retourne la dernière ligne si c'est une expression
    (pas une assignation, pas un import, pas une définition).
    """
    lines = [l for l in code.strip().splitlines() if l.strip()]
    if not lines:
        return None
    last = lines[-1].strip()
    # Si la dernière ligne est une expression simple (pas une assignation)
    if not any(last.startswith(kw) for kw in
               ['import', 'from', 'def', 'class', 'for', 'while',
                'if', 'try', 'with', 'return', '#']):
        if '=' not in last or last.startswith('('):
            return last
    return None
```

```python
# android/app/src/main/python/output_formatter.py
import base64
import io

def format_output(value) -> dict:
    """
    Convertit une valeur Python en format d'output Jupyter.
    Gère le texte, les DataFrames pandas, et les figures Matplotlib.
    """
    # Figure Matplotlib → image PNG base64
    try:
        import matplotlib.pyplot as plt
        if hasattr(value, 'savefig') or isinstance(value, plt.Figure):
            buf = io.BytesIO()
            value.savefig(buf, format='png', bbox_inches='tight', dpi=150)
            buf.seek(0)
            img_data = base64.b64encode(buf.read()).decode('utf-8')
            plt.close('all')
            return {
                'output_type': 'display_data',
                'data': {'image/png': img_data},
            }
    except ImportError:
        pass

    # DataFrame pandas → HTML
    try:
        import pandas as pd
        if isinstance(value, pd.DataFrame):
            return {
                'output_type': 'execute_result',
                'data': {
                    'text/html': value.to_html(max_rows=20, classes='dataframe'),
                    'text/plain': [str(value)],
                },
            }
    except ImportError:
        pass

    # Valeur quelconque → repr()
    return {
        'output_type': 'execute_result',
        'data': {'text/plain': [repr(value)]},
    }
```

---

## Ce que Chaquopy ne peut PAS faire

- **Multiprocessing** : `multiprocessing` ne fonctionne pas sur Android (pas de `fork`). Utiliser `threading` à la place.
- **Packages avec extensions C non compilées pour ARM64** : PyTorch, TensorFlow ne sont pas supportés. scikit-learn oui.
- **pip install à la volée** : les packages doivent être listés dans `build.gradle` avant la compilation. On ne peut pas installer de nouveaux packages en runtime.

---

**Prochain fichier →** `03_chaquopy_bridge.md`
