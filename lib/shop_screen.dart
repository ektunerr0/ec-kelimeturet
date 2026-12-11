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
                      RoundButton(
                        icon: Icons.arrow_back_rounded,
                        size: 42,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text('MAĞAZA', style: display(26, color: AppColors.goldLight))),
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
        Text('ÇİP PAKETLERİ', style: display(17, color: Colors.white70)),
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
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE07A), Color(0xFFFFB627), Color(0xFFE59200)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFF1B8), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFA35F00), offset: Offset(0, 6)),
          BoxShadow(color: Colors.black45, blurRadius: 14, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StarIcon(size: 22),
              SizedBox(width: 6),
              Text('BAŞLANGIÇ PAKETİ',
                  style: TextStyle(color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w800)),
              SizedBox(width: 6),
              StarIcon(size: 22),
            ],
          ),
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
          CandyButton.label(
            _price(ProductIds.starter),
            width: 200,
            color: CandyColor.plum,
            onTap: appStore.busy ? null : () => appStore.buy(ProductIds.starter),
          ),
        ],
      ),
    );
  }

  Widget _packTile(String id) {
    final amount = ProductIds.chipAmounts[id]!;
    final best = id == ProductIds.popular;
    final value = id == ProductIds.bestValue;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: shopRowDecoration(border: best ? AppColors.gold : null),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 40,
            child: Stack(
              children: [
                for (var k = 0; k < ProductIds.chipPacks.indexOf(id).clamp(0, 2) + 1; k++)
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
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                if (value)
                  const Text('En avantajlı',
                      style: TextStyle(color: AppColors.goldLight, fontSize: 12, fontWeight: FontWeight.w700)),
                if (best)
                  const Text('En popüler',
                      style: TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          CandyButton.label(
            _price(id),
            width: 92,
            height: 42,
            fontSize: 16,
            onTap: appStore.busy ? null : () => appStore.buy(id),
          ),
        ],
      ),
    );
  }
}
