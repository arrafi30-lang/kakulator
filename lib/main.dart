import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String calculatorApiBaseUrl = String.fromEnvironment(
  'CALCULATOR_API_URL',
  defaultValue: 'http://localhost:3000',
);

void main() {
  runApp(const KakulatorApp());
}

class KakulatorApp extends StatelessWidget {
  const KakulatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kakulator',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B6E69),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const CalculatorPage(),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  static const Set<String> _operators = {'+', '-', 'x', '/'};

  String _expression = '';
  String _display = '0';
  String? _errorMessage;
  bool _isCalculating = false;
  bool _resultShown = false;

  Future<void> _calculate() async {
    if (_isCalculating || _expression.isEmpty) {
      return;
    }

    final expression = _expression.trim();
    if (_endsWithOperator(expression) || expression.endsWith('.')) {
      setState(() {
        _errorMessage = 'Ekspresi belum lengkap';
      });
      return;
    }

    setState(() {
      _isCalculating = true;
      _errorMessage = null;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$calculatorApiBaseUrl/calculate'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'expression': expression}),
          )
          .timeout(const Duration(seconds: 4));

      final payload = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        final result = payload['result'].toString();
        setState(() {
          _display = result;
          _expression = result;
          _resultShown = true;
        });
      } else {
        setState(() {
          _errorMessage = payload['error']?.toString() ?? 'Gagal menghitung';
        });
      }
    } on TimeoutException {
      setState(() {
        _errorMessage = 'Server Python terlalu lama merespons';
      });
    } catch (_) {
      setState(() {
        _errorMessage = 'Jalankan server Python di localhost:8000';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCalculating = false;
        });
      }
    }
  }

  void _clear() {
    setState(() {
      _expression = '';
      _display = '0';
      _errorMessage = null;
      _resultShown = false;
    });
  }

  void _backspace() {
    if (_isCalculating) {
      return;
    }

    setState(() {
      _errorMessage = null;
      _resultShown = false;
      if (_expression.isNotEmpty) {
        _expression = _expression.substring(0, _expression.length - 1);
      }
      _display = _expression.isEmpty ? '0' : _expression;
    });
  }

  void _inputDigit(String digit) {
    if (_isCalculating) {
      return;
    }

    setState(() {
      _errorMessage = null;
      if (_resultShown) {
        _expression = digit;
        _resultShown = false;
      } else {
        _expression += digit;
      }
      _display = _expression;
    });
  }

  void _inputDecimal() {
    if (_isCalculating) {
      return;
    }

    setState(() {
      _errorMessage = null;
      if (_resultShown) {
        _expression = '0.';
        _resultShown = false;
      } else if (_expression.isEmpty || _endsWithOperator(_expression)) {
        _expression += '0.';
      } else if (!_currentNumberContainsDecimal()) {
        _expression += '.';
      }
      _display = _expression;
    });
  }

  void _inputOperator(String operator) {
    if (_isCalculating) {
      return;
    }

    setState(() {
      _errorMessage = null;
      _resultShown = false;

      if (_expression.isEmpty) {
        if (operator == '-') {
          _expression = '-';
        }
      } else if (_endsWithOperator(_expression)) {
        _expression =
            _expression.substring(0, _expression.length - 1) + operator;
      } else {
        _expression += operator;
      }

      _display = _expression.isEmpty ? '0' : _expression;
    });
  }

  void _inputPercent() {
    if (_isCalculating || _expression.isEmpty) {
      return;
    }

    setState(() {
      _errorMessage = null;
      _resultShown = false;
      if (!_endsWithOperator(_expression) &&
          !_expression.endsWith('.') &&
          !_expression.endsWith('%')) {
        _expression += '%';
      }
      _display = _expression;
    });
  }

  bool _currentNumberContainsDecimal() {
    final operatorIndexes = _operators.map(_expression.lastIndexOf);
    final lastOperatorIndex = operatorIndexes.reduce(
      (value, element) => value > element ? value : element,
    );
    return _expression.substring(lastOperatorIndex + 1).contains('.');
  }

  bool _endsWithOperator(String value) {
    return value.isNotEmpty && _operators.contains(value[value.length - 1]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDDE4E7)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A233238),
                      blurRadius: 24,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _CalculatorHeader(),
                      const SizedBox(height: 16),
                      _CalculatorDisplay(
                        expression: _expression,
                        display: _display,
                        errorMessage: _errorMessage,
                        isCalculating: _isCalculating,
                      ),
                      const SizedBox(height: 14),
                      _ButtonGrid(
                        onClear: _clear,
                        onBackspace: _backspace,
                        onPercent: _inputPercent,
                        onDigit: _inputDigit,
                        onDecimal: _inputDecimal,
                        onOperator: _inputOperator,
                        onCalculate: _calculate,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalculatorHeader extends StatelessWidget {
  const _CalculatorHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE4F4F1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.calculate_outlined, color: Color(0xFF0B6E69)),
        ),
        const SizedBox(width: 12),
        Text(
          'Kakulator',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF1B2528),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CalculatorDisplay extends StatelessWidget {
  const _CalculatorDisplay({
    required this.expression,
    required this.display,
    required this.errorMessage,
    required this.isCalculating,
  });

  final String expression;
  final String display;
  final String? errorMessage;
  final bool isCalculating;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 148,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF202829),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            expression.isEmpty ? ' ' : expression,
            key: const Key('calculator-expression'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFFBFD7D4),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Text(
              isCalculating ? '...' : display,
              key: ValueKey('$display-$isCalculating'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 44,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(
            height: 22,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                errorMessage ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFFFC857),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ButtonGrid extends StatelessWidget {
  const _ButtonGrid({
    required this.onClear,
    required this.onBackspace,
    required this.onPercent,
    required this.onDigit,
    required this.onDecimal,
    required this.onOperator,
    required this.onCalculate,
  });

  final VoidCallback onClear;
  final VoidCallback onBackspace;
  final VoidCallback onPercent;
  final ValueChanged<String> onDigit;
  final VoidCallback onDecimal;
  final ValueChanged<String> onOperator;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ButtonRow(
          children: [
            _CalcButton(
              label: 'C',
              tone: _ButtonTone.warning,
              onPressed: onClear,
            ),
            _CalcButton(
              icon: Icons.backspace_outlined,
              tooltip: 'Hapus',
              tone: _ButtonTone.utility,
              onPressed: onBackspace,
            ),
            _CalcButton(
              label: '%',
              tone: _ButtonTone.utility,
              onPressed: onPercent,
            ),
            _CalcButton(
              label: '/',
              tone: _ButtonTone.operator,
              onPressed: () => onOperator('/'),
            ),
          ],
        ),
        _ButtonRow(
          children: [
            _CalcButton(label: '7', onPressed: () => onDigit('7')),
            _CalcButton(label: '8', onPressed: () => onDigit('8')),
            _CalcButton(label: '9', onPressed: () => onDigit('9')),
            _CalcButton(
              label: 'x',
              tone: _ButtonTone.operator,
              onPressed: () => onOperator('x'),
            ),
          ],
        ),
        _ButtonRow(
          children: [
            _CalcButton(label: '4', onPressed: () => onDigit('4')),
            _CalcButton(label: '5', onPressed: () => onDigit('5')),
            _CalcButton(label: '6', onPressed: () => onDigit('6')),
            _CalcButton(
              label: '-',
              tone: _ButtonTone.operator,
              onPressed: () => onOperator('-'),
            ),
          ],
        ),
        _ButtonRow(
          children: [
            _CalcButton(label: '1', onPressed: () => onDigit('1')),
            _CalcButton(label: '2', onPressed: () => onDigit('2')),
            _CalcButton(label: '3', onPressed: () => onDigit('3')),
            _CalcButton(
              label: '+',
              tone: _ButtonTone.operator,
              onPressed: () => onOperator('+'),
            ),
          ],
        ),
        _ButtonRow(
          children: [
            _CalcButton(label: '0', flex: 2, onPressed: () => onDigit('0')),
            _CalcButton(label: '.', onPressed: onDecimal),
            _CalcButton(
              label: '=',
              tone: _ButtonTone.equals,
              onPressed: onCalculate,
            ),
          ],
        ),
      ],
    );
  }
}

class _ButtonRow extends StatelessWidget {
  const _ButtonRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: children),
    );
  }
}

enum _ButtonTone { number, operator, utility, warning, equals }

class _CalcButton extends StatelessWidget {
  const _CalcButton({
    this.label,
    this.icon,
    this.tooltip,
    this.tone = _ButtonTone.number,
    this.flex = 1,
    required this.onPressed,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final String? tooltip;
  final _ButtonTone tone;
  final int flex;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      _ButtonTone.number => _ButtonColors(
        background: const Color(0xFFF6F8F9),
        foreground: const Color(0xFF1C272B),
      ),
      _ButtonTone.operator => _ButtonColors(
        background: const Color(0xFFE4F4F1),
        foreground: const Color(0xFF0B6E69),
      ),
      _ButtonTone.utility => _ButtonColors(
        background: const Color(0xFFE9EEF1),
        foreground: const Color(0xFF39484E),
      ),
      _ButtonTone.warning => _ButtonColors(
        background: const Color(0xFFFFE9D6),
        foreground: const Color(0xFF9A4B00),
      ),
      _ButtonTone.equals => _ButtonColors(
        background: const Color(0xFFB85C38),
        foreground: Colors.white,
      ),
    };

    final button = SizedBox(
      height: 58,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.background,
          foregroundColor: colors.foreground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: EdgeInsets.zero,
          textStyle: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        child: icon == null
            ? Text(label!)
            : Icon(icon, size: 22, semanticLabel: tooltip),
      ),
    );

    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: tooltip == null
            ? button
            : Tooltip(message: tooltip!, child: button),
      ),
    );
  }
}

class _ButtonColors {
  const _ButtonColors({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}
