import 'package:flutter/material.dart';

import 'theme.dart';

/// Harf taşlarının renk türleri.
enum TileKind { cream, gold, green, empty, hint }

class _TileColors {
  const _TileColors(this.top, this.bottom, this.edge, this.text);
  final Color top, bottom, edge, text;
}

const _tileColors = {
  TileKind.cream: _TileColors(Color(0xFFFFFAEC), Color(0xFFFFE6B0), Color(0xFFC99A52), AppColors.ink),
  TileKind.gold: _TileColors(Color(0xFFFFE07A), Color(0xFFFFB627), Color(0xFFC27200), AppColors.ink),
  TileKind.green: _TileColors(Color(0xFF7BE39B), Color(0xFF3DB866), Color(0xFF1F7A41), Colors.white),
  TileKind.hint: _TileColors(Color(0xFFFFF6DC), Color(0xFFF3DDA8), Color(0xFFB98A45), Color(0xFFA0703A)),
  TileKind.empty: _TileColors(Color(0x26FFFFFF), Color(0x14FFFFFF), Color(0x40000000), Colors.transparent),
};

/// Kabartmalı, parlak harf taşı: üstte ışık, altta kalınlık.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    required this.size,
    this.kind = TileKind.cream,
    this.height,
    this.radius,
    this.circle = false,
    this.fontScale = 0.62,
    this.lift = 1,
  });

  final String letter;
  final double size;
  final double? height;
  final TileKind kind;
  final double? radius;
  final bool circle;
  final double fontScale;

  /// 0: taş yere bastırılmış (kalınlık yok), 1: normal.
  final double lift;

  @override
  Widget build(BuildContext context) {
    final c = _tileColors[kind]!;
    final h = height ?? size;
    final edge = (h * 0.09).clamp(2.0, 7.0) * lift;
    final r = circle ? (size / 2) : (radius ?? size * 0.22);
    final empty = kind == TileKind.empty;
    return SizedBox(
      width: size,
      height: h + edge,
      child: Stack(
        children: [
          if (!empty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: h,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.edge,
                  borderRadius: BorderRadius.circular(r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3 * lift),
                      blurRadius: 6 * lift,
                      offset: Offset(0, 3 * lift),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: empty ? edge : 0,
            height: h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.top, c.bottom],
                ),
                border: empty
                    ? Border.all(color: Colors.black.withValues(alpha: 0.25), width: 1)
                    : null,
                boxShadow: empty
                    ? const [BoxShadow(color: Color(0x22FFFFFF), offset: Offset(0, 1))]
                    : null,
              ),
              child: Stack(
                children: [
                  if (!empty)
                    Positioned(
                      left: size * 0.16,
                      right: size * 0.16,
                      top: h * 0.06,
                      height: h * 0.34,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(r),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.7),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (letter.isNotEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: h * 0.06),
                        child: Text(
                          letter,
                          style: TextStyle(
                            fontFamily: kFont,
                            color: c.text,
                            fontSize: h * fontScale,
                            fontWeight: FontWeight.w800,
                            height: 1,
                            shadows: c.text == Colors.white
                                ? const [Shadow(color: Color(0x55000000), offset: Offset(0, 1.5))]
                                : [Shadow(color: Colors.white.withValues(alpha: 0.6), offset: const Offset(0, 1))],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "HARF KAYDIR" logosu: iki sıra taş, üstünden geçen kaydırma çizgisi.
class HarfKaydirLogo extends StatelessWidget {
  const HarfKaydirLogo({super.key, this.tile = 46, this.wave});

  final double tile;

  /// 0..1 arası canlandırma değeri: taşlar sırayla hafifçe zıplar.
  final double? wave;

  @override
  Widget build(BuildContext context) {
    Widget row(String s, TileKind kind, int offset) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < s.length; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tile * 0.05),
                child: Transform.translate(
                  offset: Offset(0, _bob(i + offset)),
                  child: Transform.rotate(
                    angle: ((i + offset) % 3 - 1) * 0.04,
                    child: LetterTile(letter: s[i], size: tile, kind: kind),
                  ),
                ),
              ),
          ],
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row('HARF', TileKind.gold, 0),
        SizedBox(height: tile * 0.12),
        row('KAYDIR', TileKind.cream, 4),
      ],
    );
  }

  double _bob(int i) {
    final w = wave;
    if (w == null) return 0;
    // Dalga soldan sağa geçer; her taş kısa bir an yukarı kalkar.
    final t = (w * 14 - i) ;
    if (t < 0 || t > 1) return 0;
    return -tile * 0.18 * (1 - (2 * t - 1) * (2 * t - 1));
  }
}
