import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'jokers.dart';
import 'sfx.dart';
import 'storage.dart';
import 'theme.dart';

const dailyChips = [20, 30, 40, 50, 60, 80, 150];

/// Çarkın dilimleri: küçük miktarda çip veya 1 joker.
class WheelPrize {
  const WheelPrize(this.label, this.weight, {this.chips = 0, this.joker});
  final String label;
  final int weight;
  final int chips;
  final Joker? joker;
}

const wheelPrizes = [
  WheelPrize('10 Çip', 20, chips: 10),
  WheelPrize('Harf', 18, joker: Joker.harf),
  WheelPrize('25 Çip', 15, chips: 25),
  WheelPrize('35 Çip', 14, chips: 35),
  WheelPrize('15 Çip', 15, chips: 15),
  WheelPrize('İlk Harf', 8, joker: Joker.ilk),
  WheelPrize('50 Çip', 6, chips: 50),
  WheelPrize('Kelime', 4, joker: Joker.kelime),
];

/// Günlük bonus penceresini gösterir (bugün alınmadıysa).
Future<void> showDailyBonusIfNeeded(BuildContext context, GameStorage storage) async {
  if (!storage.dailyAvailable) return;
  await showGameDialog<void>(
    context,
    dismissible: false,
    builder: (ctx) => _DailyBonus(storage: storage),
  );
}

class _DailyBonus extends StatefulWidget {
  const _DailyBonus({required this.storage});
  final GameStorage storage;

  @override
  State<_DailyBonus> createState() => _DailyBonusState();
}

class _DailyBonusState extends State<_DailyBonus> with SingleTickerProviderStateMixin {
  late final int day = widget.storage.nextDailyDay;
  bool _claimed = false;
  bool _spinning = false;
  WheelPrize? _won;
  double _angle = 0;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4600),
  );
  Animation<double>? _spinAnim;
  int _lastSeg = 0;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    final chips = dailyChips[day - 1];
    await widget.storage.claimDaily(day);
    await widget.storage.setChips(widget.storage.chips + chips);
    if (day == 7) await widget.storage.addJoker(Joker.kelime.name, 1);
    HapticFeedback.mediumImpact();
    Sfx.play('bonus');
    setState(() => _claimed = true);
  }

  void _spinWheel() {
    if (_spinning || _won != null) return;
    final rng = math.Random();
    final total = wheelPrizes.fold<int>(0, (a, p) => a + p.weight);
    var pick = rng.nextInt(total);
    var index = 0;
    for (var i = 0; i < wheelPrizes.length; i++) {
      pick -= wheelPrizes[i].weight;
      if (pick < 0) {
        index = i;
        break;
      }
    }
    final seg = 2 * math.pi / wheelPrizes.length;
    final jitter = (rng.nextDouble() - 0.5) * seg * 0.6;
    final target = 2 * math.pi * 6 - (index + 0.5) * seg + jitter;
    _spinAnim = Tween<double>(begin: 0, end: target)
        .animate(CurvedAnimation(parent: _spin, curve: Curves.easeOutQuart))
      ..addListener(() {
        final segNow = (_spinAnim!.value / seg).floor();
        if (segNow != _lastSeg) {
          _lastSeg = segNow;
          Sfx.play('cark', volume: 0.7);
          HapticFeedback.selectionClick();
        }
        setState(() => _angle = _spinAnim!.value);
      });
    setState(() => _spinning = true);
    _spin.forward(from: 0).then((_) async {
      final prize = wheelPrizes[index];
      if (prize.chips > 0) {
        await widget.storage.setChips(widget.storage.chips + prize.chips);
      }
      if (prize.joker != null) {
        await widget.storage.addJoker(prize.joker!.name, 1);
      }
      HapticFeedback.heavyImpact();
      Sfx.play('kazandin');
      if (mounted) {
        setState(() {
          _spinning = false;
          _won = prize;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GameDialogFrame(
          title: _claimed ? 'ÇARKIFELEK' : 'GÜNLÜK BONUS',
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            child: _claimed ? _wheelView() : _dailyView(),
          ),
        ),
        if (_won != null) const Positioned.fill(child: Confetti()),
      ],
    );
  }

  Widget _dailyView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GiftIcon(size: 64),
        const SizedBox(height: 4),
        Text(
          'Her gün gel, ödülün büyüsün! ($day. gün)',
          style: const TextStyle(color: Colors.white70, fontSize: 15),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [for (var d = 1; d <= 7; d++) _dayCell(d)],
        ),
        const SizedBox(height: 18),
        CandyButton.label('Ödülü Al', width: 220, onTap: _claim),
      ],
    );
  }

  Widget _dayCell(int d) {
    final past = d < day, today = d == day;
    final colors = today
        ? const [Color(0xFFFFE07A), Color(0xFFFFB627)]
        : past
            ? const [Color(0xFF7BE39B), Color(0xFF3DB866)]
            : const [Color(0xFF5E1A33), Color(0xFF45112A)];
    final edge = today
        ? const Color(0xFFC27200)
        : past
            ? const Color(0xFF1F7A41)
            : const Color(0xFF22040F);
    final txt = today ? AppColors.ink : Colors.white;
    return Container(
      width: d == 7 ? 138 : 66,
      height: 78,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
        border: today ? Border.all(color: Colors.white, width: 2) : null,
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$d. Gün',
              style: TextStyle(color: txt.withValues(alpha: 0.85), fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          past
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 28)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ChipIcon(size: 18),
                    const SizedBox(width: 3),
                    Text('${dailyChips[d - 1]}',
                        style: TextStyle(color: txt, fontSize: 17, fontWeight: FontWeight.w800, height: 1.1)),
                    if (d == 7) ...[
                      const SizedBox(width: 4),
                      Text('+Kelime',
                          style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ],
                ),
        ],
      ),
    );
  }

  Widget _wheelView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _won == null
              ? 'Bugünkü bedava çevirme hakkın!'
              : 'Kazandın: ${_won!.label}${_won!.joker != null ? ' jokeri' : ''}',
          style: TextStyle(
            color: _won == null ? Colors.white70 : AppColors.goldLight,
            fontSize: _won == null ? 15 : 18,
            fontWeight: _won == null ? FontWeight.w500 : FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: 290,
          height: 300,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 18,
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 8))],
                  ),
                  child: Transform.rotate(
                    angle: _angle,
                    child: CustomPaint(size: const Size(276, 276), painter: _WheelPainter()),
                  ),
                ),
              ),
              // gösterge
              const Positioned(
                top: 2,
                child: CustomPaint(size: Size(40, 46), painter: _PointerPainter()),
              ),
              // göbek
              Positioned(
                top: 18 + 138 - 32,
                child: GestureDetector(
                  onTap: _spinWheel,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        center: Alignment(-0.3, -0.4),
                        colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
                      ),
                      border: Border.all(color: const Color(0xFFFFF1B8), width: 3),
                      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4))],
                    ),
                    alignment: Alignment.center,
                    child: const Text('ÇEVİR',
                        style: TextStyle(
                            color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800, height: 1)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _won == null
            ? CandyButton.label(_spinning ? 'Dönüyor...' : 'Çevir!',
                width: 220, onTap: _spinning ? null : _spinWheel)
            : CandyButton.label('Harika!', width: 220, color: CandyColor.green,
                onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(s.width * 0.1, 0)
      ..lineTo(s.width * 0.9, 0)
      ..quadraticBezierTo(s.width, 0, s.width * 0.95, s.height * 0.12)
      ..lineTo(s.width * 0.5, s.height)
      ..lineTo(s.width * 0.05, s.height * 0.12)
      ..quadraticBezierTo(0, 0, s.width * 0.1, 0)
      ..close();
    canvas.drawShadow(p, Colors.black, 4, false);
    canvas.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.goldLight, AppColors.goldDark],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFF8A5200)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(s.width / 2, s.height * 0.22), s.width * 0.13, Paint()..color = Colors.white70);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WheelPainter extends CustomPainter {
  // Paletle uyumlu dilimler: altın, bordo, krem, turkuaz
  static const _fills = [
    [Color(0xFFFFD86B), Color(0xFFFFAE1A)],
    [Color(0xFF8A2640), Color(0xFF5A142A)],
    [Color(0xFFFFF8E6), Color(0xFFF2DDAE)],
    [Color(0xFF4FD9C6), Color(0xFF17A190)],
  ];
  static const _text = [AppColors.ink, Colors.white, AppColors.ink, Colors.white];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final n = wheelPrizes.length;
    final seg = 2 * math.pi / n;
    final inner = r - 14;
    // dış halka
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.goldLight, AppColors.goldDark],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, r - 11, Paint()..color = const Color(0xFF8A5200));
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * seg;
      final f = _fills[i % _fills.length];
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: inner),
        start,
        seg,
        true,
        Paint()
          ..shader = RadialGradient(colors: [f[1], f[0]], stops: const [0.25, 1])
              .createShader(Rect.fromCircle(center: c, radius: inner)),
      );
      canvas.drawLine(
        c,
        c + Offset(math.cos(start), math.sin(start)) * inner,
        Paint()
          ..color = const Color(0xFF8A5200)
          ..strokeWidth = 2.5,
      );
      // yazı ve simge: merkezden dışa doğru, okunur yönde
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(start + seg / 2 + math.pi / 2);
      final p = wheelPrizes[i];
      final tc = _text[i % _text.length];
      final tp = TextPainter(
        text: TextSpan(
          text: p.label,
          style: TextStyle(fontFamily: kFont, color: tc, fontSize: 15, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -inner + 12));
      if (p.joker == null) {
        canvas.save();
        canvas.translate(-13, -inner + 36);
        ChipPainter().paint(canvas, const Size(26, 26));
        canvas.restore();
      } else {
        final icon = p.joker!.icon;
        canvas.drawCircle(const Offset(0, 0) + Offset(0, -inner + 49), 15, Paint()..color = AppColors.gold);
        final ip = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
                fontSize: 20, fontFamily: icon.fontFamily, package: icon.fontPackage, color: AppColors.ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        ip.paint(canvas, Offset(-ip.width / 2, -inner + 49 - ip.height / 2));
      }
      canvas.restore();
    }
    // ampuller
    for (var k = 0; k < 16; k++) {
      final a = k * 2 * math.pi / 16 + seg / 4;
      final o = c + Offset(math.cos(a), math.sin(a)) * (r - 5.5);
      canvas.drawCircle(o, 4, Paint()..color = k.isEven ? Colors.white : const Color(0xFFFFF1B8));
      canvas.drawCircle(o, 4, Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
