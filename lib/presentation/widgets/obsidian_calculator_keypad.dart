import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ObsidianCalculatorKeypad extends StatefulWidget {
  final double initialAmount;
  final ValueChanged<double> onAmountChanged;
  final ValueChanged<String>? onFormulaChanged;

  const ObsidianCalculatorKeypad({
    super.key,
    required this.initialAmount,
    required this.onAmountChanged,
    this.onFormulaChanged,
  });

  @override
  State<ObsidianCalculatorKeypad> createState() => _ObsidianCalculatorKeypadState();
}

class _ObsidianCalculatorKeypadState extends State<ObsidianCalculatorKeypad> {
  String _expression = '';
  int? _pressedRow;
  int? _pressedCol;

  // Remembers the last glow direction per cell so fade-out stays anchored to the right edge
  final Map<int, Alignment> _lastGlowAlign = {};

  static const List<List<String>> _grid = [
    ['AC', '%', '⌫', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['00', '0', '.', '='],
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount > 0) {
      if (widget.initialAmount == widget.initialAmount.truncateToDouble()) {
        _expression = widget.initialAmount.toInt().toString();
      } else {
        _expression = widget.initialAmount.toStringAsFixed(2);
      }
    }
  }

  bool _isOperator(String ch) =>
      ch == '+' || ch == '-' || ch == '−' || ch == '×' || ch == '÷';

  void _onKeyPressed(String key) {
    HapticFeedback.lightImpact();

    setState(() {
      if (key == 'AC') {
        _expression = '';
        widget.onAmountChanged(0.0);
        widget.onFormulaChanged?.call('');
        return;
      }

      if (key == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
        _evaluateAndNotify();
        return;
      }

      if (key == '=') {
        final result = _evaluateExpression(_expression);
        if (result != null && result >= 0) {
          if (result == result.truncateToDouble()) {
            _expression = result.toInt().toString();
          } else {
            _expression = result
                .toStringAsFixed(2)
                .replaceAll(RegExp(r'0+$'), '')
                .replaceAll(RegExp(r'\.$'), '');
          }
          widget.onAmountChanged(result);
          widget.onFormulaChanged?.call(_expression);
        }
        return;
      }

      if (key == '%') {
        if (_expression.isEmpty) return;
        final match = RegExp(r'(\d+\.?\d*)$').firstMatch(_expression);
        if (match != null) {
          final numStr = match.group(1)!;
          final val = double.tryParse(numStr);
          if (val != null) {
            final pct = val / 100.0;
            final pctStr = pct
                .toStringAsFixed(4)
                .replaceAll(RegExp(r'0+$'), '')
                .replaceAll(RegExp(r'\.$'), '');
            _expression = _expression.substring(0, match.start) + pctStr;
            _evaluateAndNotify();
          }
        }
        return;
      }

      final normalizedKey = key == '−' ? '-' : key;

      if (_isOperator(normalizedKey)) {
        if (_expression.isEmpty) return;
        final lastChar = _expression[_expression.length - 1];
        if (_isOperator(lastChar)) {
          _expression =
              _expression.substring(0, _expression.length - 1) + normalizedKey;
        } else {
          _expression += normalizedKey;
        }
      } else if (key == '.') {
        final parts = _expression.split(RegExp(r'[+\-×÷]'));
        final currentNum = parts.isNotEmpty ? parts.last : '';
        if (!currentNum.contains('.')) {
          if (currentNum.isEmpty) {
            _expression += '0.';
          } else {
            _expression += '.';
          }
        }
      } else if (key == '00') {
        final parts = _expression.split(RegExp(r'[+\-×÷]'));
        final currentNum = parts.isNotEmpty ? parts.last : '';
        if (currentNum.isEmpty || currentNum == '0') {
          if (currentNum.isEmpty) _expression += '0';
        } else {
          _expression += '00';
        }
      } else {
        if (_expression == '0') {
          _expression = key;
        } else {
          _expression += key;
        }
      }

      _evaluateAndNotify();
    });
  }

  void _evaluateAndNotify() {
    widget.onFormulaChanged?.call(_expression);
    final result = _evaluateExpression(_expression);
    if (result != null && result >= 0) {
      widget.onAmountChanged(result);
    } else if (_expression.isEmpty) {
      widget.onAmountChanged(0.0);
    }
  }

  double? _evaluateExpression(String expr) {
    if (expr.isEmpty) return 0.0;

    String clean = expr.trim();
    while (clean.isNotEmpty && _isOperator(clean[clean.length - 1])) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.isEmpty) return 0.0;

    try {
      final tokens = <String>[];
      final buffer = StringBuffer();

      for (int i = 0; i < clean.length; i++) {
        final ch = clean[i];
        if (_isOperator(ch)) {
          if (buffer.isNotEmpty) {
            tokens.add(buffer.toString());
            buffer.clear();
          }
          tokens.add(ch);
        } else {
          buffer.write(ch);
        }
      }
      if (buffer.isNotEmpty) {
        tokens.add(buffer.toString());
      }

      if (tokens.isEmpty) return 0.0;

      int i = 0;
      final pass1 = <String>[];
      while (i < tokens.length) {
        if (i + 2 < tokens.length &&
            (tokens[i + 1] == '×' || tokens[i + 1] == '÷')) {
          final left = double.tryParse(tokens[i]) ?? 0.0;
          final op = tokens[i + 1];
          final right = double.tryParse(tokens[i + 2]) ?? 0.0;
          double res = left;
          if (op == '×') res = left * right;
          if (op == '÷') res = right != 0 ? left / right : left;
          tokens[i + 2] = res.toString();
          i += 2;
        } else {
          pass1.add(tokens[i]);
          i++;
        }
      }

      double total = double.tryParse(pass1[0]) ?? 0.0;
      for (int j = 1; j + 1 < pass1.length; j += 2) {
        final op = pass1[j];
        final right = double.tryParse(pass1[j + 1]) ?? 0.0;
        if (op == '+') total += right;
        if (op == '-' || op == '−') total -= right;
      }

      return total < 0 ? 0.0 : total;
    } catch (_) {
      return null;
    }
  }

  Alignment? _neighborGlowAlignment(int row, int col) {
    if (_pressedRow == null || _pressedCol == null) return null;
    final dr = _pressedRow! - row;
    final dc = _pressedCol! - col;
    if (dr.abs() + dc.abs() != 1) return null;
    if (dr == -1) return Alignment.topCenter;
    if (dr == 1) return Alignment.bottomCenter;
    if (dc == -1) return Alignment.centerLeft;
    if (dc == 1) return Alignment.centerRight;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_grid.length, (r) {
        final row = _grid[r];
        return Padding(
          padding: EdgeInsets.only(bottom: r < _grid.length - 1 ? 8 : 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(row.length, (c) {
              return _buildCircularKey(row[c], r, c);
            }),
          ),
        );
      }),
    );
  }

  Widget _buildKeyContent(String label) {
    switch (label) {
      case '⌫':
        return Icon(
          Icons.backspace_outlined,
          size: 18,
          color: Colors.white.withOpacity(0.92),
        );
      case '+':
        return const Icon(Icons.add_rounded, size: 22, color: Colors.white);
      case '−':
        return const Icon(Icons.remove_rounded, size: 22, color: Colors.white);
      case '×':
        return const Icon(Icons.close_rounded, size: 21, color: Colors.white);
      case '÷':
        return SizedBox(
          width: 18,
          height: 18,
          child: CustomPaint(painter: _DividePainter()),
        );
      case '=':
        return SizedBox(
          width: 18,
          height: 18,
          child: CustomPaint(painter: _EqualsPainter()),
        );
      default:
        return Text(
          label,
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
          style: TextStyle(
            height: 1.0,
            color: Colors.white.withOpacity(0.95),
            fontSize: (label == 'AC' || label == '00') ? 14 : 17.5,
            fontWeight: FontWeight.w600,
            fontFamily: 'PlusJakartaSans',
          ),
        );
    }
  }

  Widget _buildCircularKey(String label, int row, int col) {
    final cellKey = row * 4 + col;
    final isPressed = _pressedRow == row && _pressedCol == col;
    final glowAlign = _neighborGlowAlignment(row, col);
    if (glowAlign != null) {
      _lastGlowAlign[cellKey] = glowAlign;
    }
    final activeGlowAlign = glowAlign ?? _lastGlowAlign[cellKey];
    final isEquals = label == '=';

    return GestureDetector(
      onTapDown: (_) => setState(() {
        _pressedRow = row;
        _pressedCol = col;
      }),
      onTapUp: (_) {
        setState(() {
          _pressedRow = null;
          _pressedCol = null;
        });
        _onKeyPressed(label);
      },
      onTapCancel: () => setState(() {
        _pressedRow = null;
        _pressedCol = null;
      }),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: isPressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 50,
          height: 50,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isEquals
                ? Colors.white.withOpacity(isPressed ? 0.36 : 0.24)
                : Colors.white.withOpacity(isPressed ? 0.22 : 0.08),
            border: Border.all(
              color: isEquals
                  ? Colors.white.withOpacity(0.80)
                  : isPressed
                      ? Colors.white.withOpacity(0.65)
                      : Colors.white.withOpacity(0.16),
              width: isEquals || isPressed ? 1.3 : 0.9,
            ),
            boxShadow: isEquals
                ? [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.26),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Smooth fade-in / fade-out edge glow emerging from pressed neighbor
              if (activeGlowAlign != null)
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: glowAlign != null ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: Alignment(
                            activeGlowAlign.x * 1.15,
                            activeGlowAlign.y * 1.15,
                          ),
                          radius: 0.72,
                          colors: [
                            Colors.white.withOpacity(0.48),
                            Colors.white.withOpacity(0.12),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              _buildKeyContent(label),
            ],
          ),
        ),
      ),
    );
  }
}

class _DividePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final cy = size.height / 2;
    final cx = size.width / 2;
    canvas.drawLine(Offset(2, cy), Offset(size.width - 2, cy), paint);
    canvas.drawCircle(Offset(cx, cy - 5.2), 1.5, paint..style = PaintingStyle.fill);
    canvas.drawCircle(Offset(cx, cy + 5.2), 1.5, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EqualsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    final cy = size.height / 2;
    canvas.drawLine(Offset(2, cy - 3.2), Offset(size.width - 2, cy - 3.2), paint);
    canvas.drawLine(Offset(2, cy + 3.2), Offset(size.width - 2, cy + 3.2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
