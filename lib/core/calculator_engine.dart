import 'dart:math' as math;

/// Small arithmetic parser. No eval, scripts, web requests or arbitrary code.
class CalculatorEngine {
  double evaluate(String expression) => _Parser(expression).evaluate();
}

/// Dart's shortest round-trip representation retains the exponent and can be
/// fed back to the parser when continuing a calculation.
String formatCalculatorResult(double value) {
  if (!value.isFinite) {
    throw const FormatException('Resultado fora do intervalo.');
  }
  if (value == 0) return '0';
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

class _Parser {
  _Parser(String input)
    : source = input
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-')
          .replaceAll(',', '.');
  final String source;
  int index = 0;
  int depth = 0;

  double evaluate() {
    if (source.trim().isEmpty || source.length > 300) {
      throw const FormatException(
        'Digite uma expressão de até 300 caracteres.',
      );
    }
    final value = _expression();
    _skipSpaces();
    if (index != source.length) {
      throw const FormatException(
        'Expressão incompleta ou símbolo não suportado.',
      );
    }
    return _finite(value);
  }

  double _expression() {
    var value = _term();
    while (true) {
      if (_take('+')) {
        value = _finite(value + _term());
      } else if (_take('-')) {
        value = _finite(value - _term());
      } else {
        return value;
      }
    }
  }

  double _term() {
    var value = _unary();
    while (true) {
      if (_take('*')) {
        value = _finite(value * _unary());
      } else if (_take('/')) {
        final divisor = _unary();
        if (divisor == 0) {
          throw const FormatException('Não é possível dividir por zero.');
        }
        value = _finite(value / divisor);
      } else {
        return value;
      }
    }
  }

  double _unary() {
    _enter();
    try {
      if (_take('+')) return _unary();
      if (_take('-')) return -_unary();
      return _power();
    } finally {
      depth--;
    }
  }

  double _power() {
    var value = _primary();
    while (_take('%')) {
      value /= 100;
    }
    if (_take('^')) value = _finite(math.pow(value, _unary()).toDouble());
    return value;
  }

  double _primary() {
    if (_take('(')) {
      _enter();
      try {
        final value = _expression();
        if (!_take(')')) throw const FormatException('Feche os parênteses.');
        return value;
      } finally {
        depth--;
      }
    }
    _skipSpaces();
    final word = RegExp(r'[a-zA-Z]+|π').matchAsPrefix(source, index);
    if (word != null) {
      index = word.end;
      final name = word[0]!.toLowerCase();
      if (name == 'pi' || name == 'π') return math.pi;
      if (name == 'e') return math.e;
      if (!_take('(')) throw const FormatException('Use função(valor).');
      final x = _expression();
      if (!_take(')')) throw const FormatException('Feche os parênteses.');
      return _finite(switch (name) {
        'sin' => math.sin(x),
        'cos' => math.cos(x),
        'tan' => math.tan(x),
        'sqrt' => math.sqrt(x),
        'ln' => math.log(x),
        'log' => math.log(x) / math.ln10,
        'abs' => x.abs(),
        _ => throw const FormatException('Função desconhecida.'),
      });
    }
    final match = RegExp(r'(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?')
        .matchAsPrefix(source, index);
    if (match == null) {
      throw const FormatException('Número ou operador inválido.');
    }
    index = match.end;
    final value = double.tryParse(match.group(0)!);
    if (value == null) {
      throw const FormatException('Número ou operador inválido.');
    }
    return _finite(value);
  }

  void _enter() {
    if (++depth > 64) throw const FormatException('Expressão muito complexa.');
  }

  bool _take(String character) {
    _skipSpaces();
    if (index >= source.length || source[index] != character) return false;
    index++;
    return true;
  }

  void _skipSpaces() {
    while (index < source.length && source[index].trim().isEmpty) {
      index++;
    }
  }

  double _finite(double value) {
    if (!value.isFinite) {
      throw const FormatException(
        'Resultado fora do intervalo ou operação inválida.',
      );
    }
    return value;
  }
}
