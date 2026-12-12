import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sfx.dart';

/// Harf Kaydır renk paleti: bordo keçe, altın, krem. Tek vurgu rengi: turkuaz
/// (reklam / ücretsiz ödül butonları).
class AppColors {
  // Arka plan: bordo keçe
  static const bgTop = Color(0xFF7A1F35);
  static const bgBottom = Color(0xFF2E0A14);
  static const plum = Color(0xFF4A1226); // paneller
  static const plumDeep = Color(0xFF32091A);

  static const gold = Color(0xFFFFB627);
  static const goldLight = Color(0xFFFFD86B);
  static const goldDark = Color(0xFFD98500);
  static const ink = Color(0xFF3B2410);

  static const cream = Color(0xFFFFF1CF);
  static const creamDark = Color(0xFFE5CC9A);

  static const teal = Color(0xFF1FB8A6);
  static const tealDark = Color(0xFF0E8577);

  // Petek renkleri
  static const cell = cream; // boş petek
  static const cellBorder = Color(0xFFE2A93B);
  static const selecting = Color(0xFFFFD23F); // kaydırırken: sarı
  static const correct = Color(0xFF3DBE6A); // doğru
  static const found = Color(0xFF3FAE5A);
  static const wrong = Color(0xFFE0524D); // yanlış
  static const hint = teal; // joker ile gösterilen / reklam
}

const kFont = 'Baloo2';

/// Başlıklar için hafif kabartmalı yazı stili.
TextStyle display(double size,
        {Color color = Colors.white, FontWeight w = FontWeight.w800}) =>
    TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: w,
      color: color,
      height: 1.1,
      shadows: const [
        Shadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 2)
      ],
    );

// ---------------------------------------------------------------------------
// Arka plan: renk geçişi + üstte ışık + silik harf deseni + kenar karartması
// ---------------------------------------------------------------------------

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, Color(0xFF55142A), AppColors.bgBottom],
          stops: [0, 0.55, 1],
        ),
      ),
      // Desen kendi katmanında bir kez çizilir; üstteki animasyonlar onu her karede yeniden çizdirmez.
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
              child: CustomPaint(painter: _PatternPainter(), isComplex: true)),
          child,
        ],
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  static const _letters = 'HARFKAYDIRŞĞÇÖÜİ';

  @override
  void paint(Canvas canvas, Size size) {
    // Üstte yumuşak ışık
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white.withValues(alpha: 0.10), Colors.transparent],
      ).createShader(Rect.fromCircle(
          center: Offset(size.width / 2, size.height * 0.12),
          radius: size.width * 0.9));
    canvas.drawRect(Offset.zero & size, glow);

    // Silik, eğik harfler (her açılışta aynı yerde dursun diye sabit tohum)
    final rng = math.Random(7);
    const cols = 5, rows = 9;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = (c + 0.5 + (r.isOdd ? 0.5 : 0)) * size.width / cols +
            rng.nextDouble() * 12 -
            6;
        final y = (r + 0.5) * size.height / rows + rng.nextDouble() * 12 - 6;
        final ch = _letters[rng.nextInt(_letters.length)];
        final tp = TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(
              fontFamily: kFont,
              fontWeight: FontWeight.w800,
              fontSize: 34 + rng.nextDouble() * 14,
              color: Colors.white.withValues(alpha: 0.035),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate((rng.nextDouble() - 0.5) * 0.9);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }

    // Kenar karartması
    final vig = Paint()
      ..shader = RadialGradient(
        radius: 0.95,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.35)],
        stops: const [0.6, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vig);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Şekerleme butonlar: alt kenarı kalın, basınca içeri çöker
// ---------------------------------------------------------------------------

enum CandyColor { gold, cream, teal, plum, green }

class _CandyPalette {
  const _CandyPalette(this.top, this.bottom, this.edge, this.text);
  final Color top, bottom, edge, text;
}

const _candy = {
  CandyColor.gold: _CandyPalette(
      Color(0xFFFFD86B), Color(0xFFFFAE1A), Color(0xFFC77700), AppColors.ink),
  CandyColor.cream: _CandyPalette(
      Color(0xFFFFF8E6), Color(0xFFFFE9B8), Color(0xFFC9A66A), AppColors.ink),
  CandyColor.teal: _CandyPalette(
      Color(0xFF4FD9C6), Color(0xFF1FB8A6), Color(0xFF0B7468), Colors.white),
  CandyColor.plum: _CandyPalette(
      Color(0xFF6E1F3A), Color(0xFF55142A), Color(0xFF2A0612), Colors.white),
  CandyColor.green: _CandyPalette(
      Color(0xFF6BE08F), Color(0xFF34B865), Color(0xFF1E7A40), Colors.white),
};

class CandyButton extends StatefulWidget {
  const CandyButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = CandyColor.gold,
    this.height = 56,
    this.width,
    this.radius = 18,
    this.depth = 5,
    this.sound = true,
  });

  /// Metinli kısayol.
  factory CandyButton.label(
    String text, {
    Key? key,
    required VoidCallback? onTap,
    CandyColor color = CandyColor.gold,
    double height = 56,
    double? width,
    double fontSize = 20,
    IconData? icon,
    Widget? leading,
  }) {
    final c = _candy[color]!;
    return CandyButton(
      key: key,
      onTap: onTap,
      color: color,
      height: height,
      width: width,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 8)],
          if (icon != null) ...[
            Icon(icon, color: c.text, size: fontSize * 1.1),
            const SizedBox(width: 8)
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kFont,
                color: c.text,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  final Widget child;
  final VoidCallback? onTap;
  final CandyColor color;
  final double height;
  final double? width;
  final double radius;
  final double depth;
  final bool sound;

  @override
  State<CandyButton> createState() => _CandyButtonState();
}

class _CandyButtonState extends State<CandyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = _candy[widget.color]!;
    final enabled = widget.onTap != null;
    final d = widget.depth;
    final press = _down ? d - 1 : 0.0;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                if (widget.sound) Sfx.tap();
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: SizedBox(
          width: widget.width,
          height: widget.height + d,
          child: Stack(
            children: [
              // alt kenar (kalınlık)
              Positioned(
                left: 0,
                right: 0,
                top: d,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.edge,
                    borderRadius: BorderRadius.circular(widget.radius),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: _down ? 0.2 : 0.35),
                        blurRadius: _down ? 4 : 10,
                        offset: Offset(0, _down ? 2 : 5),
                      ),
                    ],
                  ),
                ),
              ),
              // yüz
              AnimatedPositioned(
                duration: const Duration(milliseconds: 60),
                left: 0,
                right: 0,
                top: press,
                height: widget.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.top, c.bottom],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // üstte parlama
                      Positioned(
                        left: widget.radius * 0.6,
                        right: widget.radius * 0.6,
                        top: 3,
                        height: widget.height * 0.36,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(widget.radius),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.45),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: widget.child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak simge butonu (geri, ayarlar).
class RoundButton extends StatelessWidget {
  const RoundButton(
      {super.key, required this.icon, required this.onTap, this.size = 46});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => CandyButton(
        onTap: onTap,
        color: CandyColor.plum,
        width: size,
        height: size,
        radius: size / 2,
        depth: 4,
        child: Icon(icon, color: AppColors.goldLight, size: size * 0.52),
      );
}

// ---------------------------------------------------------------------------
// Paneller ve pencereler
// ---------------------------------------------------------------------------

/// İçeri gömülü koyu panel (kelime tahtası vb.).
BoxDecoration panelDecoration({double radius = 22}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2A0612), Color(0xFF3E0F20)],
      ),
      border:
          Border.all(color: AppColors.gold.withValues(alpha: 0.28), width: 1.5),
      boxShadow: const [
        BoxShadow(color: Color(0x40FFFFFF), offset: Offset(0, 1.5)),
      ],
    );

/// Mağaza satırları için kabartmalı koyu kart.
BoxDecoration shopRowDecoration({Color? border}) => BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6A1C36), Color(0xFF4A1226)],
      ),
      border: Border.all(
          color: border ?? Colors.white.withValues(alpha: 0.12), width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFF22040F), offset: Offset(0, 4)),
        BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 6)),
      ],
    );

/// Oyunun bütün pencereleri için çerçeve: bordo kart, altın kenar, üstte şerit başlık.
class GameDialogFrame extends StatelessWidget {
  const GameDialogFrame(
      {super.key, required this.title, required this.child, this.width = 340});
  final String title;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: width,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 26),
                padding: const EdgeInsets.fromLTRB(18, 44, 18, 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF8A2640), Color(0xFF5A142A)],
                  ),
                  border: Border.all(color: AppColors.gold, width: 3),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black54,
                        blurRadius: 30,
                        offset: Offset(0, 14)),
                  ],
                ),
                child: child,
              ),
              _Ribbon(title),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ribbon extends StatelessWidget {
  const _Ribbon(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 10, 28, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xFF8A5200), offset: Offset(0, 4)),
          BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 7)),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: kFont,
          color: AppColors.ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Pencereyi açılırken zıplatarak gösterir.
Future<T?> showGameDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'kapat',
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 380),
    transitionBuilder: (ctx, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
    ),
    pageBuilder: (ctx, _, __) => builder(ctx),
  );
}

// ---------------------------------------------------------------------------
// Simgeler: çip, yıldız, hediye
// ---------------------------------------------------------------------------

/// Poker çipi şeklinde para simgesi (kabartmalı).
class ChipIcon extends StatelessWidget {
  const ChipIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: ChipPainter());
}

class ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    // kalınlık
    canvas.drawCircle(c + Offset(0, r * 0.12), r * 0.98,
        Paint()..color = const Color(0xFF7A1010));
    canvas.drawCircle(
      c,
      r * 0.98,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFFF5A4E), Color(0xFFC62828)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final notch = Paint()..color = const Color(0xFFFFF4E0);
    for (var k = 0; k < 8; k++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(k * math.pi / 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(0, -r * 0.8), width: r * 0.26, height: r * 0.32),
          Radius.circular(r * 0.06),
        ),
        notch,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.58, Paint()..color = const Color(0xFFFFF4E0));
    canvas.drawCircle(
      c,
      r * 0.47,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFFF6B5E), Color(0xFFD32F2F)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.47)),
    );
    // parlama
    canvas.drawCircle(
      c + Offset(-r * 0.28, -r * 0.32),
      r * 0.22,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Altın yıldız (bölüm sonu, mağaza).
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, this.size = 24, this.filled = true});
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(filled));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.filled);
  final bool filled;

  Path _star(Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.48;
      final o = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    if (!filled) {
      canvas.drawPath(_star(c + Offset(0, r * 0.06), r),
          Paint()..color = Colors.black.withValues(alpha: 0.35));
      return;
    }
    canvas.drawPath(_star(c + Offset(0, r * 0.1), r),
        Paint()..color = const Color(0xFFB86E00));
    canvas.drawPath(
      _star(c, r),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF0A0), Color(0xFFFFC02E), Color(0xFFF29A00)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(
      _star(c + Offset(-r * 0.05, -r * 0.08), r * 0.45),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.filled != filled;
}

/// Hediye kutusu (günlük bonus).
class GiftIcon extends StatelessWidget {
  const GiftIcon({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GiftPainter());
}

class _GiftPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    RRect rr(double l, double t, double r, double b, double rad) =>
        RRect.fromLTRBR(l * w, t * h, r * w, b * h, Radius.circular(rad * w));
    final box = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF6B5E), Color(0xFFC62828)],
      ).createShader(Offset.zero & s);
    final lid = Paint()..color = const Color(0xFFE53935);
    final rib = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldLight, AppColors.goldDark],
      ).createShader(Offset.zero & s);
    canvas.drawRRect(rr(0.14, 0.45, 0.86, 0.95, 0.06),
        Paint()..color = const Color(0xFF8E1B1B));
    canvas.drawRRect(rr(0.14, 0.42, 0.86, 0.9, 0.06), box);
    canvas.drawRRect(rr(0.08, 0.3, 0.92, 0.46, 0.05), lid);
    canvas.drawRect(Rect.fromLTRB(0.44 * w, 0.3 * h, 0.56 * w, 0.9 * h), rib);
    // fiyonk
    final bow = Path()
      ..moveTo(0.5 * w, 0.3 * h)
      ..cubicTo(0.2 * w, 0.0, 0.12 * w, 0.28 * h, 0.5 * w, 0.3 * h)
      ..moveTo(0.5 * w, 0.3 * h)
      ..cubicTo(0.8 * w, 0.0, 0.88 * w, 0.28 * h, 0.5 * w, 0.3 * h);
    canvas.drawPath(bow, rib);
    canvas.drawCircle(Offset(0.5 * w, 0.3 * h), 0.06 * w,
        Paint()..color = AppColors.goldDark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Simgeyi altın bir yuvarlağın içinde gösterir (jokerler, mağaza satırları).
class IconBadge extends StatelessWidget {
  const IconBadge(
      {super.key,
      required this.icon,
      this.size = 34,
      this.color = AppColors.gold});
  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Colors.white, 0.35)!, color],
          ),
          boxShadow: [
            BoxShadow(
                color: Color.lerp(color, Colors.black, 0.4)!,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, size: size * 0.6, color: AppColors.ink),
      );
}

// ---------------------------------------------------------------------------
// Çip sayacı: değer değişince sayarak artar
// ---------------------------------------------------------------------------

class ChipCounter extends StatelessWidget {
  const ChipCounter({super.key, required this.chips, this.onTap});
  final int chips;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              Sfx.tap();
              onTap!();
            },
      child: Container(
        height: 40,
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChipIcon(size: 30),
            const SizedBox(width: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(end: chips.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '${v.round()}',
                style: const TextStyle(
                  fontFamily: kFont,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (onTap != null)
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF6BE08F), Color(0xFF2FA85A)],
                  ),
                  boxShadow: [
                    BoxShadow(color: Color(0xFF1E7A40), offset: Offset(0, 2))
                  ],
                ),
                child: const Icon(Icons.add_rounded,
                    color: Colors.white, size: 20),
              )
            else
              const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Konfeti
// ---------------------------------------------------------------------------

class Confetti extends StatefulWidget {
  const Confetti({super.key, this.count = 70});
  final int count;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..forward();
  late final List<_Bit> _bits;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    const colors = [
      AppColors.gold,
      AppColors.goldLight,
      AppColors.cream,
      Color(0xFFFF6B5E),
      AppColors.teal,
      Colors.white,
    ];
    _bits = List.generate(widget.count, (_) {
      final a = -math.pi / 2 + (rng.nextDouble() - 0.5) * 2.2;
      final sp = 0.7 + rng.nextDouble() * 0.9;
      return _Bit(
        vx: math.cos(a) * sp,
        vy: math.sin(a) * sp * 1.4,
        rot: rng.nextDouble() * 6,
        spin: (rng.nextDouble() - 0.5) * 18,
        size: 6 + rng.nextDouble() * 7,
        color: colors[rng.nextInt(colors.length)],
        round: rng.nextBool(),
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: _ConfettiPainter(_bits, _c.value)),
          ),
        ),
      );
}

class _Bit {
  _Bit({
    required this.vx,
    required this.vy,
    required this.rot,
    required this.spin,
    required this.size,
    required this.color,
    required this.round,
  });
  final double vx, vy, rot, spin, size;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<_Bit> bits;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.42);
    final scale = size.width * 0.7;
    final fade = t < 0.75 ? 1.0 : (1 - (t - 0.75) / 0.25);
    for (final b in bits) {
      final x = origin.dx + b.vx * scale * t;
      final y = origin.dy + b.vy * scale * t + 0.9 * scale * t * t;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.rot + b.spin * t);
      final p = Paint()
        ..color = b.color.withValues(alpha: fade.clamp(0.0, 1.0));
      if (b.round) {
        canvas.drawCircle(Offset.zero, b.size * 0.4, p);
      } else {
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: b.size, height: b.size * 0.5),
            p);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => true;
}
