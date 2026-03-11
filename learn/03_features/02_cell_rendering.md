# Afficher les cellules — code, markdown, outputs

Une fois le notebook parsé, chaque cellule doit être rendue visuellement. C'est ici que la charte Rookolab prend vie.

---

## Le dispatcher de cellules

Le `ListView.builder` du notebook ne sait pas à l'avance quel type de cellule il va afficher. Un dispatcher choisit le bon widget :

```dart
// lib/features/notebook/viewer/notebook_screen.dart
Widget _buildCell(NotebookCell cell, bool isActive) {
  return switch (cell.type) {
    CellType.code     => CodeCellWidget(cell: cell, isActive: isActive),
    CellType.markdown => MarkdownCellWidget(cell: cell),
    CellType.raw      => RawCellWidget(cell: cell),
  };
}
```

---

## CodeCellWidget

```dart
// lib/features/notebook/viewer/cell_code_widget.dart
class CodeCellWidget extends ConsumerWidget {
  final NotebookCell cell;
  final bool isActive;

  const CodeCellWidget({required this.cell, required this.isActive});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref.read(activeCellProvider.notifier).state = cell.id,
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? AppColors.blue.withOpacity(0.08) : null,
          border: Border(
            bottom: BorderSide(color: AppColors.border, width: 0.5),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barre latérale — 4px si active, 3px sinon
            Container(
              width: isActive ? 4 : 3,
              color: AppColors.blue,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CellHeader(cell: cell, isActive: isActive),
                    const SizedBox(height: 4),
                    // Éditeur de code avec highlight syntaxique
                    CodeEditor(
                      source: cell.source,
                      language: 'python',
                      readOnly: !isActive,
                      onChanged: (value) {
                        ref.read(notebookProvider.notifier)
                           .updateCellSource(cell.id, value);
                      },
                    ),
                    // Output — affiché seulement s'il y en a un
                    if (cell.outputs.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      const Divider(height: 0.5, thickness: 0.5),
                      CellOutputWidget(outputs: cell.outputs),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CellHeader extends StatelessWidget {
  final NotebookCell cell;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final label = cell.executionCount != null
        ? 'In [${cell.executionCount}]'
        : 'In [ ]';

    return Row(
      children: [
        CellTag(label: label, color: AppColors.blue),
        const Spacer(),
        if (isActive)
          Text('↑ ↓',
            style: TextStyle(fontSize: 9, color: AppColors.textTertiary)),
      ],
    );
  }
}
```

---

## MarkdownCellWidget

```dart
// lib/features/notebook/viewer/cell_markdown_widget.dart
class MarkdownCellWidget extends StatelessWidget {
  final NotebookCell cell;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: AppColors.green, width: 3),
          bottom: BorderSide(color: AppColors.border, width: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CellTag(label: 'markdown', color: AppColors.green),
            const SizedBox(height: 4),
            // flutter_markdown gère le rendu
            MarkdownBody(
              data: cell.source,
              styleSheet: MarkdownStyleSheet(
                h1: AppTypography.h1,
                h2: AppTypography.h2,
                p: AppTypography.body,
                code: AppTypography.code,
                // Les blocs de code dans le markdown
                codeblockDecoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              // flutter_math_fork pour les équations LaTeX
              builders: {
                'latex': LatexBuilder(),
              },
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## CellOutputWidget — le plus complexe

Un output peut être du texte brut, du HTML, une image base64, ou une erreur. Chaque type est rendu différemment :

```dart
// lib/features/notebook/viewer/cell_output_widget.dart
class CellOutputWidget extends StatelessWidget {
  final List<CellOutput> outputs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: CellTag(label: 'output', color: AppColors.orange),
        ),
        ...outputs.map(_buildOutput),
      ],
    );
  }

  Widget _buildOutput(CellOutput output) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Barre orange — signature visuelle des outputs
        Container(width: 2, color: AppColors.orange,
          margin: const EdgeInsets.only(right: 8)),
        Expanded(
          child: switch (output) {
            StreamOutput o       => _StreamView(output: o),
            ExecuteResultOutput o => _ExecuteResultView(output: o),
            DisplayDataOutput o  => _DisplayDataView(output: o),
            ErrorOutput o        => _ErrorView(output: o),
            _                    => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

// Affichage d'un résultat d'exécution
class _ExecuteResultView extends StatelessWidget {
  final ExecuteResultOutput output;

  @override
  Widget build(BuildContext context) {
    // Priorité : HTML > image PNG > texte
    if (output.html != null) {
      return _HtmlOutput(html: output.html!);
    }
    if (output.imagePng != null) {
      return _ImageOutput(base64Data: output.imagePng!);
    }
    return _TextOutput(text: output.text ?? '');
  }
}

// HTML via WebView (Plotly, Bokeh, tableaux pandas...)
class _HtmlOutput extends StatelessWidget {
  final String html;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,  // hauteur fixe — l'utilisateur peut scroller
      child: InAppWebView(
        initialData: InAppWebViewInitialData(data: html),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          transparentBackground: true,
        ),
      ),
    );
  }
}

// Image Matplotlib (base64 PNG)
class _ImageOutput extends StatelessWidget {
  final String base64Data;

  @override
  Widget build(BuildContext context) {
    final bytes = base64Decode(base64Data);
    return Image.memory(bytes, fit: BoxFit.contain);
  }
}

// Erreur Python avec traceback
class _ErrorView extends StatelessWidget {
  final ErrorOutput output;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.red.withOpacity(0.3), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${output.ename}: ${output.evalue}',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(output.traceback.join('\n'),
            style: AppTypography.code.copyWith(fontSize: 10)),
        ],
      ),
    );
  }
}
```

---

**Prochain fichier →** `03_theme_system.md`
