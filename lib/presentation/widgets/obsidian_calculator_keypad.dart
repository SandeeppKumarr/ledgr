import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ObsidianCalculatorKeypad extends StatefulWidget {
  final double initialAmount;
  final Color accentColor;
  final ValueChanged<double> onAmountChanged;
  final ValueChanged<String>? onFormulaChanged;

  const ObsidianCalculatorKeypad({
    super.key,
    this.initialAmount = 0.0,
    required this.accentColor,
    required this.onAmountChanged,
    this.onFormulaChanged,
  });

  @override
  State<ObsidianCalculatorKeypad> createState() => ObsidianCalculatorKeypadState();
}

class ObsidianCalculatorKeypadState extends State<ObsidianCalculatorKeypad> {
  String _input = '';
  double _currentValue = 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount > 0) {
      _input = widget.initialAmount.toStringAsFixed(2);
      _currentValue = widget.initialAmount;
    } else {
      _input = '0';
      _currentValue = 0.0;
    }
  }

  double get currentValue => _currentValue;
  String get formula => _input;

  void _onKeyPress(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'C') {
        _input = '0';
        _currentValue = 0.0;
      } else if (key == '⌫') {
        if (_input.length > 1) {
          _input = _input.substring(0, _input.length - 1).trim();
          if (_input.isEmpty) _input = '0';
        } else {
          _input = '0';
        }
        _currentValue = _evaluateExpression(_input);
      } else if (key == '=') {
        _currentValue = _evaluateExpression(_input);
        _input = _currentValue.toStringAsFixed(2);
        if (_input.endsWith('.00')) {
          _input = _input.substring(0, _input.length - 3);
        }
      } else if (['+', '-', '×', '÷'].contains(key)) {
        if (_input.isNotEmpty) {
          final lastChar = _input[_input.length - 1];
          if (['+', '-', '×', '÷'].contains(lastChar)) {
            _input = '${_input.substring(0, _input.length - 1)}$key ';
          } else {
            // Evaluate current expression first if already contains an operator
            _currentValue = _evaluateExpression(_input);
            _input = '$_input $key ';
          }
        }
      } else if (key == '.') {
        // Prevent multiple decimals in the last number segment
        final parts = _input.split(RegExp(r'[+\-×÷]'));
        final lastPart = parts.isNotEmpty ? parts.last.trim() : '';
        if (!lastPart.contains('.')) {
          _input = _input == '0' ? '0.' : '$_input.';
        }
      } else {
        // Digit (0-9)
        if (_input == '0') {
          _input = key;
        } else {
          _input += key;
        }
        _currentValue = _evaluateExpression(_input);
      }
    });

    widget.onAmountChanged(_currentValue);
    widget.onFormulaChanged?.call(_input);
  }

  double _evaluateExpression(String expr) {
    try {
      final sanitized = expr.replaceAll(' ', '');
      if (sanitized.isEmpty) return 0.0;

      // Tokenize numbers and operators
      final tokens = <String>[];
      var currentNum = '';

      for (int i = 0; i < sanitized.length; i++) {
        final ch = sanitized[i];
        if (['+', '-', '×', '÷'].contains(ch)) {
          if (currentNum.isNotEmpty) {
            tokens.add(currentNum);
            currentNum = '';
          }
          tokens.add(ch);
        } else {
          currentNum += ch;
        }
      }
      if (currentNum.isNotEmpty) {
        tokens.add(currentNum);
      }

      if (tokens.isEmpty) return 0.0;
      if (tokens.length == 1) {
        return double.tryParse(tokens[0]) ?? 0.0;
      }

      // First pass: Handle multiplication (×) and division (÷)
      final intermediate = <String>[];
      int i = 0;
      while (i < tokens.length) {
        final token = tokens[i];
        if (token == '×' || token == '÷') {
          if (intermediate.isNotEmpty && i + 1 < tokens.length) {
            final prev = double.tryParse(intermediate.removeLast()) ?? 0.0;
            final next = double.tryParse(tokens[i + 1]) ?? 0.0;
            final res = token == '×' ? prev * next : (next != 0 ? prev / next : 0.0);
            intermediate.add(res.toString());
            i += 2;
            continue;
          }
        }
        intermediate.add(token);
        i++;
      }

      // Second pass: Handle addition (+) and subtraction (-)
      if (intermediate.isEmpty) return 0.0;
      double result = double.tryParse(intermediate[0]) ?? 0.0;
      for (int j = 1; j < intermediate.length; j += 2) {
        if (j + 1 >= intermediate.length) break;
        final op = intermediate[j];
        final next = double.tryParse(intermediate[j + 1]) ?? 0.0;
        if (op == '+') {
          result += next;
        } else if (op == '-') {
          result -= next;
        }
      }
      return result.clamp(0.0, 999999999.0);
    } catch (_) {
      return 0.0;
    }
  }

  Widget _buildKey(String label, {bool isOperator = false, bool isAction = false, int flex = 1}) {
    final Color bgColor;
    final Color textColor;
    final Color borderColor;

    if (isOperator) {
      bgColor = widget.accentColor.withOpacity(0.16);
      textColor = widget.accentColor;
      borderColor = widget.accentColor.withOpacity(0.35);
    } else if (isAction) {
      bgColor = Colors.white.withOpacity(0.10);
      textColor = Colors.white.withOpacity(0.90);
      borderColor = Colors.white.withOpacity(0.18);
    } else {
      bgColor = Colors.white.withOpacity(0.06);
      textColor = Colors.white;
      borderColor = Colors.white.withOpacity(0.10);
    }

    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        child: GestureDetector(
          onTap: () => _onKeyPress(label),
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.20),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: isOperator ? 17 : 16,
                fontWeight: isOperator ? FontWeight.w700 : FontWeight.w600,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _buildKey('7'),
            _buildKey('8'),
            _buildKey('9'),
            _buildKey('÷', isOperator: true),
          ],
        ),
        Row(
          children: [
            _buildKey('4'),
            _buildKey('5'),
            _buildKey('6'),
            _buildKey('×', isOperator: true),
          ],
        ),
        Row(
          children: [
            _buildKey('1'),
            _buildKey('2'),
            _buildKey('3'),
            _buildKey('-', isOperator: true),
          ],
        ),
        Row(
          children: [
            _buildKey('C', isAction: true),
            _buildKey('0'),
            _buildKey('.'),
            _buildKey('+', isOperator: true),
          ],
        ),
        Row(
          children: [
            _buildKey('⌫', isAction: true, flex: 2),
            _buildKey('=', isOperator: true, flex: 2),
          ],
        ),
      ],
    );
  }
}
