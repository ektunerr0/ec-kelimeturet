import 'package:shared_preferences/shared_preferences.dart';

/// Test sürümü: `flutter build apk --dart-define=TEST_MODE=true`
/// Sınırsız çip (jokerler bedava), bölüm atlama ve bölüme gitme açılır.
const testMode = bool.fromEnvironment('TEST_MODE');

/// Oyuncunun ilerlemesini cihazda saklar.
class GameStorage {
  GameStorage._(this._prefs);
  final SharedPreferences _prefs;

  static Future<GameStorage> load() async {
    final s = GameStorage._(await SharedPreferences.getInstance());
    await s._touchClock();
    return s;
  }

  // ---- Saat hilesine karşı: görülen en ileri zamanı sakla ----
  int get _lastSeen => _prefs.getInt('p_last_seen') ?? 0;
  Future<void> _touchClock() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now > _lastSeen) await _prefs.setInt('p_last_seen', now);
  }

  /// Telefonun saati daha önce görülen zamandan 1 saatten fazla geri alınmışsa true.
  bool get clockMovedBack =>
      DateTime.now().millisecondsSinceEpoch < _lastSeen - const Duration(hours: 1).inMilliseconds;

  // ---- Ayarlar ----
  bool get soundOn => _prefs.getBool('p_sound') ?? true;
  Future<void> setSoundOn(bool v) => _prefs.setBool('p_sound', v);

  // ---- Puan isteme ----
  bool reviewAsked(int level) => _prefs.getBool('p_review_$level') ?? false;
  Future<void> setReviewAsked(int level) => _prefs.setBool('p_review_$level', true);

  /// Oynanacak bölüm (1'den başlar).
  int get level => _prefs.getInt('p_level') ?? 1;
  Future<void> setLevel(int value) => _prefs.setInt('p_level', value);

  /// Oyun parası: çip.
  int get chips => testMode ? 999999 : (_prefs.getInt('p_chips') ?? 200);
  Future<void> setChips(int value) async {
    if (testMode) return;
    await _prefs.setInt('p_chips', value < 0 ? 0 : value);
  }

  /// Başlangıç paketi alındı mı (alındıysa tam ekran reklam yok).
  bool get starterBought => _prefs.getBool('p_starter') ?? false;
  Future<void> setStarterBought() => _prefs.setBool('p_starter', true);

  /// Stoktaki jokerler (çarkıfelek ve günlük bonustan gelir).
  int jokers(String id) => _prefs.getInt('p_joker_$id') ?? 0;
  Future<void> addJoker(String id, int n) async {
    if (testMode && n < 0) return;
    await _prefs.setInt('p_joker_$id', (jokers(id) + n).clamp(0, 999).toInt());
  }

  // ---- Günlük giriş bonusu ----
  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Saat geri alınmışsa (ileri alıp bonus toplayıp geri dönme hilesi) bonus verilmez.
  bool get dailyAvailable =>
      !clockMovedBack && _prefs.getString('p_daily_date') != _day(DateTime.now());

  int get nextDailyDay {
    final last = _prefs.getString('p_daily_date');
    final yesterday = _day(DateTime.now().subtract(const Duration(days: 1)));
    final streak = last == yesterday ? (_prefs.getInt('p_daily_streak') ?? 0) : 0;
    return streak % 7 + 1;
  }

  Future<void> claimDaily(int day) async {
    await _touchClock();
    await _prefs.setString('p_daily_date', _day(DateTime.now()));
    await _prefs.setInt('p_daily_streak', day);
  }

  // ---- Günlük bulmaca: her gün yeni bir bulmaca, art arda günlerde seri büyür ----
  /// Bugünün bulmacası çözüldü mü?
  bool get puzzleDoneToday => _prefs.getString('p_pz_date') == _day(DateTime.now());

  /// Geçerli seri (dün de çözdüyse devam eder, yoksa sıfırlanmış sayılır).
  int get puzzleStreak {
    final last = _prefs.getString('p_pz_date');
    final today = _day(DateTime.now());
    final yesterday = _day(DateTime.now().subtract(const Duration(days: 1)));
    if (last == today || last == yesterday) return _prefs.getInt('p_pz_streak') ?? 0;
    return 0;
  }

  /// Bulmaca ödülü: 40 çip + seri başına 10 (en çok 100 ekstra).
  int get puzzleReward => 40 + (puzzleStreak.clamp(0, 10)) * 10;

  /// Bulmacayı çözüldü olarak kaydeder, seriyi bir artırır.
  Future<void> finishPuzzle() async {
    final streak = puzzleStreak + 1;
    await _touchClock();
    await _prefs.setString('p_pz_date', _day(DateTime.now()));
    await _prefs.setInt('p_pz_streak', streak);
  }

  // ---- Ödüllü reklam: günde en çok [rewardedDailyLimit] kez ----
  static const rewardedDailyLimit = 10;
  static const rewardedChips = 20;

  int get rewardedToday => _prefs.getString('p_rw_date') == _day(DateTime.now())
      ? (_prefs.getInt('p_rw_count') ?? 0)
      : 0;
  bool get rewardedLeft => rewardedToday < rewardedDailyLimit;
  Future<void> addRewardedWatch() async {
    final n = rewardedToday + 1;
    await _prefs.setString('p_rw_date', _day(DateTime.now()));
    await _prefs.setInt('p_rw_count', n);
  }

  // ---- Oynanan bölümün durumu (uygulama kapanınca kaldığı yerden) ----
  Set<String> found(int level) => (_prefs.getStringList('p_found_$level') ?? const []).toSet();
  Future<void> setFound(int level, Set<String> w) => _prefs.setStringList('p_found_$level', w.toList());

  Set<String> bonusFound(int level) => (_prefs.getStringList('p_bonus_$level') ?? const []).toSet();
  Future<void> setBonusFound(int level, Set<String> w) =>
      _prefs.setStringList('p_bonus_$level', w.toList());

  /// Joker ile açılan harfler: "KELİME:0,2".
  Map<String, Set<int>> revealed(int level) {
    final out = <String, Set<int>>{};
    for (final s in _prefs.getStringList('p_rev_$level') ?? const <String>[]) {
      final i = s.indexOf(':');
      if (i < 0) continue;
      out[s.substring(0, i)] = s
          .substring(i + 1)
          .split(',')
          .where((e) => e.isNotEmpty)
          .map(int.parse)
          .toSet();
    }
    return out;
  }

  Future<void> setRevealed(int level, Map<String, Set<int>> r) => _prefs.setStringList(
      'p_rev_$level', [for (final e in r.entries) '${e.key}:${e.value.join(',')}']);

  /// Toplam bulunan bonus kelime (istatistik).
  int get totalBonus => _prefs.getInt('p_total_bonus') ?? 0;
  Future<void> addTotalBonus() => _prefs.setInt('p_total_bonus', totalBonus + 1);

  /// Bonus kavanozu: her bonus kelime bir damla, [jarSize] damlada [jarChips] çip.
  static const jarSize = 10;
  static const jarChips = 25;
  int get jar => _prefs.getInt('p_jar') ?? 0;

  /// Kavanoza bir kelime ekler. Kavanoz dolduysa çipi verir ve true döner.
  Future<bool> addToJar() async {
    final n = jar + 1;
    if (n >= jarSize) {
      await _prefs.setInt('p_jar', 0);
      await setChips(chips + jarChips);
      return true;
    }
    await _prefs.setInt('p_jar', n);
    return false;
  }

  Future<void> clearLevel(int level) async {
    await _prefs.remove('p_found_$level');
    await _prefs.remove('p_bonus_$level');
    await _prefs.remove('p_rev_$level');
  }
}
