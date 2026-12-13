import 'package:flutter/material.dart';

import 'ads.dart';
import 'app.dart';
import 'daily_bonus.dart';
import 'game_screen.dart';
import 'level.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'tiles.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  /// Logodaki taşlar birkaç saniyede bir sırayla zıplar.
  late final AnimationController _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600))
    ..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Önce gizlilik izinleri (reklam onayı, iPhone takip izni), sonra günlük bonus.
      await Ads.instance.init();
      if (!mounted) return;
      await showDailyBonusIfNeeded(context, appStorage);
      if (mounted) setState(() {});
    });
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() {});
  }

  /// Test sürümü: istenen bölüme atlar.
  Future<void> _jump() async {
    final ctrl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgTop,
        title: const Text('Bölüme git'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: '1 – $levelCount'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: const Text('Git'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (n == null || n < 1) return;
    await appStorage.setLevel(n.clamp(1, levelCount).toInt());
    if (mounted) setState(() {});
  }

  Future<void> _settings() async {
    await showGameDialog<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => GameDialogFrame(
          title: 'AYARLAR',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SettingRow(
                icon: appStorage.soundOn
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                label: 'Ses efektleri',
                value: appStorage.soundOn,
                onChanged: (v) async {
                  await appStorage.setSoundOn(v);
                  set(() {});
                },
              ),
              ValueListenableBuilder<bool>(
                valueListenable: Ads.instance.privacyOptionsRequired,
                builder: (context, req, _) => req
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: CandyButton.label(
                          'Gizlilik ayarları',
                          color: CandyColor.cream,
                          height: 46,
                          fontSize: 17,
                          icon: Icons.shield_outlined,
                          onTap: Ads.instance.showPrivacyOptions,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              CandyButton.label('Tamam',
                  width: 180, onTap: () => Navigator.pop(ctx)),
              const SizedBox(height: 6),
              const Text('Harf Kaydır · EC Works',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final level = appStorage.level;
    final shown = (level - 1) % levelCount + 1;
    final letters = Level.of(level).letters.length;
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Row(
                  children: [
                    RoundButton(icon: Icons.settings_rounded, onTap: _settings),
                    const SizedBox(width: 10),
                    if (testMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                            color: AppColors.wrong,
                            borderRadius: BorderRadius.circular(8)),
                        child: const Text('TEST',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                      ),
                    const Spacer(),
                    ChipCounter(
                        chips: appStorage.chips,
                        onTap: () => _go(const ShopScreen())),
                  ],
                ),
              ),
              const Spacer(),
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _wave,
                  builder: (context, _) =>
                      HarfKaydirLogo(tile: 50, wave: _wave.value),
                ),
              ),
              const SizedBox(height: 14),
              Text('Harfleri kaydır, kelimeleri bul!',
                  style: display(17,
                      color: AppColors.cream.withValues(alpha: 0.85),
                      w: FontWeight.w700)),
              const Spacer(),
              _LevelCard(shown: shown, letters: letters),
              const SizedBox(height: 22),
              CandyButton.label(
                'OYNA',
                width: 250,
                height: 66,
                fontSize: 30,
                icon: Icons.play_arrow_rounded,
                onTap: () => _go(const GameScreen()),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _DailyButton(onTap: () => _go(const GameScreen(daily: true))),
                  const SizedBox(width: 12),
                  CandyButton.label(
                    'Mağaza',
                    width: 150,
                    height: 50,
                    fontSize: 18,
                    color: CandyColor.cream,
                    icon: Icons.storefront_rounded,
                    onTap: () => _go(const ShopScreen()),
                  ),
                  if (testMode) ...[
                    const SizedBox(width: 12),
                    CandyButton.label(
                      'Bölüme git',
                      width: 150,
                      height: 50,
                      fontSize: 17,
                      color: CandyColor.plum,
                      onTap: _jump,
                    ),
                  ],
                ],
              ),
              const Spacer(flex: 2),
              const AdBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Günlük bulmaca düğmesi: bugün çözüldüyse tik, değilse seri ve ödül gösterir.
class _DailyButton extends StatelessWidget {
  const _DailyButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = appStorage.puzzleDoneToday;
    final streak = appStorage.puzzleStreak;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CandyButton.label(
          'Günlük',
          width: 150,
          height: 50,
          fontSize: 18,
          color: CandyColor.plum,
          icon: done ? Icons.check_circle_rounded : Icons.calendar_today_rounded,
          onTap: done ? null : onTap,
        ),
        if (!done || streak > 0)
          Positioned(
            right: -6,
            top: -10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: done ? AppColors.goldLight : AppColors.wrong,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                done ? '$streak gün seri' : (streak > 0 ? '$streak gün seri' : 'Yeni!'),
                style: TextStyle(
                    color: done ? Colors.black87 : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bölüm kartı: numara, harf sayısı ve ilerleme çubuğu.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.shown, required this.letters});
  final int shown;
  final int letters;

  @override
  Widget build(BuildContext context) {
    final p = shown / levelCount;
    return Container(
      width: 290,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: panelDecoration(radius: 20),
      child: Column(
        children: [
          Row(
            children: [
              const StarIcon(size: 26),
              const SizedBox(width: 8),
              Text('Bölüm $shown', style: display(24)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$letters harf',
                    style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Stack(
                children: [
                  Container(color: Colors.black.withValues(alpha: 0.4)),
                  FractionallySizedBox(
                    widthFactor: p.clamp(0.04, 1.0),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppColors.goldLight, AppColors.goldDark],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text('$shown / $levelCount',
                style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: panelDecoration(radius: 16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.goldLight),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ),
            Switch(
              value: value,
              activeThumbColor: AppColors.ink,
              activeTrackColor: AppColors.gold,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}
