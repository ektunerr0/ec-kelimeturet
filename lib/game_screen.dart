import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';

import 'ads.dart';
import 'app.dart';
import 'jokers.dart';
import 'letter_wheel.dart';
import 'level.dart';
import 'reward.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';

/// Bölüm sonunda tam ekran reklam çıkacak mı?
/// 30. bölüme kadar 3 bölümde bir (3, 6, 9 ... 30),
/// 31–50 arası 2 bölümde bir (32, 34 ... 50), 50'den sonra her bölümde.
bool showAdAfter(int level) {
  if (level <= 30) return level % 3 == 0;
  if (level <= 50) return level % 2 == 0;
  return true;
}

enum _Fb { none, ok, bad, dup, bonus }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final storage = appStorage;
  final _rng = math.Random();

  late Level level;
  late List<int> order;
  Set<String> found = {};
  Set<String> bonusFound = {};
  Map<String, Set<int>> revealed = {};
  List<int> sel = [];
  _Fb fb = _Fb.none;
  String? flash;
  String? toast;
  Timer? _toastTimer;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _load() {
    final n = storage.level;
    level = Level.of(n);
    order = List.generate(level.letters.length, (i) => i);
    found = storage.found(n).where(level.targets.contains).toSet();
    bonusFound = storage.bonusFound(n);
    revealed = storage.revealed(n);
    sel = [];
    fb = _Fb.none;
    _finishing = false;
  }

  String get word => sel.map((i) => level.letters[i]).join();
  List<String> get _unfound => level.targets.where((w) => !found.contains(w)).toList();

  void _say(String t) {
    _toastTimer?.cancel();
    setState(() => toast = t);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => toast = null);
    });
  }

  void _feedback(_Fb f) {
    setState(() => fb = f);
    Future.delayed(Duration(milliseconds: f == _Fb.bad || f == _Fb.dup ? 450 : 550), () {
      if (!mounted) return;
      setState(() {
        sel = [];
        fb = _Fb.none;
        flash = null;
      });
    });
  }

  Future<void> _submit() async {
    final w = word;
    if (w.length < 3) {
      setState(() => sel = []);
      return;
    }
    final n = level.number;
    if (level.targets.contains(w)) {
      if (found.contains(w)) {
        _say('Bu kelimeyi zaten buldun');
        HapticFeedback.lightImpact();
        return _feedback(_Fb.dup);
      }
      HapticFeedback.mediumImpact();
      setState(() {
        found.add(w);
        flash = w;
      });
      _feedback(_Fb.ok);
      await storage.setFound(n, found);
      _checkWin();
    } else if (level.bonus.contains(w)) {
      if (bonusFound.contains(w)) {
        _say('Bu bonus kelimeyi zaten buldun');
        return _feedback(_Fb.dup);
      }
      HapticFeedback.mediumImpact();
      bonusFound.add(w);
      await storage.setChips(storage.chips + 5);
      await storage.setBonusFound(n, bonusFound);
      await storage.addTotalBonus();
      _say('Bonus kelime! +5 çip');
      _feedback(_Fb.bonus);
    } else {
      HapticFeedback.heavyImpact();
      _feedback(_Fb.bad);
    }
  }

  void _checkWin() {
    if (_finishing || found.length < level.targets.length) return;
    _finishing = true;
    Future.delayed(const Duration(milliseconds: 700), _win);
  }

  Future<void> _win() async {
    if (!mounted) return;
    final done = level.number;
    final reward = level.reward;
    await storage.setChips(storage.chips + reward);
    await storage.clearLevel(done);
    await storage.setLevel(done + 1);
    if (!mounted) return;
    final doubled = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _WinDialog(
        level: done,
        reward: reward,
        bonus: bonusFound.length,
        allDone: done % levelCount == 0,
      ),
    );
    // Belli bölümlerde mağaza puanı iste (o bölümde tam ekran reklam yok).
    if (await _askReview(done)) {
      // puan penceresi gösterildi
    } else if (doubled != true && showAdAfter(done) && !storage.starterBought) {
      // Oyuncu ödülü katlamak için zaten reklam izlediyse ikinci reklamı gösterme.
      await Ads.instance.showInterstitial();
    }
    if (mounted) setState(_load);
  }

  /// Puan isteme: 6, 20 ve 60. bölüm sonunda, her biri bir kez.
  /// Apple/Google pencereyi yılda birkaç kezden fazla göstermez; bu yüzden az soruyoruz.
  static const reviewLevels = {6, 20, 60};

  Future<bool> _askReview(int done) async {
    if (testMode || !reviewLevels.contains(done) || storage.reviewAsked(done)) return false;
    await storage.setReviewAsked(done);
    try {
      final r = InAppReview.instance;
      if (!await r.isAvailable()) return false;
      await r.requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Test sürümü: bölümü anında bitirir (reklam kuralı yine çalışır).
  void _skip() {
    if (_finishing) return;
    setState(() => found.addAll(level.targets));
    _checkWin();
  }

  // ---------------- Jokerler ----------------

  Future<bool> _pay(Joker j) async {
    if (storage.jokers(j.name) > 0) {
      await storage.addJoker(j.name, -1);
      return true;
    }
    if (storage.chips < j.cost) {
      _notEnoughChips(j);
      return false;
    }
    await storage.setChips(storage.chips - j.cost);
    return true;
  }

  Future<void> _notEnoughChips(Joker j) async {
    final go = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgTop,
        title: const Text('Çipin yetmiyor', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${j.label} jokeri için ${j.cost} çip gerekli.\nKısa bir reklam izleyerek ya da mağazadan çip alabilirsin.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            RewardedButton(
              label: 'Reklam izle  +${GameStorage.rewardedChips} çip',
              onPressed: () => Navigator.pop(ctx, 'ad'),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold, foregroundColor: AppColors.ink),
            onPressed: () => Navigator.pop(ctx, 'shop'),
            child: const Text('Mağaza'),
          ),
        ],
      ),
    );
    if (go == 'shop') _openShop();
    if (go == 'ad') {
      final ok = await watchAdForChips(GameStorage.rewardedChips);
      if (!mounted) return;
      setState(() {});
      _say(ok ? '+${GameStorage.rewardedChips} çip kazandın!' : 'Reklam tamamlanmadı');
    }
  }

  Future<void> _openShop() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
    if (mounted) setState(() {});
  }

  void _reveal(String w, int i) => (revealed[w] ??= <int>{}).add(i);

  /// Bütün harfleri açılan kelimeyi bulunmuş say.
  void _promoteRevealed() {
    for (final w in _unfound) {
      if ((revealed[w]?.length ?? 0) >= w.length) found.add(w);
    }
  }

  Future<void> _useJoker(Joker j) async {
    final unfound = _unfound;
    if (unfound.isEmpty) return;
    if (j == Joker.ilk && unfound.every((w) => revealed[w]?.contains(0) ?? false)) {
      _say('İlk harfler zaten açık');
      return;
    }
    if (!await _pay(j)) return;
    HapticFeedback.mediumImpact();
    setState(() {
      switch (j) {
        case Joker.harf:
          final w = unfound.first;
          final r = revealed[w] ?? <int>{};
          final i = List.generate(w.length, (k) => k).firstWhere((k) => !r.contains(k));
          _reveal(w, i);
          flash = w;
        case Joker.ilk:
          for (final w in unfound) {
            _reveal(w, 0);
          }
        case Joker.kelime:
          found.add(unfound.first);
          flash = unfound.first;
      }
      _promoteRevealed();
    });
    await storage.setRevealed(level.number, revealed);
    await storage.setFound(level.number, found);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => flash = null);
    });
    _checkWin();
  }

  void _shuffle() {
    setState(() {
      final old = [...order];
      do {
        order.shuffle(_rng);
      } while (order.length > 2 && _listEq(order, old));
    });
  }

  static bool _listEq(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ---------------- Görünüm ----------------

  @override
  Widget build(BuildContext context) {
    final shown = (level.number - 1) % levelCount + 1;
    final h = MediaQuery.sizeOf(context).height;
    final w = MediaQuery.sizeOf(context).width;
    final wheel = math.min(300.0, math.min(w * 0.76, h * 0.33));
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 14, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        ),
                        Text('Bölüm $shown',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                        const Spacer(),
                        if (testMode)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.wrong,
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact),
                              onPressed: _skip,
                              icon: const Icon(Icons.skip_next_rounded),
                              label: const Text('Atla'),
                            ),
                          ),
                        ChipCounter(chips: storage.chips, onTap: _openShop),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: _board(),
                    ),
                  ),
                  SizedBox(
                    height: 22,
                    child: bonusFound.isEmpty
                        ? null
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                              const SizedBox(width: 4),
                              Text('Bonus kelime: ${bonusFound.length}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            ],
                          ),
                  ),
                  SizedBox(height: 50, child: Center(child: _preview())),
                  LetterWheel(
                    letters: level.letters,
                    order: order,
                    selection: sel,
                    size: wheel,
                    onChanged: (s) => setState(() {
                      sel = s;
                      fb = _Fb.none;
                    }),
                    onSubmit: _submit,
                  ),
                  const SizedBox(height: 10),
                  _tools(),
                  const SizedBox(height: 6),
                  const AdBanner(),
                ],
              ),
              if (toast != null)
                Positioned(
                  top: 60,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                          color: Colors.black87, borderRadius: BorderRadius.circular(12)),
                      child: Text(toast!, style: const TextStyle(color: Colors.white, fontSize: 15)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _board() {
    final longest = level.letters.length;
    final cell = longest <= 5 ? 38.0 : longest == 6 ? 34.0 : longest == 7 ? 31.0 : 29.0;
    return LayoutBuilder(builder: (context, c) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(10),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: c.maxWidth - 20,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 10,
              children: [for (final w in level.targets) _wordRow(w, cell)],
            ),
          ),
        ),
      );
    });
  }

  Widget _wordRow(String w, double cell) {
    final isFound = found.contains(w);
    final rev = revealed[w] ?? const <int>{};
    final pulse = flash == w;
    return AnimatedScale(
      scale: pulse ? 1.12 : 1,
      duration: const Duration(milliseconds: 250),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < w.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: cell,
              height: cell * 1.12,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isFound
                    ? AppColors.found
                    : rev.contains(i)
                        ? AppColors.cell
                        : Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(7),
              ),
              child: (isFound || rev.contains(i))
                  ? Text(w[i],
                      style: TextStyle(
                        color: isFound ? Colors.white : const Color(0xFFA0703A),
                        fontSize: cell * 0.55,
                        fontWeight: FontWeight.w900,
                      ))
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _preview() {
    if (sel.isEmpty) return const SizedBox.shrink();
    final color = switch (fb) {
      _Fb.ok => AppColors.correct,
      _Fb.bad => AppColors.wrong,
      _Fb.dup => Colors.white30,
      _Fb.bonus => AppColors.gold,
      _Fb.none => AppColors.selecting,
    };
    final dark = fb == _Fb.none || fb == _Fb.bonus;
    return TweenAnimationBuilder<double>(
      key: ValueKey(fb),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      builder: (context, t, child) {
        final shake = (fb == _Fb.bad || fb == _Fb.dup) ? math.sin(t * math.pi * 4) * 8 * (1 - t) : 0.0;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Text(
          word,
          style: TextStyle(
            color: dark ? AppColors.ink : Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }

  Widget _tools() {
    Widget btn(IconData icon, String label, String sub, VoidCallback onTap) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Material(
              color: AppColors.cell,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: SizedBox(
                  height: 58,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: AppColors.ink, size: 20),
                      Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      Text(sub,
                          style: const TextStyle(color: Color(0xFF8A5A2A), fontSize: 11.5)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    String sub(Joker j) {
      final stock = storage.jokers(j.name);
      return stock > 0 ? '$stock hak' : '${j.cost} çip';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          btn(Icons.shuffle_rounded, 'Karıştır', 'ücretsiz', _shuffle),
          for (final j in Joker.values) btn(j.icon, j.label, sub(j), () => _useJoker(j)),
        ],
      ),
    );
  }
}

class _WinDialog extends StatefulWidget {
  const _WinDialog({
    required this.level,
    required this.reward,
    required this.bonus,
    required this.allDone,
  });
  final int level;
  final int reward;
  final int bonus;
  final bool allDone;

  @override
  State<_WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<_WinDialog> {
  bool doubled = false;
  bool busy = false;

  int get level => widget.level;
  int get reward => widget.reward;
  int get bonus => widget.bonus;
  bool get allDone => widget.allDone;

  Future<void> _double() async {
    setState(() => busy = true);
    final ok = await watchAdForChips(reward);
    if (!mounted) return;
    setState(() {
      busy = false;
      doubled = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cell,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(allDone ? 'Tebrikler!' : 'Bölüm tamam!',
                style: const TextStyle(
                    color: AppColors.ink, fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ChipIcon(size: 26),
                const SizedBox(width: 8),
                Text(doubled ? '+${reward * 2} çip' : '+$reward çip',
                    style: const TextStyle(
                        color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
            if (bonus > 0) ...[
              const SizedBox(height: 6),
              Text('Bu bölümde $bonus bonus kelime buldun (+${bonus * 5} çip)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6A4A2A), fontSize: 15)),
            ],
            if (allDone) ...[
              const SizedBox(height: 8),
              Text('$levelCount bölümün hepsini bitirdin! Bölümler baştan başlıyor.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6A4A2A), fontSize: 15)),
            ],
            if (!doubled && !busy) ...[
              const SizedBox(height: 16),
              RewardedButton(
                dark: true,
                label: 'Reklam izle, ödülü 2 katına çıkar',
                onPressed: _double,
              ),
            ],
            if (doubled) ...[
              const SizedBox(height: 8),
              const Text('Ödül 2 katına çıktı!',
                  style: TextStyle(color: AppColors.found, fontSize: 16, fontWeight: FontWeight.w800)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.correct,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: busy ? null : () => Navigator.pop(context, doubled),
                child: Text('Bölüm ${level % levelCount + 1}',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
