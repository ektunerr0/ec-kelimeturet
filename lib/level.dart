import 'levels.dart';

/// Toplam bölüm sayısı.
int get levelCount => bolumVerisi.length;

/// Bir bölüm: çemberdeki harfler, bulunması gereken kelimeler, bonus kelimeler.
class Level {
  Level._(this.number, this.letters, this.targets, this.bonus);

  /// 1'den başlar. 300'den sonra bölümler baştan döner.
  final int number;
  final List<String> letters;

  /// Kısadan uzuna sıralı.
  final List<String> targets;
  final Set<String> bonus;

  factory Level.of(int number) {
    final raw = bolumVerisi[(number - 1) % bolumVerisi.length];
    final parts = raw.split('|');
    final letters = parts[0].split('');
    final targets = parts[1].split(',')
      ..sort((a, b) => a.length != b.length ? a.length - b.length : a.compareTo(b));
    final bonus = parts.length > 2 && parts[2].isNotEmpty ? parts[2].split(',').toSet() : <String>{};
    return Level._(number, letters, targets, bonus);
  }

  /// Bölüm sonunda kazanılan çip: harf sayısı arttıkça artar.
  int get reward => 10 + letters.length * 3;
}

/// Türkçe büyük harf (i → İ, ı → I).
String trUpper(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
