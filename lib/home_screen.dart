import 'package:flutter/material.dart';

import 'ads.dart';
import 'app.dart';
import 'daily_bonus.dart';
import 'game_screen.dart';
import 'level.dart';
import 'shop_screen.dart';
import 'storage.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (testMode) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                            color: AppColors.wrong, borderRadius: BorderRadius.circular(8)),
                        child: const Text('TEST SÜRÜMÜ',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ),
                      const Spacer(),
                    ],
                    ChipCounter(chips: appStorage.chips, onTap: () => _go(const ShopScreen())),
                  ],
                ),
              ),
              const Spacer(),
              const _Logo(),
              const SizedBox(height: 10),
              const Text('Harflerden kelime türet',
                  style: TextStyle(color: Colors.white70, fontSize: 16)),
              const Spacer(),
              Text('Bölüm $shown / $levelCount',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('$letters harf',
                  style: const TextStyle(color: Colors.white60, fontSize: 15)),
              const SizedBox(height: 18),
              SizedBox(
                width: 240,
                height: 62,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.correct,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  onPressed: () => _go(const GameScreen()),
                  child: const Text('OYNA'),
                ),
              ),
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: () => _go(const ShopScreen()),
                icon: const Icon(Icons.storefront, color: AppColors.gold),
                label: const Text('Mağaza',
                    style: TextStyle(color: Colors.white, fontSize: 17)),
              ),
              if (testMode)
                TextButton.icon(
                  onPressed: _jump,
                  icon: const Icon(Icons.fast_forward_rounded, color: AppColors.gold),
                  label: const Text('Bölüme git',
                      style: TextStyle(color: Colors.white, fontSize: 17)),
                ),
              const Spacer(flex: 2),
              ValueListenableBuilder<bool>(
                valueListenable: Ads.instance.privacyOptionsRequired,
                builder: (context, req, _) => req
                    ? TextButton(
                        onPressed: Ads.instance.showPrivacyOptions,
                        child: const Text('Gizlilik ayarları',
                            style: TextStyle(color: Colors.white54, fontSize: 13)),
                      )
                    : const SizedBox.shrink(),
              ),
              const AdBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    Widget row(String s, Color c) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final ch in s.split(''))
              Container(
                width: 40,
                height: 46,
                margin: const EdgeInsets.all(2.5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 3))],
                ),
                child: Text(ch,
                    style: const TextStyle(
                        color: AppColors.ink, fontSize: 26, fontWeight: FontWeight.w900)),
              ),
          ],
        );
    return Column(children: [
      row('KELİME', AppColors.cell),
      const SizedBox(height: 4),
      row('TÜRET', AppColors.selecting),
    ]);
  }
}
