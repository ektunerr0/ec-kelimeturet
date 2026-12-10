import 'package:flutter/material.dart';

/// Oyundaki jokerler. Stokta varsa bedava kullanılır, yoksa çiple alınır.
enum Joker {
  harf('Harf', Icons.lightbulb, 25, 'Bir kelimenin sıradaki harfini açar'),
  ilk('İlk Harfler', Icons.looks_one, 45, 'Bütün kelimelerin ilk harfini açar'),
  kelime('Kelime', Icons.auto_fix_high, 60, 'Bir kelimeyi tamamen açar');

  const Joker(this.label, this.icon, this.cost, this.info);
  final String label;
  final IconData icon;
  final int cost;
  final String info;
}
