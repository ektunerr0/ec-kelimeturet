import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'storage.dart';

/// Mağazadaki ürün kimlikleri. Google Play Console ve App Store Connect'te
/// AYNI kimliklerle ürün oluşturulmalı.
class ProductIds {
  static const starter = 'baslangic_paketi'; // tek seferlik (consumable değil)
  // Fiyat planı (Türkiye, App Store basamakları): açılış fiyatları ~19,99 (en alt basamak) / 79,99 / 149,99 / 299,99 TL.
  // Büyük paketlerde lira başına daha çok çip verilir.
  static const chips200 = 'cip_200';
  static const chips1000 = 'cip_1000';
  static const chips2500 = 'cip_2500';
  static const chips6000 = 'cip_6000';

  static const chipPacks = [chips200, chips1000, chips2500, chips6000];
  static const all = {starter, ...chipPacks};

  static const chipAmounts = {
    chips200: 200,
    chips1000: 1000,
    chips2500: 2500,
    chips6000: 6000,
  };

  /// Etiketler: en çok satılması istenen ve en avantajlı paket.
  static const popular = chips2500;
  static const bestValue = chips6000;

  /// Başlangıç paketi (39,99 TL, tek sefer): 1000 çip + tam ekran reklamlar kalkar.
  static const starterChips = 1000;
}

class StoreService extends ChangeNotifier {
  StoreService(this.storage);
  final GameStorage storage;

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  bool loading = true;
  bool busy = false;
  String? message;
  Map<String, ProductDetails> products = {};

  Future<void> init() async {
    try {
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      available = await _iap.isAvailable();
      if (available) {
        final resp = await _iap.queryProductDetails(ProductIds.all);
        products = {for (final p in resp.productDetails) p.id: p};
      }
    } catch (_) {
      available = false;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> buy(String id) async {
    final p = products[id];
    if (p == null) {
      message = 'Bu ürün şu an mağazada yok';
      notifyListeners();
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    final param = PurchaseParam(productDetails: p);
    try {
      if (id == ProductIds.starter) {
        await _iap.buyNonConsumable(purchaseParam: param);
      } else {
        await _iap.buyConsumable(purchaseParam: param);
      }
    } catch (_) {
      busy = false;
      message = 'Satın alma başlatılamadı';
      notifyListeners();
    }
  }

  /// Çip sayısı mağaza dışında değişince (ödüllü reklam) ekranı yeniler.
  void refresh() => notifyListeners();

  Future<void> restore() async {
    message = 'Satın alımlar geri yükleniyor...';
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } catch (_) {}
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          busy = true;
          message = 'Ödeme bekleniyor...';
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliver(p);
          busy = false;
        case PurchaseStatus.error:
          busy = false;
          message = 'Satın alma tamamlanamadı';
        case PurchaseStatus.canceled:
          busy = false;
          message = null;
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
    notifyListeners();
  }

  Future<void> _deliver(PurchaseDetails p) async {
    if (p.productID == ProductIds.starter) {
      if (storage.starterBought) {
        message = 'Başlangıç paketi zaten hesabında';
        return;
      }
      await storage.setStarterBought();
      await storage.setChips(storage.chips + ProductIds.starterChips);
      message = 'Başlangıç paketi eklendi! +${ProductIds.starterChips} çip';
      return;
    }
    if (p.status == PurchaseStatus.restored) return; // çipler geri yüklenmez
    final amount = ProductIds.chipAmounts[p.productID];
    if (amount == null) return;
    await storage.setChips(storage.chips + amount);
    message = '+$amount çip eklendi!';
  }
}
