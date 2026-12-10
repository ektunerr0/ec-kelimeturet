import 'package:flutter/material.dart';

import 'ads.dart';
import 'app.dart';
import 'storage.dart';
import 'theme.dart';

/// Ödüllü reklam şu an izlenebilir mi (reklam yüklü ve günlük hak bitmemiş).
bool get canWatchRewarded => Ads.instance.rewardedReady.value && appStorage.rewardedLeft;

/// Ödüllü reklamı gösterir; oyuncu sonuna kadar izlerse [chips] çip ekler.
/// Çip eklendiyse true döner.
Future<bool> watchAdForChips(int chips) async {
  if (!appStorage.rewardedLeft) return false;
  final earned = await Ads.instance.showRewarded();
  if (!earned) return false;
  await appStorage.addRewardedWatch();
  await appStorage.setChips(appStorage.chips + chips);
  return true;
}

/// "Reklam izle, +25 çip" butonu. Reklam hazır değilse görünmez.
class RewardedButton extends StatelessWidget {
  const RewardedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.dark = false,
  });

  final String label;
  final VoidCallback onPressed;

  /// Açık renkli pencerelerin içinde koyu buton.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Ads.instance.rewardedReady,
      builder: (context, ready, _) {
        if (!ready || !appStorage.rewardedLeft) return const SizedBox.shrink();
        return FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: dark ? AppColors.ink : AppColors.hint,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: onPressed,
          icon: const Icon(Icons.play_circle_fill_rounded),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        );
      },
    );
  }
}

/// Mağaza için: "Ücretsiz çip" satırı.
class FreeChipsTile extends StatefulWidget {
  const FreeChipsTile({super.key, required this.onEarned});
  final VoidCallback onEarned;

  @override
  State<FreeChipsTile> createState() => _FreeChipsTileState();
}

class _FreeChipsTileState extends State<FreeChipsTile> {
  bool _busy = false;

  Future<void> _watch() async {
    setState(() => _busy = true);
    final ok = await watchAdForChips(GameStorage.rewardedChips);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) widget.onEarned();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Ads.instance.rewardedReady,
      builder: (context, ready, _) {
        final left = GameStorage.rewardedDailyLimit - appStorage.rewardedToday;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.hint, width: 2),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 54,
                height: 40,
                child: Icon(Icons.ondemand_video_rounded, color: AppColors.hint, size: 36),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${GameStorage.rewardedChips} Çip Ücretsiz',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                    Text(
                      left > 0 ? 'Kısa bir reklam izle · bugün $left hak' : 'Bugünlük hakların bitti',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.hint,
                  foregroundColor: Colors.white,
                ),
                onPressed: (!ready || left <= 0 || _busy) ? null : _watch,
                child: const Text('İzle', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        );
      },
    );
  }
}
