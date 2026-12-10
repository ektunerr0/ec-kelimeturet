import 'package:flutter_test/flutter_test.dart';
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
      expect(l.letters.length, greaterThanOrEqualTo(prevLetters), reason: 'harf sayısı azaldı @ $n');
      prevLetters = l.letters.length;
      expect(l.targets.length, greaterThanOrEqualTo(3), reason: '@ $n');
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
}
