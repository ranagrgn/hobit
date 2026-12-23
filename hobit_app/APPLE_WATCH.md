# hobit – Apple Watch kurulumu (Mac + Xcode)

> **Önce final teslimini yükleyin.** Bu çalışma ayrı bir dalda (`apple-watch`)
> yapılır; teslim edilen `main` dalı değişmez.

Saat uygulaması bugünkü alışkanlıkları gösterir; dokununca iPhone'daki hobit'te
o gün işaretlenir. Veri iPhone uygulamasından WatchConnectivity ile gelir.

## 0. Ayrı dal aç

```bash
cd hobit
git pull
git checkout -b apple-watch
```

## 1. Dosyaları kopyala

Zip'teki `hobit_app` klasörünün içeriğini repodaki `hobit_app` klasörüne kopyala:

| Dosya | Ne |
|---|---|
| `lib/services/watch_service.dart` | Flutter ↔ saat köprüsü (yeni) |
| `lib/main.dart` | `WatchService(habits).start();` eklendi |
| `ios/Runner/WatchBridge.swift` | iPhone tarafı WatchConnectivity (yeni) |
| `watch/HobitWatch/*.swift` | Saat uygulamasının 3 dosyası (yeni) |

Ardından `flutter pub get` ve `flutter analyze`.

## 2. iPhone tarafını bağla (Xcode)

1. `hobit_app/ios/Runner.xcworkspace` dosyasını Xcode ile aç (`.xcodeproj` değil).
2. `ios/Runner/WatchBridge.swift` dosyasını Finder'dan Xcode'daki **Runner** klasörüne sürükle →
   "Copy items if needed" kapalı, **Target: Runner** işaretli → Finish.
3. `Runner/AppDelegate.swift` dosyasında şu satırı bul:
   ```swift
   GeneratedPluginRegistrant.register(with: X)
   ```
   (`X`, şablona göre `self` veya `engineBridge.pluginRegistry` olabilir.)
   Hemen altına **aynı argümanla** ekle:
   ```swift
   WatchBridge.register(with: X)
   ```

## 3. Saat uygulamasını ekle (Xcode)

1. **File → New → Target… → watchOS → App** → Next.
2. Product Name: `HobitWatch` · Interface: **SwiftUI** · Language: **Swift** ·
   **"Watch App for Existing iOS App"** seç, iOS App: **Runner** → Finish.
   "Activate scheme?" → **Activate**.
3. Xcode'un oluşturduğu `HobitWatch Watch App` klasöründeki **ContentView.swift** ve
   **HobitWatchApp.swift** dosyalarını sil (Move to Trash).
4. `watch/HobitWatch/` içindeki 3 dosyayı (`HobitWatchApp.swift`, `ContentView.swift`,
   `WatchSessionManager.swift`) bu klasöre sürükle → "Copy items if needed" **açık**,
   **Target: HobitWatch Watch App** işaretli.
5. **Signing & Capabilities**: hem Runner hem HobitWatch Watch App için aynı Team'i seç.

## 4. Çalıştır

**Simülatör:** Xcode'da şemayı **HobitWatch Watch App** yap, cihaz olarak eşli bir
iPhone + Apple Watch simülatörü seç → ▶. Sonra aynı iPhone simülatöründe
`flutter run` ile hobit'i aç, giriş yap → saat listesi dolmalı.

**Gerçek cihaz:** iPhone'u bağla, Runner şemasıyla ▶ (saat uygulaması eşli saate
otomatik yüklenir; yoksa iPhone'daki Watch uygulamasından yükle).

## Sık hatalar

| Hata | Çözüm |
|---|---|
| `Cycle inside Runner; building could produce unreliable results` | Runner → **Build Phases** → **Embed Watch Content** satırını sürükleyip **Run Script / Thin Binary**'nin **üstüne** taşı. |
| Saat "Open hobit on your iPhone" diyor | iPhone'da hobit açık ve giriş yapılmış olmalı; bir alışkanlığı işaretleyip kaldır (liste yeniden gönderilir). |
| `Cannot find 'WatchBridge' in scope` | WatchBridge.swift Runner hedefine eklenmemiş (adım 2.2). |
| Signing hatası | Her iki hedefte aynı Team; bundle id'ler `com.hobit.hobit` ve `com.hobit.hobit.watchkitapp`. |

Android'de ve saat kurulmamış iPhone'da `WatchService` hiçbir şey yapmaz;
uygulama eskisi gibi çalışır.
