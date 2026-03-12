import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:highlight/highlight.dart' show highlight, Node;
import 'package:highlight/languages/python.dart';
import 'package:highlight/languages/julia.dart';
import 'package:highlight/languages/dart.dart' as hl_dart;
import 'package:highlight/languages/javascript.dart';
import 'package:highlight/languages/r.dart' as hl_r;
import 'package:highlight/languages/bash.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import 'ipynb_parser.dart';
import 'notebook_provider.dart';

// ─── Enregistrement des langages ─────────────────────────────────────────────

bool _langRegistered = false;
void _ensureLanguages() {
  if (_langRegistered) return;
  highlight.registerLanguage('python',     python);
  highlight.registerLanguage('julia',      julia);
  highlight.registerLanguage('dart',       hl_dart.dart);
  highlight.registerLanguage('javascript', javascript);
  highlight.registerLanguage('r',          hl_r.r);
  highlight.registerLanguage('bash',       bash);
  _langRegistered = true;
}

// ─── Thèmes syntaxiques ───────────────────────────────────────────────────────

const _lightTheme = <String, TextStyle>{
  'root':       TextStyle(color: Color(0xFF1F2328)),
  'keyword':    TextStyle(color: Color(0xFFCF222E), fontWeight: FontWeight.w600),
  'built_in':   TextStyle(color: Color(0xFF0550AE)),
  'type':       TextStyle(color: Color(0xFF0550AE)),
  'literal':    TextStyle(color: Color(0xFF0550AE)),
  'number':     TextStyle(color: Color(0xFF0550AE)),
  'regexp':     TextStyle(color: Color(0xFF116329)),
  'string':     TextStyle(color: Color(0xFF0A3069)),
  'subst':      TextStyle(color: Color(0xFF1F2328)),
  'symbol':     TextStyle(color: Color(0xFF0550AE)),
  'class':      TextStyle(color: Color(0xFF953800), fontWeight: FontWeight.w600),
  'function':   TextStyle(color: Color(0xFF007A6A)),
  'title':      TextStyle(color: Color(0xFF116329), fontWeight: FontWeight.w600),
  'params':     TextStyle(color: Color(0xFF1F2328)),
  'comment':    TextStyle(color: Color(0xFF6E7781), fontStyle: FontStyle.italic),
  'doctag':     TextStyle(color: Color(0xFF6E7781)),
  'meta':       TextStyle(color: Color(0xFF6E7781)),
  'meta-keyword': TextStyle(color: Color(0xFFCF222E)),
  'attr':       TextStyle(color: Color(0xFF0550AE)),
  'variable':   TextStyle(color: Color(0xFF953800)),
  'section':    TextStyle(color: Color(0xFF0550AE), fontWeight: FontWeight.w600),
  'addition':   TextStyle(color: Color(0xFF116329)),
  'deletion':   TextStyle(color: Color(0xFFCF222E)),
};

const _darkTheme = <String, TextStyle>{
  'root':       TextStyle(color: Color(0xFFE6EDF3)),
  'keyword':    TextStyle(color: Color(0xFFFF7B72), fontWeight: FontWeight.w600),
  'built_in':   TextStyle(color: Color(0xFF79C0FF)),
  'type':       TextStyle(color: Color(0xFF79C0FF)),
  'literal':    TextStyle(color: Color(0xFF79C0FF)),
  'number':     TextStyle(color: Color(0xFF79C0FF)),
  'regexp':     TextStyle(color: Color(0xFF7EE787)),
  'string':     TextStyle(color: Color(0xFFA5D6FF)),
  'subst':      TextStyle(color: Color(0xFFE6EDF3)),
  'symbol':     TextStyle(color: Color(0xFF79C0FF)),
  'class':      TextStyle(color: Color(0xFFFFA657), fontWeight: FontWeight.w600),
  'function':   TextStyle(color: Color(0xFF4EC9B0)),
  'title':      TextStyle(color: Color(0xFF7EE787), fontWeight: FontWeight.w600),
  'params':     TextStyle(color: Color(0xFFE6EDF3)),
  'comment':    TextStyle(color: Color(0xFF8B949E), fontStyle: FontStyle.italic),
  'doctag':     TextStyle(color: Color(0xFF8B949E)),
  'meta':       TextStyle(color: Color(0xFF8B949E)),
  'meta-keyword': TextStyle(color: Color(0xFFFF7B72)),
  'attr':       TextStyle(color: Color(0xFF79C0FF)),
  'variable':   TextStyle(color: Color(0xFFFFA657)),
  'section':    TextStyle(color: Color(0xFF79C0FF), fontWeight: FontWeight.w600),
  'addition':   TextStyle(color: Color(0xFF7EE787)),
  'deletion':   TextStyle(color: Color(0xFFFF7B72)),
};

// ─── Utilitaires highlight ────────────────────────────────────────────────────

String _normalizeLang(String lang) => switch (lang.toLowerCase()) {
  'python3' || 'ipython3' || 'ipython' => 'python',
  'javascript' || 'js'                 => 'javascript',
  'bash' || 'sh'                       => 'bash',
  String l                             => l,
};

String _cleanMarkdown(String source) =>
    source.replaceAll(RegExp(r'<[^>]*>'), '');

List<TextSpan> _applyCallHighlight(String text, TextStyle? callStyle) {
  if (callStyle == null) return [TextSpan(text: text)];
  final pattern = RegExp(r'([a-zA-Z_]\w*)(?=\s*\()');
  final spans = <TextSpan>[];
  var last = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    spans.add(TextSpan(text: m.group(1), style: callStyle));
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return spans.isEmpty ? [TextSpan(text: text)] : spans;
}

List<TextSpan> _nodesToSpans(List<Node> nodes, Map<String, TextStyle> theme) {
  final callStyle = theme['function'] ?? theme['title'];
  return nodes.expand<TextSpan>((node) {
    final style = node.className != null ? theme[node.className] : null;
    if (node.value != null) {
      if (style == null) return _applyCallHighlight(node.value!, callStyle);
      return [TextSpan(text: node.value, style: style)];
    }
    return [TextSpan(style: style, children: _nodesToSpans(node.children ?? [], theme))];
  }).toList();
}

TextSpan buildHighlightedSpan(
    String source, String language, Map<String, TextStyle> theme) {
  _ensureLanguages();
  try {
    final result = highlight.parse(source,
        language: _normalizeLang(language), autoDetection: false);
    return TextSpan(
      style: theme['root'],
      children: _nodesToSpans(result.nodes ?? [], theme),
    );
  } catch (_) {
    return TextSpan(text: source, style: theme['root']);
  }
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class NotebookScreen extends ConsumerWidget {
  const NotebookScreen({super.key, required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notebookProvider(path));

    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(path.split('/').last)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Erreur')),
        body: Center(
          child: Text('Impossible de charger :\n$e',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.textMuted)),
        ),
      ),
      data: (notebook) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(notebookNotifierProvider.notifier).load(notebook, path);
        });
        return _NotebookView(path: path, notebook: notebook);
      },
    );
  }
}

class _NotebookView extends ConsumerWidget {
  const _NotebookView({required this.path, required this.notebook});
  final String path;
  final Notebook notebook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editedNotebook = ref.watch(notebookNotifierProvider) ?? notebook;
    final language      = editedNotebook.metadata.languageName;
    final activeId      = ref.watch(activeCellProvider); // ← en dehors de itemBuilder

    return Scaffold(
      appBar: AppBar(
        title: Text(path.split('/').last.replaceAll('.ipynb', '')),
        actions: [
          IconButton(
            icon: const Icon(Symbols.save_rounded),
            tooltip: 'Sauvegarder',
            onPressed: () =>
                ref.read(notebookNotifierProvider.notifier).saveNow(),
          ),
          IconButton(
            icon: const Icon(Symbols.play_arrow_rounded, color: AppColors.blue),
            tooltip: 'Exécuter tout',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Symbols.more_vert_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () {
          ref.read(activeCellProvider.notifier).state = null;
          FocusScope.of(context).unfocus();
        },
        behavior: HitTestBehavior.translucent,
        child: ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 100),
          itemCount: editedNotebook.cells.length,
          itemBuilder: (context, i) {
            final cell     = editedNotebook.cells[i];
            final isActive = activeId == cell.id;

            return switch (cell.type) {
              CellType.code     => _CodeCell(cell: cell, isActive: isActive, language: language),
              CellType.markdown => _MarkdownCell(cell: cell),
              CellType.raw      => _RawCell(cell: cell),
            };
          },
        ),
      ),
      floatingActionButton: _AddCellFab(activeId: activeId),
      bottomSheet: _KeyboardStrip(),
    );
  }
}

// ─── FAB ajout de cellule ─────────────────────────────────────────────────────

class _AddCellFab extends ConsumerWidget {
  const _AddCellFab({required this.activeId});
  final String? activeId;

  void _show(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                activeId != null
                    ? 'Ajouter après la cellule active'
                    : 'Ajouter une cellule',
                style: AppTypography.h3,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.code_rounded, color: AppColors.blue, size: 18),
              ),
              title: Text('Code', style: AppTypography.body),
              subtitle: Text('Cellule de code Python',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
              onTap: () {
                Navigator.pop(context);
                ref.read(notebookNotifierProvider.notifier)
                    .addCellAfter(activeId, CellType.code);
              },
            ),
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.text_fields_rounded, color: AppColors.green, size: 18),
              ),
              title: Text('Markdown', style: AppTypography.body),
              subtitle: Text('Texte formaté, titres, listes…',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
              onTap: () {
                Navigator.pop(context);
                ref.read(notebookNotifierProvider.notifier)
                    .addCellAfter(activeId, CellType.markdown);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FloatingActionButton(
      onPressed: () => _show(context, ref),
      backgroundColor: AppColors.blue,
      elevation: 2,
      child: const Icon(Icons.add_rounded, color: Colors.white),
    );
  }
}

// ─── Cellule Markdown (vue + édition) ────────────────────────────────────────

class _MarkdownCell extends StatefulWidget {
  const _MarkdownCell({required this.cell});
  final NotebookCell cell;

  @override
  State<_MarkdownCell> createState() => _MarkdownCellState();
}

class _MarkdownCellState extends State<_MarkdownCell> {
  bool _editing = false;
  late TextEditingController _ctrl;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.cell.source);
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) _exitEdit();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _enterEdit() {
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _exitEdit() {
    if (!mounted) return;
    setState(() => _editing = false);
    // Mise à jour via le parent ConsumerWidget — on passe par context
    final container = ProviderScope.containerOf(context);
    container.read(notebookNotifierProvider.notifier)
        .updateCellSource(widget.cell.id, _ctrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_editing) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceSecDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.green, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header édition markdown
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.08),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: Row(
                  children: [
                    Text('markdown',
                        style: AppTypography.code.copyWith(
                            fontSize: 10, color: AppColors.green)),
                    const Spacer(),
                    GestureDetector(
                      onTap: _exitEdit,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('Aperçu',
                            style: AppTypography.label
                                .copyWith(color: AppColors.green)),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  maxLines: null,
                  style: AppTypography.code.copyWith(
                    color: isDark ? AppColors.textDark : AppColors.textLight,
                    fontSize: 13,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Mode rendu
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark ? AppColors.textMutedDk : AppColors.textMuted;

    return GestureDetector(
      onLongPress: _enterEdit,
      onDoubleTap: _enterEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: MarkdownBody(
          data: _cleanMarkdown(widget.cell.source),
          shrinkWrap: true,
          styleSheet: MarkdownStyleSheet(
            p:      AppTypography.body.copyWith(color: textColor),
            h1:     AppTypography.h1.copyWith(color: textColor),
            h2:     AppTypography.h2.copyWith(color: textColor),
            h3:     AppTypography.h3.copyWith(color: textColor),
            h4:     AppTypography.body.copyWith(color: textColor, fontWeight: FontWeight.w600),
            strong: AppTypography.body.copyWith(color: textColor, fontWeight: FontWeight.w700),
            em:     AppTypography.body.copyWith(color: textColor, fontStyle: FontStyle.italic),
            del:    AppTypography.body.copyWith(
                      color: mutedColor, decoration: TextDecoration.lineThrough),
            code:   AppTypography.code.copyWith(
                      color: AppColors.blue,
                      backgroundColor: AppColors.blue.withValues(alpha: 0.08),
                      fontSize: 12),
            codeblockDecoration: BoxDecoration(
              color: isDark ? const Color(0xFF161B22) : const Color(0xFFF6F8FA),
              borderRadius: BorderRadius.circular(8),
            ),
            codeblockPadding: const EdgeInsets.all(14),
            blockquoteDecoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.04),
              border: const Border(left: BorderSide(color: AppColors.blue, width: 3)),
            ),
            blockquotePadding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            blockSpacing: 10,
            listIndent: 20,
          ),
        ),
      ),
    );
  }
}

// ─── Cellule Code (vue + édition) ─────────────────────────────────────────────

class _CodeCell extends ConsumerStatefulWidget {
  const _CodeCell({
    required this.cell,
    required this.isActive,
    required this.language,
  });
  final NotebookCell cell;
  final bool isActive;
  final String language;

  @override
  ConsumerState<_CodeCell> createState() => _CodeCellState();
}

class _CodeCellState extends ConsumerState<_CodeCell> {
  late TextEditingController _ctrl;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.cell.source);
    _focus.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_CodeCell old) {
    super.didUpdateWidget(old);
    // Sync controller si la source a changé depuis l'extérieur
    if (old.cell.source != widget.cell.source && !_focus.hasFocus) {
      _ctrl.value = TextEditingValue(
        text: widget.cell.source,
        selection: TextSelection.collapsed(offset: widget.cell.source.length),
      );
    }
    // La cellule vient de devenir active → focus + expose le controller
    if (!old.isActive && widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focus.requestFocus();
      });
    }
    // La cellule vient de devenir inactive → unfocus seulement
    // (_onFocusChange se charge de la sauvegarde)
    if (old.isActive && !widget.isActive) {
      _focus.unfocus();
      if (ref.read(activeEditorProvider) == _ctrl) {
        ref.read(activeEditorProvider.notifier).state = null;
      }
    }
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      ref.read(activeEditorProvider.notifier).state = _ctrl;
    } else {
      _saveContent();
      if (ref.read(activeEditorProvider) == _ctrl) {
        ref.read(activeEditorProvider.notifier).state = null;
      }
    }
  }

  void _saveContent() {
    ref.read(notebookNotifierProvider.notifier)
        .updateCellSource(widget.cell.id, _ctrl.text);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = widget.isActive;
    final theme = isDark ? _darkTheme : _lightTheme;

    final cardColor = isActive
        ? (isDark ? AppColors.surfaceActiveDark : AppColors.surfaceActiveLight)
        : (isDark ? AppColors.surfaceSecDark : AppColors.surfaceLight);
    final borderColor = isActive
        ? AppColors.blue
        : (isDark ? AppColors.borderDark : AppColors.borderLight);

    return GestureDetector(
      onTap: () => ref.read(activeCellProvider.notifier).state = widget.cell.id,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Carte source ──────────────────────────────────────────
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor, width: isActive ? 1 : 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CodeHeader(
                    count: widget.cell.executionCount,
                    isActive: isActive,
                    isDark: isDark,
                    onRun: () {},
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                    child: isActive
                        // Mode édition — TextField
                        ? TextField(
                            controller: _ctrl,
                            focusNode: _focus,
                            maxLines: null,
                            onChanged: (_) => _saveContent(),
                            style: AppTypography.code.copyWith(
                              color: isDark ? AppColors.textDark : AppColors.textLight,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                            ),
                          )
                        // Mode lecture — RichText coloré
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: RichText(
                              text: TextSpan(
                                style: AppTypography.code,
                                children: [
                                  buildHighlightedSpan(
                                      widget.cell.source, widget.language, theme),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            // ── Outputs ───────────────────────────────────────────────
            if (widget.cell.outputs.isNotEmpty)
              _OutputBlock(outputs: widget.cell.outputs, isDark: isDark),
          ],
        ),
      ),
    );
  }
}

// ─── En-tête de cellule code ──────────────────────────────────────────────────

class _CodeHeader extends ConsumerWidget {
  const _CodeHeader({
    required this.count,
    required this.isActive,
    required this.isDark,
    required this.onRun,
  });

  final int? count;
  final bool isActive;
  final bool isDark;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final headerBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.black.withValues(alpha: 0.03);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
      decoration: BoxDecoration(
        color: headerBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: isActive ? 0.15 : 0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              count != null ? 'In [$count]' : 'In [ ]',
              style: AppTypography.code.copyWith(
                  fontSize: 10, color: AppColors.blue),
            ),
          ),
          const Spacer(),
          if (isActive) ...[
            // Bouton Valider — visible uniquement en mode édition
            GestureDetector(
              onTap: () {
                ref.read(activeCellProvider.notifier).state = null;
                FocusScope.of(context).unfocus();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('Valider',
                    style: AppTypography.label.copyWith(color: AppColors.blue)),
              ),
            ),
            const SizedBox(width: 8),
          ],
          GestureDetector(
            onTap: onRun,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Symbols.play_arrow_rounded,
                  color: AppColors.blue, size: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bloc output ─────────────────────────────────────────────────────────────

class _OutputBlock extends StatelessWidget {
  const _OutputBlock({required this.outputs, required this.isDark});
  final List<CellOutput> outputs;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, top: 2),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('Out',
                style: AppTypography.code
                    .copyWith(fontSize: 10, color: AppColors.orange)),
          ),
          const SizedBox(height: 8),
          ...outputs.map(_buildOutput),
        ],
      ),
    );
  }

  Widget _buildOutput(CellOutput output) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: switch (output) {
        StreamOutput o        => _StreamView(output: o, isDark: isDark),
        ExecuteResultOutput o => _ExecuteResultView(output: o, isDark: isDark),
        DisplayDataOutput o   => _DisplayDataView(output: o, isDark: isDark),
        ErrorOutput o         => _ErrorView(output: o),
        RawOutput()           => const SizedBox.shrink(),
      },
    );
  }
}

// ─── Cellule Raw ─────────────────────────────────────────────────────────────

class _RawCell extends StatelessWidget {
  const _RawCell({required this.cell});
  final NotebookCell cell;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceSecDark : const Color(0xFFF4F4F4),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.5,
          ),
        ),
        child: Text(cell.source,
            style: AppTypography.code.copyWith(color: AppColors.textMuted)),
      ),
    );
  }
}

// ─── Output views ─────────────────────────────────────────────────────────────

class _StreamView extends StatelessWidget {
  const _StreamView({required this.output, required this.isDark});
  final StreamOutput output;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (output.name == 'stderr') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
        ),
        child: SelectableText(output.text,
            style: AppTypography.code.copyWith(color: Colors.red, fontSize: 12)),
      );
    }
    return SelectableText(output.text,
        style: AppTypography.code.copyWith(
            color: isDark ? AppColors.textDark : AppColors.textLight, fontSize: 12));
  }
}

class _ExecuteResultView extends StatelessWidget {
  const _ExecuteResultView({required this.output, required this.isDark});
  final ExecuteResultOutput output;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (output.html != null)     return _HtmlOutputView(html: output.html!, isDark: isDark);
    if (output.imagePng != null) return _ImageView(base64Data: output.imagePng!);
    return SelectableText(output.text ?? '',
        style: AppTypography.code.copyWith(fontSize: 12));
  }
}

class _DisplayDataView extends StatelessWidget {
  const _DisplayDataView({required this.output, required this.isDark});
  final DisplayDataOutput output;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (output.html != null)     return _HtmlOutputView(html: output.html!, isDark: isDark);
    if (output.imagePng != null) return _ImageView(base64Data: output.imagePng!);
    return const SizedBox.shrink();
  }
}

class _HtmlOutputView extends StatefulWidget {
  const _HtmlOutputView({required this.html, required this.isDark});
  final String html;
  final bool isDark;

  @override
  State<_HtmlOutputView> createState() => _HtmlOutputViewState();
}

class _HtmlOutputViewState extends State<_HtmlOutputView> {
  double _height = 120;

  String get _wrappedHtml {
    final bg     = widget.isDark ? '#111111' : '#ffffff';
    final fg     = widget.isDark ? '#E6EDF3' : '#24292E';
    final border = widget.isDark ? '#2A2A2A' : '#E0E0E0';
    final thBg   = widget.isDark ? '#1A1A1A' : '#F6F8FA';
    final trEven = widget.isDark ? '#161B22' : '#F6F8FA';
    return '''<!DOCTYPE html><html>
<head>
  <meta name="viewport" content="width=device-width,initial-scale=1.0">
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; padding: 0; background: $bg; color: $fg;
           font-family: -apple-system, system-ui, sans-serif; font-size: 13px; }
    table { border-collapse: collapse; width: 100%; font-size: 12px; }
    th, td { border: 1px solid $border; padding: 5px 10px; text-align: left; }
    th { background: $thBg; font-weight: 600; }
    tr:nth-child(even) { background: $trEven; }
    a { color: #1B8FFF; }
    pre { white-space: pre-wrap; word-break: break-word; }
  </style>
</head>
<body>${widget.html}</body></html>''';
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: _height,
        child: InAppWebView(
          initialData: InAppWebViewInitialData(data: _wrappedHtml),
          initialSettings: InAppWebViewSettings(
            disableVerticalScroll: true,
            disableHorizontalScroll: false,
            transparentBackground: true,
            supportZoom: false,
          ),
          onLoadStop: (ctrl, _) async {
            final h = await ctrl.evaluateJavascript(
                source: 'document.body.scrollHeight');
            if (h != null && mounted) {
              setState(() => _height = (h as num).toDouble() + 4);
            }
          },
        ),
      ),
    );
  }
}

class _ImageView extends StatelessWidget {
  const _ImageView({required this.base64Data});
  final String base64Data;

  @override
  Widget build(BuildContext context) {
    try {
      final bytes = base64Decode(base64Data);
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.memory(bytes, fit: BoxFit.contain),
      );
    } catch (_) {
      return Text('Image invalide',
          style: AppTypography.bodySmall.copyWith(color: Colors.red));
    }
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.output});
  final ErrorOutput output;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${output.ename}: ${output.evalue}',
              style: AppTypography.code.copyWith(
                  color: Colors.red, fontWeight: FontWeight.w600, fontSize: 12)),
          if (output.traceback.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(output.traceback.join('\n'),
                style: AppTypography.code.copyWith(fontSize: 10, height: 1.5)),
          ],
        ],
      ),
    );
  }
}

// ─── Keyboard strip ──────────────────────────────────────────────────────────

class _KeyboardStrip extends ConsumerWidget {
  static const _snippets = [
    '⇥', ':', '()', '[]', '{}', '=', '+', '-', '#', '→', '**', '__', '""', "''"
  ];

  String _resolve(String snippet) =>
      snippet == '⇥' ? '    ' : snippet; // Tab → 4 espaces

  void _insert(TextEditingController ctrl, String snippet) {
    snippet = _resolve(snippet);
    final sel = ctrl.selection;
    if (!sel.isValid) {
      ctrl.text += snippet;
      ctrl.selection =
          TextSelection.collapsed(offset: ctrl.text.length);
      return;
    }
    final text = ctrl.text;
    final newText =
        text.replaceRange(sel.start, sel.end, snippet);
    ctrl.value = TextEditingValue(
      text: newText,
      selection:
          TextSelection.collapsed(offset: sel.start + snippet.length),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctrl = ref.watch(activeEditorProvider);

    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceSecDark : AppColors.surfaceSecLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _snippets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 2),
              itemBuilder: (_, i) => Center(
                child: TextButton(
                  onPressed:
                      ctrl != null ? () => _insert(ctrl, _snippets[i]) : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(36, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor:
                        isDark ? AppColors.textMutedDk : AppColors.textMuted,
                    disabledForegroundColor: (isDark
                            ? AppColors.textMutedDk
                            : AppColors.textMuted)
                        .withValues(alpha: 0.3),
                  ),
                  child: Text(_snippets[i],
                      style: AppTypography.code.copyWith(fontSize: 13)),
                ),
              ),
            ),
          ),
          Container(
            width: 0.5,
            height: double.infinity,
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          IconButton(
            icon: const Icon(Symbols.keyboard_hide_rounded, size: 20),
            color: isDark ? AppColors.textMutedDk : AppColors.textMuted,
            onPressed: () {
              ref.read(activeCellProvider.notifier).state = null;
              FocusScope.of(context).unfocus();
            },
          ),
        ],
      ),
    );
  }
}
