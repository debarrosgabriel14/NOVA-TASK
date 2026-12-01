import 'package:material_ui/material_ui.dart';

import '../core/calculator_engine.dart';
import 'feature_support.dart';

class CalculatorTool extends StatefulWidget {
  const CalculatorTool({super.key});
  @override
  State<CalculatorTool> createState() => _CalculatorToolState();
}

class _CalculatorToolState extends State<CalculatorTool> {
  final _input = TextEditingController();
  final _engine = CalculatorEngine();
  final List<(String, String)> _history = [];
  String _result = '0';
  String? _error;
  bool _evaluated = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _evaluate() {
    if (_input.text.trim().isEmpty) return;
    try {
      final value = _engine.evaluate(_input.text);
      final formatted = formatCalculatorResult(value);
      setState(() {
        _result = formatted;
        _error = null;
        _history.insert(0, (_input.text, formatted));
        if (_history.length > 8) _history.removeLast();
        _evaluated = true;
      });
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  void _press(String key) {
    if (key == '=') {
      _evaluate();
      return;
    }
    if (key == 'AC') {
      setState(() {
        _input.clear();
        _result = '0';
        _error = null;
        _evaluated = false;
      });
      return;
    }
    if (key == '⌫') {
      if (_input.text.isNotEmpty) {
        final selection = _input.selection;
        final start = selection.start < 0
            ? _input.text.length
            : selection.start;
        final end = selection.end < 0 ? start : selection.end;
        if (start != end) {
          _input.value = TextEditingValue(
            text: _input.text.replaceRange(start, end, ''),
            selection: TextSelection.collapsed(offset: start),
          );
        } else if (start > 0) {
          _input.value = TextEditingValue(
            text: _input.text.replaceRange(start - 1, start, ''),
            selection: TextSelection.collapsed(offset: start - 1),
          );
        }
      }
      setState(() {
        _error = null;
        _evaluated = false;
      });
      return;
    }
    final isOperator = ['+', '−', '×', '÷', '^', '%'].contains(key);
    if (_evaluated) {
      _input.text = isOperator ? _result : '';
      _input.selection = TextSelection.collapsed(offset: _input.text.length);
      _evaluated = false;
    }
    final value = key == '−' ? '-' : key;
    final selection = _input.selection;
    final start = selection.start < 0 ? _input.text.length : selection.start;
    final end = selection.end < 0 ? start : selection.end;
    _input.value = TextEditingValue(
      text: _input.text.replaceRange(start, end, value),
      selection: TextSelection.collapsed(offset: start + value.length),
    );
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7FC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TextField(
                controller: _input,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  hintText: 'Digite uma expressão',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 15, color: novaMuted),
                onSubmitted: (_) => _evaluate(),
                onChanged: (_) => setState(() {
                  _error = null;
                  _evaluated = false;
                }),
              ),
              const SizedBox(height: 10),
              SelectableText(
                _result,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: novaInk,
                  letterSpacing: -1,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.55,
          mainAxisSpacing: 7,
          crossAxisSpacing: 7,
          children: [
            for (final key in const [
              'AC',
              '(',
              ')',
              '÷',
              '7',
              '8',
              '9',
              '×',
              '4',
              '5',
              '6',
              '−',
              '1',
              '2',
              '3',
              '+',
              '0',
              '.',
              '%',
              '=',
              '^',
              '⌫',
            ])
              Material(
                color: key == '='
                    ? novaBlue
                    : RegExp(r'^[0-9.]$').hasMatch(key)
                    ? Colors.white
                    : const Color(0xFFEEF1F8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: key == '='
                      ? BorderSide.none
                      : const BorderSide(color: novaBorder),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _press(key),
                  child: Center(
                    child: key == '⌫'
                        ? const Icon(
                            Icons.backspace_outlined,
                            semanticLabel: 'Apagar dígito',
                            size: 19,
                          )
                        : Text(
                            key,
                            style: TextStyle(
                              fontSize: key == 'AC' ? 13 : 19,
                              fontWeight: FontWeight.w600,
                              color: key == '=' ? Colors.white : novaInk,
                            ),
                          ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Digite sin, cos, tan (radianos), sqrt, log, ln, abs ou pi. Ex.: sqrt(81) + cos(pi). Enter calcula.',
          style: TextStyle(color: novaMuted, fontSize: 10),
        ),
        if (_history.isNotEmpty) ...[
          const Divider(height: 28, color: novaBorder),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Nesta sessão',
                  style: TextStyle(
                    color: novaMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(_history.clear),
                child: const Text('Limpar', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          for (final item in _history)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                item.$1,
                style: const TextStyle(color: novaMuted, fontSize: 12),
              ),
              trailing: Text(
                item.$2,
                style: const TextStyle(
                  color: novaInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => setState(() {
                _input.text = item.$1;
                _input.selection = TextSelection.collapsed(
                  offset: _input.text.length,
                );
                _result = item.$2;
                _evaluated = false;
                _error = null;
              }),
            ),
        ],
      ],
    ),
  );
}
