import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob reklam kimlikleri.
/// ŞU AN GOOGLE'IN TEST KİMLİKLERİ KULLANILIYOR. Mağazaya yüklemeden önce
/// AdMob panelinden aldığın gerçek kimlikleri buraya yaz
/// (uygulama kimliği ise tools/platform_ayarla.py içinde).
class AdIds {
  static String get banner => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/2934735716'
      : 'ca-app-pub-3940256099942544/6300978111';

  static String get interstitial => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/4411468910'
      : 'ca-app-pub-3940256099942544/1033173712';

  /// Ödüllü reklam ("Reklam izle, çip kazan").
  static String get rewarded => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';
}

class Ads {
  Ads._();
  static final Ads instance = Ads._();

  bool _ready = false;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;

  /// Ödüllü reklam izlenmeye hazır mı (butonlar buna göre görünür).
  final ValueNotifier<bool> rewardedReady = ValueNotifier(false);
  DateTime _lastShown = DateTime.fromMillisecondsSinceEpoch(0);

  /// İki tam ekran reklam arasındaki en kısa süre (şu an sınır yok: her bölüm sonunda).
  static const minGap = Duration.zero;

  bool get supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!supported || _ready) return;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      _loadInterstitial();
      _loadRewarded();
    } catch (_) {
      _ready = false;
    }
  }

  void _loadInterstitial() {
    if (!_ready) return;
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) {
          _interstitial = null;
          Future.delayed(const Duration(seconds: 30), _loadInterstitial);
        },
      ),
    );
  }

  void _loadRewarded() {
    if (!_ready) return;
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          rewardedReady.value = true;
        },
        onAdFailedToLoad: (_) {
          _rewarded = null;
          rewardedReady.value = false;
          Future.delayed(const Duration(seconds: 30), _loadRewarded);
        },
      ),
    );
  }

  /// Ödüllü reklamı gösterir. Oyuncu sonuna kadar izlediyse true döner.
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) return false;
    var earned = false;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
    );
    _rewarded = null;
    rewardedReady.value = false;
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    await done.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    _lastShown = DateTime.now();
    _loadRewarded();
    return earned;
  }

  /// Bölüm sonunda tam ekran reklam gösterir; reklam kapanınca biter.
  Future<void> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) return;
    if (DateTime.now().difference(_lastShown) < minGap) return;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
    );
    _interstitial = null;
    _lastShown = DateTime.now();
    await ad.show();
    await done.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    _loadInterstitial();
  }
}

/// Ekranın altındaki banner reklam.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!Ads.instance.supported) return;
    _ad = BannerAd(
      adUnitId: AdIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    return SizedBox(
      height: 50,
      child: (ad != null && _loaded)
          ? Center(
              child: SizedBox(
                width: ad.size.width.toDouble(),
                height: ad.size.height.toDouble(),
                child: AdWidget(ad: ad),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
