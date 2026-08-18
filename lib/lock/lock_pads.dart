import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _primary = Color(0xFF2036BD);
const _text = Color(0xFF191C1D);

class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onSubmit,
    this.length = 4,
  });

  final int length;
  final Future<bool> Function(String pin) onSubmit;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _value = '';
  bool _busy = false;
  bool _wrong = false;

  Future<void> _append(String digit) async {
    if (_busy || _value.length >= widget.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _wrong = false;
      _value += digit;
    });
    if (_value.length == widget.length) {
      setState(() => _busy = true);
      final ok = await widget.onSubmit(_value);
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (!ok) {
          _wrong = true;
          _value = '';
        }
      });
    }
  }

  void _backspace() {
    if (_busy || _value.isEmpty) return;
    setState(() {
      _wrong = false;
      _value = _value.substring(0, _value.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (index) {
            final filled = index < _value.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: const Cubic(0.23, 1, 0.32, 1),
              width: 14,
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _wrong
                    ? const Color(0xFFD32F2F)
                    : filled
                    ? _primary
                    : const Color(0xFFD8D8DE),
              ),
            );
          }),
        ),
        const SizedBox(height: 28),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final digit in row)
                  _Key(label: digit, onTap: () => _append(digit)),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 76, height: 76),
            _Key(label: '0', onTap: () => _append('0')),
            _Key(
              icon: Icons.backspace_outlined,
              onTap: _backspace,
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({this.label, this.icon, required this.onTap});

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFF2F2F7),
            shape: BoxShape.circle,
          ),
          child: widget.icon != null
              ? Icon(widget.icon, color: _text)
              : Text(
                  widget.label ?? '',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: _text,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
        ),
      ),
    );
  }
}

class PatternPad extends StatefulWidget {
  const PatternPad({
    super.key,
    required this.onComplete,
    this.error = false,
  });

  final Future<bool> Function(List<int> pattern) onComplete;
  final bool error;

  @override
  State<PatternPad> createState() => _PatternPadState();
}

class _PatternPadState extends State<PatternPad> {
  final List<int> _selected = [];
  Offset? _finger;
  bool _busy = false;

  int? _hit(Offset local, Size size) {
    const cells = 3;
    final cellW = size.width / cells;
    final cellH = size.height / cells;
    for (var i = 0; i < 9; i++) {
      final col = i % 3;
      final row = i ~/ 3;
      final center = Offset(cellW * (col + 0.5), cellH * (row + 0.5));
      if ((local - center).distance <= 28) return i;
    }
    return null;
  }

  void _select(int index) {
    if (_selected.contains(index)) return;
    HapticFeedback.selectionClick();
    setState(() => _selected.add(index));
  }

  Future<void> _finish() async {
    if (_busy) return;
    final pattern = List<int>.from(_selected);
    setState(() {
      _finger = null;
    });
    if (pattern.length < 4) {
      setState(_selected.clear);
      return;
    }
    setState(() => _busy = true);
    final ok = await widget.onComplete(pattern);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onPanStart: (details) {
              if (_busy) return;
              setState(_selected.clear);
              final hit = _hit(details.localPosition, size);
              if (hit != null) _select(hit);
              setState(() => _finger = details.localPosition);
            },
            onPanUpdate: (details) {
              if (_busy) return;
              final hit = _hit(details.localPosition, size);
              if (hit != null) _select(hit);
              setState(() => _finger = details.localPosition);
            },
            onPanEnd: (_) => _finish(),
            onPanCancel: _finish,
            child: CustomPaint(
              painter: _PatternPainter(
                selected: _selected,
                finger: _finger,
                error: widget.error,
              ),
              child: const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({
    required this.selected,
    required this.finger,
    required this.error,
  });

  final List<int> selected;
  final Offset? finger;
  final bool error;

  @override
  void paint(Canvas canvas, Size size) {
    final color = error ? const Color(0xFFD32F2F) : _primary;
    final cellW = size.width / 3;
    final cellH = size.height / 3;
    Offset center(int i) => Offset(
      cellW * ((i % 3) + 0.5),
      cellH * ((i ~/ 3) + 0.5),
    );

    final line = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < selected.length - 1; i++) {
      canvas.drawLine(center(selected[i]), center(selected[i + 1]), line);
    }
    if (selected.isNotEmpty && finger != null) {
      canvas.drawLine(center(selected.last), finger!, line);
    }

    for (var i = 0; i < 9; i++) {
      final c = center(i);
      final active = selected.contains(i);
      canvas.drawCircle(
        c,
        16,
        Paint()..color = active ? color : const Color(0xFFD8D8DE),
      );
      canvas.drawCircle(c, 8, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.finger != finger ||
        oldDelegate.error != error;
  }
}
