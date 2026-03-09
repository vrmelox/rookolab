import 'dart:convert';
import 'dart:math';

// ─── Entrée publique ──────────────────────────────────────────────────────────

Notebook parseNotebook(String jsonContent) {
  try {
    final json = jsonDecode(jsonContent) as Map<String, dynamic>;
    return Notebook.fromJson(json);
  } on FormatException catch (e) {
    throw NotebookParseException('JSON invalide : ${e.message}');
  } on TypeError catch (e) {
    throw NotebookParseException('Structure inattendue : $e');
  }
}

class NotebookParseException implements Exception {
  final String message;
  const NotebookParseException(this.message);
  @override
  String toString() => 'NotebookParseException: $message';
}

// ─── Notebook ─────────────────────────────────────────────────────────────────

class Notebook {
  final int nbformat;
  final NotebookMetadata metadata;
  final List<NotebookCell> cells;

  const Notebook({
    required this.nbformat,
    required this.metadata,
    required this.cells,
  });

  factory Notebook.fromJson(Map<String, dynamic> json) {
    return Notebook(
      nbformat: json['nbformat'] as int? ?? 4,
      metadata: NotebookMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>? ?? {},
      ),
      cells: (json['cells'] as List? ?? [])
          .map((c) => NotebookCell.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'nbformat': nbformat,
    'nbformat_minor': 5,
    'metadata': metadata.toJson(),
    'cells': cells.map((c) => c.toJson()).toList(),
  };
}

class NotebookMetadata {
  final KernelSpec kernelspec;
  final String languageName;

  const NotebookMetadata({
    required this.kernelspec,
    required this.languageName,
  });

  factory NotebookMetadata.fromJson(Map<String, dynamic> json) {
    final ks = json['kernelspec'] as Map<String, dynamic>?;
    final li = json['language_info'] as Map<String, dynamic>?;
    return NotebookMetadata(
      kernelspec: ks != null ? KernelSpec.fromJson(ks) : KernelSpec.python3,
      languageName: li?['name'] as String? ?? 'python',
    );
  }

  Map<String, dynamic> toJson() => {
    'kernelspec': kernelspec.toJson(),
    'language_info': {'name': languageName},
  };
}

class KernelSpec {
  final String displayName;
  final String language;
  final String name;

  const KernelSpec({
    required this.displayName,
    required this.language,
    required this.name,
  });

  static const python3 = KernelSpec(
    displayName: 'Python 3',
    language: 'python',
    name: 'python3',
  );

  factory KernelSpec.fromJson(Map<String, dynamic> json) {
    return KernelSpec(
      displayName: json['display_name'] as String? ?? 'Python 3',
      language: json['language'] as String? ?? 'python',
      name: json['name'] as String? ?? 'python3',
    );
  }

  Map<String, dynamic> toJson() => {
    'display_name': displayName,
    'language': language,
    'name': name,
  };
}

// ─── Cellule ──────────────────────────────────────────────────────────────────

enum CellType {
  code,
  markdown,
  raw;

  static CellType fromString(String value) {
    return CellType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CellType.raw,
    );
  }
}

class NotebookCell {
  final String id;
  final CellType type;
  String source;
  int? executionCount;
  List<CellOutput> outputs;

  NotebookCell({
    required this.id,
    required this.type,
    this.source = '',
    this.executionCount,
    this.outputs = const [],
  });

  factory NotebookCell.fromJson(Map<String, dynamic> json) {
    final rawSource = json['source'];
    final source = rawSource is List
        ? rawSource.cast<String>().join('')
        : rawSource as String? ?? '';

    return NotebookCell(
      id: json['id'] as String? ?? generateCellId(),
      type: CellType.fromString(json['cell_type'] as String? ?? 'raw'),
      source: source,
      executionCount: json['execution_count'] as int?,
      outputs: (json['outputs'] as List? ?? [])
          .map((o) => CellOutput.fromJson(o as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    final lines = source.split('\n');
    final sourceList = [
      for (var i = 0; i < lines.length; i++)
        i < lines.length - 1 ? '${lines[i]}\n' : lines[i],
    ];
    return {
      'id': id,
      'cell_type': type.name,
      'metadata': {},
      'source': sourceList,
      'execution_count': executionCount,
      'outputs': outputs.map((o) => o.toJson()).toList(),
    };
  }
}

String generateCellId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final rng = Random();
  return List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
}

// ─── Outputs ──────────────────────────────────────────────────────────────────

sealed class CellOutput {
  const CellOutput();

  factory CellOutput.fromJson(Map<String, dynamic> json) {
    return switch (json['output_type'] as String? ?? '') {
      'stream'         => StreamOutput.fromJson(json),
      'execute_result' => ExecuteResultOutput.fromJson(json),
      'display_data'   => DisplayDataOutput.fromJson(json),
      'error'          => ErrorOutput.fromJson(json),
      _                => RawOutput(raw: json),
    };
  }

  Map<String, dynamic> toJson();
}

/// print() → stdout/stderr
class StreamOutput extends CellOutput {
  final String name; // 'stdout' | 'stderr'
  final String text;

  const StreamOutput({required this.name, required this.text});

  factory StreamOutput.fromJson(Map<String, dynamic> json) {
    final rawText = json['text'];
    return StreamOutput(
      name: json['name'] as String? ?? 'stdout',
      text: rawText is List
          ? rawText.cast<String>().join('')
          : rawText as String? ?? '',
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'output_type': 'stream',
    'name': name,
    'text': text.split('\n').map((l) => '$l\n').toList(),
  };
}

/// df.head() → execute_result avec text/plain ou text/html
class ExecuteResultOutput extends CellOutput {
  final int executionCount;
  final Map<String, dynamic> data;

  const ExecuteResultOutput({required this.executionCount, required this.data});

  String? get html {
    final v = data['text/html'];
    return v is List ? v.cast<String>().join('') : v as String?;
  }

  String? get imagePng => data['image/png'] as String?;

  String? get text {
    final v = data['text/plain'];
    return v is List ? v.cast<String>().join('') : v as String?;
  }

  factory ExecuteResultOutput.fromJson(Map<String, dynamic> json) {
    return ExecuteResultOutput(
      executionCount: json['execution_count'] as int? ?? 0,
      data: json['data'] as Map<String, dynamic>? ?? {},
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'output_type': 'execute_result',
    'execution_count': executionCount,
    'data': data,
    'metadata': {},
  };
}

/// plt.show() → image PNG base64
class DisplayDataOutput extends CellOutput {
  final Map<String, dynamic> data;

  const DisplayDataOutput({required this.data});

  String? get imagePng => data['image/png'] as String?;
  String? get html {
    final v = data['text/html'];
    return v is List ? v.cast<String>().join('') : v as String?;
  }

  factory DisplayDataOutput.fromJson(Map<String, dynamic> json) {
    return DisplayDataOutput(
      data: json['data'] as Map<String, dynamic>? ?? {},
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'output_type': 'display_data',
    'data': data,
    'metadata': {},
  };
}

/// Exception Python
class ErrorOutput extends CellOutput {
  final String ename;
  final String evalue;
  final List<String> traceback;

  const ErrorOutput({
    required this.ename,
    required this.evalue,
    required this.traceback,
  });

  factory ErrorOutput.fromJson(Map<String, dynamic> json) {
    return ErrorOutput(
      ename: json['ename'] as String? ?? '',
      evalue: json['evalue'] as String? ?? '',
      traceback: (json['traceback'] as List? ?? []).cast<String>(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'output_type': 'error',
    'ename': ename,
    'evalue': evalue,
    'traceback': traceback,
  };
}

class RawOutput extends CellOutput {
  final Map<String, dynamic> raw;
  const RawOutput({required this.raw});

  @override
  Map<String, dynamic> toJson() => raw;
}
