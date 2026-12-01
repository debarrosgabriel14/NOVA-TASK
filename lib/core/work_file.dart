import 'dart:convert';

import 'models.dart';
import 'calculator_engine.dart';

enum FileKind { document, sheet, code }

class WorkFile {
  const WorkFile(this.id, this.name, this.kind, this.body);
  final String id, name, body;
  final FileKind kind;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'body': body,
  };
  factory WorkFile.fromJson(Map<String, dynamic> j) {
    final kind = FileKind.values.where((v) => v.name == j['kind']).firstOrNull;
    if (kind == null) throw const FormatException('Tipo de arquivo inválido.');
    final body = readText(j, 'body', max: 200000, allowEmpty: true);
    if (kind == FileKind.sheet) SheetGrid.decode(body);
    return WorkFile(
      readText(j, 'id', max: 100),
      readText(j, 'name', max: 240),
      kind,
      body,
    );
  }
}

class SheetGrid {
  SheetGrid(this.cells);
  final Map<String, String> cells;
  static const columns = 'ABCDEFGH';
  static const rows = 30;
  static final ref = RegExp(r'^[A-H]([1-9]|[12][0-9]|30)$');
  factory SheetGrid.decode(String input) {
    final j = jsonDecode(input);
    if (j is! Map<String, dynamic> ||
        j.entries.any(
          (e) =>
              !ref.hasMatch(e.key) ||
              e.value is! String ||
              (e.value as String).length > 240,
        )) {
      throw const FormatException('Células inválidas.');
    }
    return SheetGrid(j.cast<String, String>());
  }
  String value(String key) {
    try {
      return _value(key, {}, {});
    } on FormatException catch (e) {
      return e.message.toString().startsWith('#')
          ? e.message.toString()
          : '#ERRO';
    }
  }

  String _value(String key, Set<String> visiting, Map<String, String> cache) {
    if (cache.containsKey(key)) return cache[key]!;
    if (!visiting.add(key)) throw const FormatException('#CICLO');
    try {
      final raw = cells[key] ?? '';
      if (!raw.startsWith('=')) return raw;
      final formula = raw.substring(1).toUpperCase().replaceAllMapped(
        RegExp(r'\b[A-H][0-9]+\b'),
        (m) {
          final k = m[0]!;
          if (!ref.hasMatch(k)) throw const FormatException('#REF');
          final text = _value(k, visiting, cache);
          final n = text.isEmpty
              ? 0
              : double.tryParse(text.replaceAll(',', '.'));
          if (n == null) throw const FormatException('#VALOR');
          return '($n)';
        },
      );
      return cache[key] = formatCalculatorResult(
        CalculatorEngine().evaluate(formula.toLowerCase()),
      );
    } finally {
      visiting.remove(key);
    }
  }
}
