import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_turet/game_screen.dart';
import 'package:kelime_turet/level.dart';

bool fits(String w, List<String> letters) {
  final pool = [...letters];
  for (final ch in w.split('')) {
    if (!pool.remove(ch)) return false;
  }
  return true;
}

void main() {
  test('300 bölüm var', () => expect(levelCount, 300));

  test('Her kelime çemberdeki harflerle yazılabiliyor, tekrar yok', () {
    final bases = <String>{};
    var prevLetters = 0;
    for (var n = 1; n <= levelCount; n++) {
      final l = Level.of(n);
      // Dalga düzeni: arada daha kolay "nefes" ve daha zor bölümler var.
      expect(l.letters.length, greaterThanOrEqualTo(prevLetters - 2), reason: 'harf sayısı çok düştü @ $n');
      prevLetters = l.letters.length > prevLetters ? l.letters.length : prevLetters;
      expect(l.targets.length, greaterThanOrEqualTo(2), reason: '@ $n');
      expect(l.targets.toSet().length, l.targets.length, reason: '@ $n');
      expect(l.targets.any((w) => w.length == l.letters.length), isTrue,
          reason: 'bütün harfleri kullanan kelime yok @ $n');
      for (final w in [...l.targets, ...l.bonus]) {
        expect(w.length, greaterThanOrEqualTo(3), reason: '$w @ $n');
        expect(fits(w, l.letters), isTrue, reason: '$w @ $n');
      }
      expect(l.bonus.intersection(l.targets.toSet()), isEmpty, reason: '@ $n');
      final key = (l.letters.toList()..sort()).join();
      expect(bases.add(key), isTrue, reason: 'aynı harfler tekrar @ $n');
    }
  });

  test('Harf sayısı 4 ile başlar, 8 ile biter; 300 sonrası baştan', () {
    expect(Level.of(1).letters.length, 4);
    expect(Level.of(300).letters.length, 8);
    expect(Level.of(301).letters, Level.of(1).letters);
  });

  test('Reklam: 30a kadar 3te bir, 50ye kadar 2de bir, sonra her bölüm', () {
    final ads = [for (var n = 1; n <= 60; n++) if (showAdAfter(n)) n];
    expect(ads.where((n) => n <= 30), [3, 6, 9, 12, 15, 18, 21, 24, 27, 30]);
    expect(ads.where((n) => n > 30 && n <= 50), [32, 34, 36, 38, 40, 42, 44, 46, 48, 50]);
    expect(ads.where((n) => n > 50).length, 10);
  });
}
