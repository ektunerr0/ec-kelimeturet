import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'theme.dart';

/// Açılışta yaklaşık 2,5 saniyelik "EC Works" animasyonu.
/// Arka plan rengi açılış ekranıyla (splash) aynı, geçiş fark edilmez.
/// Ekrana dokunulursa animasyon atlanır.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
  );
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(_goHome);
  }

  void _goHome() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => const HomeScreen(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // 0..1 arasındaki bir zaman diliminde ilerleyen eğri.
  double _t(double from, double to, [Curve curve = Curves.easeOutCubic]) {
    final v = ((_c.value - from) / (to - from)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  Widget _tile(String letter, double t) {
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, -40 * (1 - t)),
        child: Transform.scale(
          scale: 0.6 + 0.4 * t,
          child: Container(
            width: 64,
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.45 * t),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Text(
              letter,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _goHome,
      child: Scaffold(
        backgroundColor: AppColors.bgBottom,
        body: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final e = _t(0.00, 0.28, Curves.elasticOut);
            final cc = _t(0.10, 0.38, Curves.elasticOut);
            final line = _t(0.38, 0.62);
            final works = _t(0.50, 0.78);
            final out = 1 - _t(0.88, 1.00, Curves.easeIn);
            return Opacity(
              opacity: out,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [_tile('E', e), _tile('C', cc)],
                    ),
                    const SizedBox(height: 18),
                    // Harf kaydırma çizgisi gibi soldan sağa uzayan altın çizgi.
                    Container(
                      width: 170 * line,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Opacity(
                      opacity: works,
                      child: Text(
                        'WORKS',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFFF1CF),
                          letterSpacing: 4 + 8 * works,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
