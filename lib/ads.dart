import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob reklam kimlikleri.
/// ŞU AN GOOGLE'IN TEST KİMLİKLERİ KULLANILIYOR. Mağazaya yüklemeden önce
/// AdMob panelinden aldığın gerçek kimlikleri buraya yaz
/// (uygulama kimliği ise tools/platform_ayarla.py içinde).
class AdIds {
  // Gerçek reklamlar yalnızca mağaza (release) derlemesinde çıkar. Geliştirirken
  // ve simülatörde Google'ın test reklamları kullanılır; kendi reklamına
  // tıklamak AdMob hesabını kapattırabilir.
  // Android için henüz AdMob uygulaması yok: orada şimdilik test kimlikleri.
  static bool get _real => kReleaseMode && Platform.isIOS;

  static String get banner => _real
      ? 'ca-app-pub-9208170252328590/8801423822'
      : Platform.isIOS
          ? 'ca-app-pub-3940256099942544/2934735716'
          : 'ca-app-pub-3940256099942544/6300978111';

  static String get interstitial => _real
      ? 'ca-app-pub-9208170252328590/6464528388'
      : Platform.isIOS
          ? 'ca-app-pub-3940256099942544/4411468910'
          : 'ca-app-pub-3940256099942544/1033173712';

  /// Ödüllü reklam ("Reklam izle, çip kazan").
  static String get rewarded => _real
      ? 'ca-app-pub-9208170252328590/2236015475'
      : Platform.isIOS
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

  /// Mağaza ekran görüntüleri için: `--dart-define=SCREENSHOTS=true` reklamları kapatır.
  static const _screenshots = bool.fromEnvironment('SCREENSHOTS');

  bool get supported => !_screenshots && !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Reklamlar başladı mı (banner buna göre yüklenir).
  final ValueNotifier<bool> started = ValueNotifier(false);

  /// Gizlilik ayarları butonu gösterilmeli mi (Avrupa'daki oyuncular için zorunlu).
  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(false);

  /// Uygulama açılınca ana ekrandan çağrılır. Sırası:
  /// 1) Avrupa (GDPR) reklam onay formu: Google'ın UMP aracı, gerekiyorsa gösterir.
  /// 2) iPhone'da "takip izni" penceresi (App Tracking Transparency).
  /// 3) İzin varsa reklamlar başlar.
  /// Onay formunun metni AdMob panelinde "Gizlilik ve mesajlaşma" bölümünden açılır.
  Future<void> init() async {
    if (!supported || _ready) return;
    await _gatherConsent();
    await _requestTracking();
    try {
      // Onay formu yüklenemese bile (internet yok vb.) Google daha önceki onayı hatırlar.
      final canAds = await ConsentInformation.instance.canRequestAds();
      final status = await ConsentInformation.instance.getConsentStatus();
      if (!canAds && status != ConsentStatus.unknown) return;
      await MobileAds.instance.initialize();
      _ready = true;
      started.value = true;
      _loadInterstitial();
      _loadRewarded();
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> _gatherConsent() async {
    final done = Completer<void>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
          final req = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
          privacyOptionsRequired.value = req == PrivacyOptionsRequirementStatus.required;
          if (!done.isCompleted) done.complete();
        },
        (_) {
          if (!done.isCompleted) done.complete();
        },
      );
    } catch (_) {
      if (!done.isCompleted) done.complete();
    }
    await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  Future<void> _requestTracking() async {
    if (!Platform.isIOS) return;
    try {
      final st = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (st == TrackingStatus.notDetermined) {
        // iOS pencereyi uygulama tam açılmadan gösterirse yok sayar; kısa bekleme.
        await Future.delayed(const Duration(milliseconds: 400));
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) {}
  }

  /// "Gizlilik ayarları" butonu: oyuncu reklam onayını değiştirebilir.
  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((_) {});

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
    if (Ads.instance.started.value) {
      _load();
    } else {
      Ads.instance.started.addListener(_onStarted);
    }
  }

  void _onStarted() {
    if (!Ads.instance.started.value || !mounted) return;
    Ads.instance.started.removeListener(_onStarted);
    _load();
  }

  void _load() {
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
    Ads.instance.started.removeListener(_onStarted);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Ads.instance.supported) return const SizedBox.shrink();
    final ad = _ad;
    // Reklamın çevresinde oyunla uyumlu koyu bir şerit.
    return Container(
      height: 58,
      width: double.infinity,
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF22040F),
        border: Border(top: BorderSide(color: const Color(0xFFFFB627).withValues(alpha: 0.45), width: 1.5)),
      ),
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
