import 'package:flutter/material.dart';

class AppColors {
  // Arka plan: bordo keçe
  static const bgTop = Color(0xFF7A1F35);
  static const bgBottom = Color(0xFF2E0A14);

  static const gold = Color(0xFFFFB627);
  static const goldDark = Color(0xFFE08E00);
  static const ink = Color(0xFF3B2410);

  // Petek renkleri
  static const cell = Color(0xFFFFF1CF); // boş petek
  static const cellBorder = Color(0xFFE2A93B);
  static const selecting = Color(0xFFFFD23F); // kaydırırken: sarı
  static const correct = Color(0xFF2ECC71); // doğru: yeşil
  static const found = Color(0xFF3FAE5A); // bulunmuş kelime
  static const wrong = Color(0xFFE53935); // yanlış: kırmızı
  static const hint = Color(0xFF29B6F6); // joker ile gösterilen harf
}

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, AppColors.bgBottom],
        ),
      ),
      child: child,
    );
  }
}

/// Poker çipi şeklinde para simgesi.
class ChipIcon extends StatelessWidget {
  const ChipIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ChipPainter());
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFD32F2F));
    final notch = Paint()..color = Colors.white;
    for (var k = 0; k < 8; k++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(k * 3.14159265 / 4);
      canvas.drawRect(Rect.fromCenter(center: Offset(0, -r * 0.82), width: r * 0.28, height: r * 0.34), notch);
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.58, Paint()..color = Colors.white);
    canvas.drawCircle(c, r * 0.46, Paint()..color = const Color(0xFFD32F2F));
    canvas.drawCircle(
      c,
      r * 0.98,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Çip sayacı. Dokunulunca [onTap] (genelde mağaza) açılır.
class ChipCounter extends StatelessWidget {
  const ChipCounter({super.key, required this.chips, this.onTap});
  final int chips;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChipIcon(size: 22),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                '$chips',
                key: ValueKey(chips),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.add_circle, color: AppColors.gold, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
