import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'app.dart';

/// Ses efektleri. Dosyalar tools/ses_uret.py ile üretilir (assets/sounds).
/// Ayarlardan kapatılabilir; telefon sessizdeyken iPhone'da duyulmaz.
class Sfx {
  Sfx._();

  static final Map<String, AudioPool> _pools = {};
  static bool _ready = false;

  static const _names = [
    'harf_1', 'harf_2', 'harf_3', 'harf_4', 'harf_5', 'harf_6', 'harf_7', 'harf_8',
    'dogru', 'bonus', 'yanlis', 'kazandin', 'tik', 'cip', 'cark', 'karistir',
  ];

  static Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      // Arka planda çalan müziği kesme; iPhone sessizdeyken çalma.
      await AudioPlayer.global.setAudioContext(AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ));
      for (final n in _names) {
        _pools[n] = await AudioPool.createFromAsset(
          path: 'sounds/$n.wav',
          maxPlayers: n.startsWith('harf') || n == 'cark' || n == 'cip' ? 3 : 2,
        );
      }
    } catch (e) {
      debugPrint('Sfx init: $e');
    }
  }

  static void play(String name, {double volume = 1}) {
    if (!appStorage.soundOn) return;
    final p = _pools[name];
    if (p == null) return;
    p.start(volume: volume).catchError((_) => () async {});
  }

  /// Kaydırırken k. harf (1'den başlar): her harfte bir nota yükselir.
  static void letter(int k) => play('harf_${k.clamp(1, 8)}', volume: 0.8);
  static void tap() => play('tik', volume: 0.6);
}
