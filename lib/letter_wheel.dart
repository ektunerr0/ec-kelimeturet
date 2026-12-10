import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Harf çemberi. Parmağı harflerin üstünde kaydırarak kelime seçilir;
/// parmak kalkınca [onSubmit] çağrılır. Bir önceki harfe dönmek son harfi siler.
class LetterWheel extends StatefulWidget {
  const LetterWheel({
    super.key,
    required this.letters,
    required this.order,
    required this.selection,
    required this.size,
    required this.onChanged,
    required this.onSubmit,
  });

  final List<String> letters;

  /// order[k] = k. konumda duran harfin numarası (karıştırınca değişir).
  final List<int> order;
  final List<int> selection;
  final double size;
  final ValueChanged<List<int>> onChanged;
  final VoidCallback onSubmit;

  @override
  State<LetterWheel> createState() => _LetterWheelState();
}

class _LetterWheelState extends State<LetterWheel> {
  bool _dragging = false;
  Offset? _finger;

  int get n => widget.letters.length;
  double get tile {
    final f = n <= 4 ? 0.27 : n == 5 ? 0.25 : n == 6 ? 0.23 : n == 7 ? 0.215 : 0.2;
    return widget.size * f;
  }

  Offset _center(int letterIndex) {
    final k = widget.order.indexOf(letterIndex);
    final a = -math.pi / 2 + k * 2 * math.pi / n;
    final r = widget.size * 0.34;
    final c = widget.size / 2;
    return Offset(c + r * math.cos(a), c + r * math.sin(a));
  }

  int? _hit(Offset p) {
    for (var i = 0; i < n; i++) {
      if ((_center(i) - p).distance <= tile * 0.62) return i;
    }
    return null;
  }

  void _down(Offset p) {
    final i = _hit(p);
    if (i == null) return;
    _dragging = true;
    _finger = p;
    HapticFeedback.selectionClick();
    widget.onChanged([i]);
  }

  void _move(Offset p) {
    if (!_dragging) return;
    setState(() => _finger = p);
    final i = _hit(p);
    if (i == null) return;
    final sel = widget.selection;
    if (!sel.contains(i)) {
      HapticFeedback.selectionClick();
      widget.onChanged([...sel, i]);
    } else if (sel.length > 1 && sel[sel.length - 2] == i) {
      widget.onChanged(sel.sublist(0, sel.length - 1));
    }
  }

  void _up() {
    if (!_dragging) return;
    _dragging = false;
    setState(() => _finger = null);
    widget.onSubmit();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final t = tile;
    return Listener(
      onPointerDown: (e) => _down(e.localPosition),
      onPointerMove: (e) => _move(e.localPosition),
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.09),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 3),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _LinePainter(
                  [for (final i in widget.selection) _center(i)],
                  _dragging ? _finger : null,
                ),
              ),
            ),
            for (var i = 0; i < n; i++)
              AnimatedPositioned(
                key: ValueKey(i),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                left: _center(i).dx - t / 2,
                top: _center(i).dy - t / 2,
                width: t,
                height: t,
                child: _Tile(
                  letter: widget.letters[i],
                  on: widget.selection.contains(i),
                  size: t,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.letter, required this.on, required this.size});
  final String letter;
  final bool on;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? AppColors.selecting : AppColors.cell,
        boxShadow: [
          BoxShadow(
            color: on ? AppColors.goldDark : const Color(0xFFC9B48F),
            offset: const Offset(0, 4),
          ),
          const BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 6)),
        ],
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: size * 0.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points, this.finger);
  final List<Offset> points;
  final Offset? finger;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final p = Paint()
      ..color = AppColors.selecting.withValues(alpha: 0.85)
      ..strokeWidth = size.width * 0.028
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final o in points.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    if (finger != null) path.lineTo(finger!.dx, finger!.dy);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}
