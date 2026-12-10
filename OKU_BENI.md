# EC Kelime Türet

Çemberdeki harflerin üstünden parmağını kaydırarak kelime türetirsin. Bulduğun kelimeler üstteki kutulara yerleşir; hepsini bulunca bölüm biter.

- Kaydırırken harfler **sarı** yanar; kelime doğruysa **yeşil**, yanlışsa **kırmızı** olur ve titrer.
- **300 bölüm.** Harf sayısı bölüm geçtikçe artar:

| Bölümler | Harf | Bulunacak kelime |
|---|---|---|
| 1–10 | 4 | 3–5 |
| 11–40 | 5 | 4–7 |
| 41–100 | 6 | 5–9 |
| 101–180 | 7 | 6–11 |
| 181–300 | 8 | 7–13 |

300. bölümden sonra bölümler baştan döner.
- **Bonus kelime:** listede olmayan ama sözlükte olan bir kelime bulursan +5 çip.
- **Jokerler:** Karıştır (ücretsiz) · Harf (25 çip) · İlk Harfler (45) · Kelime (60). Çarkıfelekten kazanılan jokerler önce kullanılır.
- Bölüm sonu çip: 10 + harf sayısı × 3. Günlük giriş bonusu ve çarkıfelek var. İlerleme otomatik kaydedilir.

## Reklamlar (AdMob)
- **Banner** her zaman ekranın altında durur (ana ekran ve oyun ekranı).
- **Tam ekran reklam** (bölüm bitince): 30. bölüme kadar 3 bölümde bir (3, 6 … 30), 31–50 arası 2 bölümde bir (32, 34 … 50), 50'den sonra her bölümde. Ayar: `lib/game_screen.dart` → `showAdAfter`. Başlangıç paketi alan görmez.
- Şu an **Google test reklamları** gösteriliyor. Yayından önce reklam kimliklerini `lib/ads.dart`, AdMob uygulama kimliklerini `tools/platform_ayarla.py` içine yaz.

## APK (Android)
Her derlemede iki APK çıkar: **EC-Kelime-Turet.apk** (normal) ve **EC-Kelime-Turet-TEST.apk** (deneme: sınırsız çip, bedava joker, oyunda *Atla*, ana ekranda *Bölüme git*). Test sürümünü mağazaya yükleme.
Her GitHub yüklemesinde APK otomatik derlenir: **Releases** sayfasından indir. Aynı derlemede iPhone/iPad sürümünün de hatasız derlendiği kontrol edilir.

## Mac'te iPhone / iPad
1. Xcode'u kur, sonra Terminal: `brew install --cask flutter && brew install cocoapods`
2. Proje klasöründe: `bash kurulum.sh`
3. `open ios/Runner.xcworkspace` → Signing'de Apple hesabını seç → **Product › Archive** → App Store Connect'e yükle.

## Mağaza ürünleri (Play Console ve App Store Connect'te aynı kimliklerle aç)
| Kimlik | Tür | İçerik |
|---|---|---|
| `baslangic_paketi` | Tek seferlik | 1500 çip + tam ekran reklamlar kalkar |
| `cip_250` | Tüketilebilir | 250 çip |
| `cip_700` | Tüketilebilir | 700 çip |
| `cip_1500` | Tüketilebilir | 1500 çip |
| `cip_4000` | Tüketilebilir | 4000 çip |

## Bölümleri yeniden üretmek
`lib/levels.dart`, `tools/bolum_uret.py` ile üretildi. Kaynaklar (ikisi de CC BY-SA):
Vikisözlük kelime listesi (github.com/mertemin/turkish-word-list) ve OpenSubtitles sıklık listesi (github.com/hermitdave/FrequencyWords).
Bulunacak kelimeler en sık kullanılan kelimelerden seçilir; bonus kelimeler bütün sözlükten gelir.
Oyunda çıkmasını istemediğin bir kelimeyi `tools/kara_liste.txt` içine BÜYÜK harfle ekleyip:

```
python3 tools/bolum_uret.py words.txt tr_50k.txt tools/kara_liste.txt lib/levels.dart
```

## Dosyalar
- `lib/game_screen.dart` – oyun ekranı, jokerler, bölüm sonu, reklam
- `lib/letter_wheel.dart` – harf çemberi ve kaydırma
- `lib/level.dart`, `lib/levels.dart` – 300 bölümün verisi
- `lib/home_screen.dart` – ana ekran · `lib/shop_screen.dart`, `lib/store.dart` – mağaza · `lib/daily_bonus.dart` – günlük bonus ve çark
