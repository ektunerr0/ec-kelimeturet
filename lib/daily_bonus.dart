import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'jokers.dart';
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
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 400),
    transitionBuilder: (ctx, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
      child: child,
    ),
    pageBuilder: (ctx, _, __) => _DailyBonus(storage: storage),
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
      ..addListener(() => setState(() => _angle = _spinAnim!.value));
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
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 340,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(
            color: AppColors.bgTop,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.gold, width: 2),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            child: _claimed ? _wheelView() : _dailyView(),
          ),
        ),
      ),
    );
  }

  Widget _dailyView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('🎁', style: TextStyle(fontSize: 44)),
        const Text(
          'GÜNLÜK GİRİŞ BONUSU',
          style: TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          'Her gün gel, ödülün büyüsün! ($day. gün)',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var d = 1; d <= 7; d++)
              Container(
                width: d == 7 ? 140 : 66,
                height: 74,
                decoration: BoxDecoration(
                  color: d < day
                      ? AppColors.found
                      : d == day
                          ? AppColors.gold
                          : Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$d. Gün',
                        style: TextStyle(
                          color: d == day ? AppColors.ink : Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        )),
                    const SizedBox(height: 4),
                    d < day
                        ? const Icon(Icons.check, color: Colors.white)
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const ChipIcon(size: 16),
                              const SizedBox(width: 3),
                              Text('${dailyChips[d - 1]}',
                                  style: TextStyle(
                                    color: d == day ? AppColors.ink : Colors.white,
                                    fontWeight: FontWeight.w900,
                                  )),
                              if (d == 7)
                                const Text(' +Kelime',
                                    style: TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _button('Ödülü Al', _claim),
      ],
    );
  }

  Widget _wheelView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'ÇARKIFELEK',
          style: TextStyle(color: AppColors.gold, fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          _won == null ? 'Bugünkü bedava çevirme hakkın!' : 'Kazandın: ${_won!.label}${_won!.joker != null ? ' jokeri' : ''}',
          style: TextStyle(
            color: _won == null ? Colors.white70 : AppColors.correct,
            fontSize: 15,
            fontWeight: _won == null ? FontWeight.normal : FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: 280,
          height: 300,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 16,
                child: Transform.rotate(
                  angle: _angle,
                  child: CustomPaint(size: const Size(270, 270), painter: _WheelPainter()),
                ),
              ),
              // ok işareti
              const Positioned(
                top: 0,
                child: Icon(Icons.arrow_drop_down, color: Colors.white, size: 54),
              ),
              Positioned(
                top: 16 + 135 - 26,
                child: GestureDetector(
                  onTap: _spinWheel,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 6)],
                    ),
                    alignment: Alignment.center,
                    child: const Text('🐝', style: TextStyle(fontSize: 24)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _won == null
            ? _button(_spinning ? 'Dönüyor...' : 'Çevir!', _spinning ? null : _spinWheel)
            : _button('Harika!', () => Navigator.of(context).pop()),
      ],
    );
  }

  Widget _button(String text, VoidCallback? onTap) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        ),
        onPressed: onTap,
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
      );
}

class _WheelPainter extends CustomPainter {
  static const colors = [
    Color(0xFFFFB627), Color(0xFFE53935), Color(0xFF3FAE5A), Color(0xFF29B6F6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final n = wheelPrizes.length;
    final seg = 2 * math.pi / n;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF2B1A0A));
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * seg;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r - 6),
        start,
        seg,
        true,
        Paint()..color = colors[i % colors.length],
      );
      canvas.drawLine(
        c,
        c + Offset(math.cos(start), math.sin(start)) * (r - 6),
        Paint()
          ..color = Colors.white70
          ..strokeWidth = 2,
      );
      // yazı
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(start + seg / 2 + math.pi / 2);
      final p = wheelPrizes[i];
      final tp = TextPainter(
        text: TextSpan(
          text: p.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -r + 22));
      final icon = p.joker?.icon ?? Icons.toll;
      final ip = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(fontSize: 22, fontFamily: icon.fontFamily, package: icon.fontPackage, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      ip.paint(canvas, Offset(-ip.width / 2, -r + 42));
      canvas.restore();
    }
    // dış çerçeve ve ampuller
    canvas.drawCircle(
      c,
      r - 3,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    for (var k = 0; k < 16; k++) {
      final a = k * 2 * math.pi / 16;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r - 3), 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
