import 'package:flutter/foundation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sfx.dart';
import 'theme.dart';
import 'tiles.dart';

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
  // Parmağın yeri ayrı tutulur: parmak her kıpırdadığında bütün çark değil, sadece çizgi yeniden çizilir.
  final _finger = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _finger.dispose();
    super.dispose();
  }

  int get n => widget.letters.length;
  double get tile {
    final f = n <= 4
        ? 0.27
        : n == 5
            ? 0.25
            : n == 6
                ? 0.23
                : n == 7
                    ? 0.215
                    : 0.2;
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
    _finger.value = p;
    HapticFeedback.selectionClick();
    Sfx.letter(1);
    widget.onChanged([i]);
  }

  void _move(Offset p) {
    if (!_dragging) return;
    _finger.value = p;
    final i = _hit(p);
    if (i == null) return;
    final sel = widget.selection;
    if (!sel.contains(i)) {
      HapticFeedback.selectionClick();
      Sfx.letter(sel.length + 1);
      widget.onChanged([...sel, i]);
    } else if (sel.length > 1 && sel[sel.length - 2] == i) {
      widget.onChanged(sel.sublist(0, sel.length - 1));
    }
  }

  void _up() {
    if (!_dragging) return;
    _dragging = false;
    _finger.value = null;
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
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF5A1830), Color(0xFF2A0612)],
                      stops: [0.3, 1],
                    ),
                    border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.55),
                        width: 3),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black54,
                          blurRadius: 18,
                          offset: Offset(0, 8)),
                      BoxShadow(
                          color: Color(0x33FFD86B),
                          blurRadius: 0,
                          spreadRadius: 6),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LinePainter(
                    [for (final i in widget.selection) _center(i)],
                    _finger,
                  ),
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
                child: RepaintBoundary(
                  child: _Tile(
                    letter: widget.letters[i],
                    on: widget.selection.contains(i),
                    size: t,
                  ),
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
    return AnimatedScale(
      scale: on ? 1.1 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutBack,
      child: LetterTile(
        letter: letter,
        size: size,
        height: size * 0.92,
        circle: true,
        fontScale: 0.6,
        kind: on ? TileKind.gold : TileKind.cream,
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points, this.finger) : super(repaint: finger);
  final List<Offset> points;
  final ValueListenable<Offset?> finger;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final o in points.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    final f = finger.value;
    if (f != null) path.lineTo(f.dx, f.dy);
    final w = size.width * 0.034;
    canvas.drawPath(
        path,
        stroke(AppColors.gold.withValues(alpha: 0.35), w * 2.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(path, stroke(AppColors.goldDark, w));
    canvas.drawPath(path, stroke(AppColors.goldLight, w * 0.45));
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      !listEquals(old.points, points);
}
