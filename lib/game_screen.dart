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
import 'sfx.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'tiles.dart';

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
  const GameScreen({super.key, this.daily = false});

  /// Günlük bulmaca modu: bölüm ilerlemesine dokunmaz, ödül seriye göre artar.
  final bool daily;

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

  /// Çemberden tahtaya uçmakta olan kelimeler (inene kadar boş görünür).
  final Set<String> _flying = {};
  final _previewKey = GlobalKey();
  final Map<String, GlobalKey> _rowKeys = {};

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
    level = widget.daily ? Level.daily(DateTime.now()) : Level.of(storage.level);
    final n = level.number;
    order = List.generate(level.letters.length, (i) => i);
    found = storage.found(n).where(level.targets.contains).toSet();
    bonusFound = storage.bonusFound(n);
    revealed = storage.revealed(n);
    sel = [];
    fb = _Fb.none;
    _finishing = false;
    _flying.clear();
    _rowKeys.clear();
  }

  String get word => sel.map((i) => level.letters[i]).join();
  List<String> get _unfound =>
      level.targets.where((w) => !found.contains(w)).toList();

  void _say(String t) {
    _toastTimer?.cancel();
    setState(() => toast = t);
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => toast = null);
    });
  }

  void _feedback(_Fb f) {
    setState(() => fb = f);
    Future.delayed(
        Duration(milliseconds: f == _Fb.bad || f == _Fb.dup ? 450 : 550), () {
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
        Sfx.play('yanlis', volume: 0.5);
        HapticFeedback.lightImpact();
        return _feedback(_Fb.dup);
      }
      HapticFeedback.mediumImpact();
      final from = _rectOf(_previewKey);
      final to = _rectOf(_rowKeys[w]);
      setState(() {
        found.add(w);
        if (from != null && to != null) _flying.add(w);
      });
      _feedback(_Fb.ok);
      await storage.setFound(n, found);
      if (from != null && to != null) {
        _fly(w, from, to);
      } else {
        _landed(w);
      }
    } else if (level.bonus.contains(w)) {
      if (bonusFound.contains(w)) {
        _say('Bu bonus kelimeyi zaten buldun');
        Sfx.play('yanlis', volume: 0.5);
        return _feedback(_Fb.dup);
      }
      HapticFeedback.mediumImpact();
      bonusFound.add(w);
      final full = await storage.addToJar();
      await storage.setBonusFound(n, bonusFound);
      await storage.addTotalBonus();
      Sfx.play('bonus');
      setState(() {});
      _say(full
          ? 'Bonus kavanozu doldu! +${GameStorage.jarChips} çip'
          : 'Bonus kelime! Kavanoz ${storage.jar}/${GameStorage.jarSize}');
      _feedback(_Fb.bonus);
    } else {
      HapticFeedback.heavyImpact();
      Sfx.play('yanlis');
      _feedback(_Fb.bad);
    }
  }

  /// Bonus kavanozu göstergesi: 10 bonus kelimede bir çip verir.
  Widget _jarBar() {
    final n = storage.jar;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const StarIcon(size: 18),
        const SizedBox(width: 6),
        Text('Bonus kavanozu',
            style: const TextStyle(
                color: AppColors.goldLight, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          height: 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: n / GameStorage.jarSize),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                backgroundColor: Colors.black26,
                color: AppColors.goldLight,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('$n/${GameStorage.jarSize}',
            style: const TextStyle(
                color: AppColors.goldLight, fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Rect? _rectOf(GlobalKey? k) {
    final box = k?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  /// Bulunan kelimenin harfleri önizlemeden tahtadaki yerine uçar.
  void _fly(String w, Rect from, Rect to) {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _WordFlight(
        word: w,
        from: from,
        to: to,
        onDone: () {
          entry.remove();
          _landed(w);
        },
      ),
    );
    Overlay.of(context).insert(entry);
  }

  void _landed(String w) {
    if (!mounted) return;
    Sfx.play('dogru');
    setState(() {
      _flying.remove(w);
      flash = w;
    });
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted && flash == w) setState(() => flash = null);
    });
    _checkWin();
  }

  void _checkWin() {
    if (_finishing || found.length < level.targets.length || _flying.isNotEmpty)
      return;
    _finishing = true;
    Future.delayed(const Duration(milliseconds: 700), _win);
  }

  Future<void> _win() async {
    if (!mounted) return;
    final done = level.number;
    if (widget.daily) return _winDaily();
    final reward = level.reward;
    await storage.setChips(storage.chips + reward);
    await storage.clearLevel(done);
    await storage.setLevel(done + 1);
    if (!mounted) return;
    Sfx.play('kazandin');
    final doubled = await showGameDialog<bool>(
      context,
      dismissible: false,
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

  Future<void> _winDaily() async {
    final reward = storage.puzzleReward;
    await storage.setChips(storage.chips + reward);
    await storage.finishPuzzle();
    if (!mounted) return;
    Sfx.play('kazandin');
    await showGameDialog<bool>(
      context,
      dismissible: false,
      builder: (ctx) => _WinDialog(
        level: level.number,
        reward: reward,
        bonus: bonusFound.length,
        allDone: false,
        streak: storage.puzzleStreak,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  /// Puan isteme: 6, 20 ve 60. bölüm sonunda, her biri bir kez.
  /// Apple/Google pencereyi yılda birkaç kezden fazla göstermez; bu yüzden az soruyoruz.
  static const reviewLevels = {6, 20, 60};

  Future<bool> _askReview(int done) async {
    if (testMode || !reviewLevels.contains(done) || storage.reviewAsked(done))
      return false;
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
    final go = await showGameDialog<String>(
      context,
      builder: (ctx) => GameDialogFrame(
        title: 'ÇİPİN YETMİYOR',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconBadge(icon: j.icon, size: 44),
                const SizedBox(width: 12),
                const ChipIcon(size: 30),
                const SizedBox(width: 4),
                Text('${j.cost}', style: display(26)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${j.label} jokeri için ${j.cost} çip gerekli. Kısa bir reklam izleyerek ya da mağazadan çip alabilirsin.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 15, height: 1.3),
            ),
            const SizedBox(height: 16),
            RewardedButton(
              label: 'İzle  +${GameStorage.rewardedChips}',
              onPressed: () => Navigator.pop(ctx, 'ad'),
            ),
            const SizedBox(height: 10),
            CandyButton.label('Mağaza',
                width: double.infinity,
                icon: Icons.storefront_rounded,
                onTap: () => Navigator.pop(ctx, 'shop')),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç',
                  style: TextStyle(color: Colors.white60, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
    if (go == 'shop') _openShop();
    if (go == 'ad') {
      final ok = await watchAdForChips(GameStorage.rewardedChips);
      if (!mounted) return;
      setState(() {});
      _say(ok
          ? '+${GameStorage.rewardedChips} çip kazandın!'
          : 'Reklam tamamlanmadı');
    }
  }

  Future<void> _openShop() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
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
    if (j == Joker.ilk &&
        unfound.every((w) => revealed[w]?.contains(0) ?? false)) {
      _say('İlk harfler zaten açık');
      return;
    }
    if (!await _pay(j)) return;
    HapticFeedback.mediumImpact();
    Sfx.play('bonus', volume: 0.7);
    setState(() {
      switch (j) {
        case Joker.harf:
          final w = unfound.first;
          final r = revealed[w] ?? <int>{};
          final i = List.generate(w.length, (k) => k)
              .firstWhere((k) => !r.contains(k));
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
    Sfx.play('karistir');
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
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Row(
                      children: [
                        RoundButton(
                          icon: Icons.arrow_back_rounded,
                          size: 42,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 10),
                        Text(widget.daily ? 'Günlük Bulmaca' : 'Bölüm $shown',
                            style: display(24)),
                        const Spacer(),
                        if (testMode)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CandyButton.label('Atla',
                                height: 36,
                                fontSize: 15,
                                color: CandyColor.plum,
                                onTap: _skip),
                          ),
                        ChipCounter(chips: storage.chips, onTap: _openShop),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: _board(),
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: _jarBar(),
                  ),
                  SizedBox(height: 52, child: Center(child: _preview())),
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
                  const SizedBox(height: 12),
                  _tools(),
                  const SizedBox(height: 6),
                  const AdBanner(),
                ],
              ),
              if (toast != null)
                Positioned(
                  top: 64,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(toast),
                      tween: Tween(begin: 0.6, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.plumDeep.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.gold, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black45, blurRadius: 10)
                          ],
                        ),
                        child: Text(toast!,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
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
    final cell = longest <= 4
        ? 48.0
        : longest == 5
            ? 42.0
            : longest == 6
                ? 36.0
                : longest == 7
                    ? 32.0
                    : 29.0;
    return LayoutBuilder(builder: (context, c) {
      return RepaintBoundary(
        child: Container(
          decoration: panelDecoration(),
          padding: const EdgeInsets.all(12),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: c.maxWidth - 24,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 18,
                runSpacing: 10,
                children: [for (final w in level.targets) _wordRow(w, cell)],
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _wordRow(String w, double cell) {
    final isFound = found.contains(w) && !_flying.contains(w);
    final rev = revealed[w] ?? const <int>{};
    final pulse = flash == w;
    return AnimatedScale(
      key: _rowKeys.putIfAbsent(w, GlobalKey.new),
      scale: pulse ? 1.12 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < w.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: LetterTile(
                  key: ValueKey(
                      '$w$i${isFound ? 'f' : rev.contains(i) ? 'r' : 'e'}'),
                  letter: (isFound || rev.contains(i)) ? w[i] : '',
                  size: cell,
                  height: cell * 1.08,
                  radius: cell * 0.2,
                  kind: isFound
                      ? TileKind.green
                      : rev.contains(i)
                          ? TileKind.hint
                          : TileKind.empty,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _preview() {
    if (sel.isEmpty || fb == _Fb.ok) return const SizedBox.shrink();
    final kind = switch (fb) {
      _Fb.bonus => TileKind.gold,
      _Fb.bad || _Fb.dup => TileKind.cream,
      _ => TileKind.gold,
    };
    final bad = fb == _Fb.bad || fb == _Fb.dup;
    final letters = word;
    final size = letters.length > 6 ? 34.0 : 38.0;
    return TweenAnimationBuilder<double>(
      key: ValueKey(fb),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      builder: (context, t, child) {
        final shake = bad ? math.sin(t * math.pi * 5) * 9 * (1 - t) : 0.0;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: Opacity(
        opacity: bad ? 0.75 : 1,
        child: Row(
          key: _previewKey,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < letters.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: LetterTile(
                  letter: letters[i],
                  size: size,
                  radius: size * 0.22,
                  kind: kind,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tools() {
    Widget btn(IconData icon, String label, Widget sub, VoidCallback onTap) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CandyButton(
              onTap: onTap,
              color: CandyColor.cream,
              height: 62,
              radius: 16,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconBadge(icon: icon, size: 26),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.1)),
                  ),
                  sub,
                ],
              ),
            ),
          ),
        );
    Widget sub(Joker j) {
      final stock = storage.jokers(j.name);
      const st = TextStyle(
          color: Color(0xFF8A5A2A),
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          height: 1.1);
      if (stock > 0) return Text('$stock hak', style: st);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ChipIcon(size: 11),
          const SizedBox(width: 2),
          Text('${j.cost}', style: st)
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          btn(
              Icons.shuffle_rounded,
              'Karıştır',
              const Text('ücretsiz',
                  style: TextStyle(
                      color: Color(0xFF8A5A2A),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      height: 1.1)),
              _shuffle),
          for (final j in Joker.values)
            btn(j.icon, j.label, sub(j), () => _useJoker(j)),
        ],
      ),
    );
  }
}

/// Bulunan kelimenin harfleri sırayla, kavis çizerek tahtadaki yerine uçar.
class _WordFlight extends StatefulWidget {
  const _WordFlight(
      {required this.word,
      required this.from,
      required this.to,
      required this.onDone});
  final String word;
  final Rect from;
  final Rect to;
  final VoidCallback onDone;

  @override
  State<_WordFlight> createState() => _WordFlightState();
}

class _WordFlightState extends State<_WordFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + widget.word.length * 45),
  )
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.word.length;
    final fs = widget.from.width / n;
    final ts = widget.to.width / n;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          children: [
            for (var i = 0; i < n; i++) _letter(i, n, fs, ts),
          ],
        ),
      ),
    );
  }

  Widget _letter(int i, int n, double fs, double ts) {
    final total = _c.duration!.inMilliseconds;
    final delay = i * 45 / total;
    final span = 1 - (n - 1) * 45 / total;
    final raw = ((_c.value - delay) / span).clamp(0.0, 1.0);
    final t = Curves.easeInOutCubic.transform(raw);
    final a = Offset(widget.from.left + fs * i, widget.from.top);
    final b = Offset(widget.to.left + ts * i, widget.to.top);
    final p = Offset.lerp(a, b, t)! + Offset(0, -60 * math.sin(math.pi * t));
    final size = (fs + (ts - fs) * t) - 3;
    return Positioned(
      left: p.dx + 1.5,
      top: p.dy,
      child: Transform.rotate(
        angle: math.sin(math.pi * t) * 0.35 * (i.isEven ? 1 : -1),
        child: LetterTile(
          letter: widget.word[i],
          size: size,
          height: size * 1.05,
          radius: size * 0.22,
          kind: t > 0.85 ? TileKind.green : TileKind.gold,
        ),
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
    this.streak,
  });
  final int level;
  final int reward;
  final int bonus;
  final bool allDone;

  /// Günlük bulmacada güncel seri; normal bölümde null.
  final int? streak;

  @override
  State<_WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<_WinDialog>
    with SingleTickerProviderStateMixin {
  bool doubled = false;
  bool busy = false;
  late final AnimationController _stars = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  int get level => widget.level;
  int get reward => widget.reward;
  int get bonus => widget.bonus;
  bool get allDone => widget.allDone;
  bool get daily => widget.streak != null;

  @override
  void initState() {
    super.initState();
    for (var k = 0; k < 3; k++) {
      Future.delayed(Duration(milliseconds: 250 + k * 220), () {
        if (mounted) Sfx.play('cip', volume: 0.8);
      });
    }
  }

  @override
  void dispose() {
    _stars.dispose();
    super.dispose();
  }

  Future<void> _double() async {
    setState(() => busy = true);
    final ok = await watchAdForChips(reward);
    if (!mounted) return;
    if (ok) Sfx.play('bonus');
    setState(() {
      busy = false;
      doubled = ok;
    });
  }

  Widget _star(int k, double size, double lift) {
    final start = 0.15 + k * 0.2;
    final t = ((_stars.value - start) / 0.35).clamp(0.0, 1.0);
    final s = Curves.elasticOut.transform(t);
    return Transform.translate(
      offset: Offset(0, lift),
      child: Transform.scale(
        scale: s,
        child: Transform.rotate(
            angle: (1 - t) * -1.2, child: StarIcon(size: size)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GameDialogFrame(
          title: daily
              ? 'GÜNLÜK TAMAM!'
              : allDone
                  ? 'TEBRİKLER!'
                  : 'BÖLÜM TAMAM!',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _stars,
                builder: (context, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _star(0, 54, 6),
                    _star(1, 74, -6),
                    _star(2, 54, 6)
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                decoration: panelDecoration(radius: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ChipIcon(size: 32),
                    const SizedBox(width: 8),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0,
                          end: (doubled ? reward * 2 : reward).toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) =>
                          Text('+${v.round()}', style: display(30)),
                    ),
                  ],
                ),
              ),
              if (bonus > 0) ...[
                const SizedBox(height: 8),
                Text('Bu bulmacada $bonus bonus kelime buldun',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.goldLight, fontSize: 14.5)),
              ],
              if (daily) ...[
                const SizedBox(height: 8),
                Text(
                    '${widget.streak} günlük seri! Yarın gel, ödülün büyüsün.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
              ],
              if (allDone) ...[
                const SizedBox(height: 8),
                Text(
                    '$levelCount bölümün hepsini bitirdin! Bölümler baştan başlıyor.',
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 14.5)),
              ],
              if (!doubled && !busy) ...[
                const SizedBox(height: 16),
                RewardedButton(
                    label: 'İzle, ödülü 2 katına çıkar', onPressed: _double),
              ],
              if (doubled) ...[
                const SizedBox(height: 10),
                const Text('Ödül 2 katına çıktı!',
                    style: TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ],
              const SizedBox(height: 14),
              CandyButton.label(
                daily ? 'Tamam' : 'Bölüm ${level % levelCount + 1}',
                width: double.infinity,
                height: 56,
                fontSize: 22,
                icon: daily ? Icons.check_rounded : Icons.arrow_forward_rounded,
                onTap: busy ? null : () => Navigator.pop(context, doubled),
              ),
            ],
          ),
        ),
        const Positioned.fill(child: Confetti()),
      ],
    );
  }
}
