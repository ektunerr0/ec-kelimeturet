import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'app.dart';
import 'reward.dart';
import 'store.dart';
import 'theme.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: appStore,
            builder: (context, _) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'MAĞAZA',
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      ChipCounter(chips: appStorage.chips),
                    ],
                  ),
                ),
                if (appStore.message != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(appStore.message!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 15)),
                  ),
                Expanded(child: _body(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (appStore.loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (!appStorage.starterBought) _starterCard(),
        const SizedBox(height: 16),
        const Text(
          'ÇİP PAKETLERİ',
          style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        FreeChipsTile(onEarned: appStore.refresh),
        for (final id in ProductIds.chipPacks) _packTile(id),
        if (!appStore.available)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Mağaza şu an kullanılamıyor. İnternet bağlantını ve Google Play / App Store hesabını kontrol et.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: appStore.restore,
          child: const Text('Satın alımları geri yükle', style: TextStyle(color: Colors.white60)),
        ),
      ],
    );
  }

  String _price(String id) {
    final ProductDetails? p = appStore.products[id];
    return p?.price ?? '—';
  }

  Widget _starterCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFC94A), Color(0xFFE08E00)]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Column(
        children: [
          const Text('⭐ BAŞLANGIÇ PAKETİ ⭐',
              style: TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text('Sadece bir kez! En avantajlı paket',
              style: TextStyle(color: AppColors.ink, fontSize: 13)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ChipIcon(size: 40),
              const SizedBox(width: 8),
              Text('${ProductIds.starterChips}',
                  style: const TextStyle(color: AppColors.ink, fontSize: 34, fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.block, color: AppColors.ink, size: 18),
              SizedBox(width: 6),
              Text('Tam ekran reklamlar kalkar',
                  style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
            ),
            onPressed: appStore.busy ? null : () => appStore.buy(ProductIds.starter),
            child: Text(_price(ProductIds.starter),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _packTile(String id) {
    final amount = ProductIds.chipAmounts[id]!;
    final best = id == ProductIds.chips1500;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: best ? Border.all(color: AppColors.gold, width: 2) : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 40,
            child: Stack(
              children: [
                for (var k = 0; k < (id == ProductIds.chips250 ? 1 : id == ProductIds.chips700 ? 2 : 3); k++)
                  Positioned(left: k * 10.0, top: k * 2.0, child: const ChipIcon(size: 34)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$amount Çip',
                    style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                if (best)
                  const Text('En popüler',
                      style: TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.ink,
            ),
            onPressed: appStore.busy ? null : () => appStore.buy(id),
            child: Text(_price(id), style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}
