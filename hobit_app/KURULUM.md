# hobit – Kurulum Rehberi (Windows + Android)

Bu rehber, zip'teki kodu çalışan bir uygulamaya dönüştürmek için gereken
adımları sırasıyla anlatır. Komutların hepsi **VS Code terminalinde (PowerShell)**
çalıştırılır.

---

## 1. Flutter projesini oluştur

```powershell
cd C:\Users\DUYGU\Documents
flutter create --org com.hobit --platforms android,ios hobit
cd hobit
code .
```

> Proje adı mutlaka **hobit** olmalı (testler `package:hobit/...` ile import ediyor).

## 2. Zip'teki dosyaları projeye kopyala

Zip'i aç ve içindekileri `C:\Users\DUYGU\Documents\hobit` klasörünün **üzerine**
kopyala ("Dosyaları değiştir" de):

| Zip'teki | Projede |
|---|---|
| `lib/` (tüm klasör) | `hobit/lib/` – eski `main.dart` silinip yenisi gelir |
| `test/widget_test.dart` | `hobit/test/widget_test.dart` |
| `android/app/src/main/AndroidManifest.xml` | aynı yol |
| `firestore.rules`, `README.md`, `KURULUM.md` | proje kök klasörü |

## 3. Paketleri ekle

```powershell
flutter pub add provider sqflite path firebase_core firebase_auth cloud_firestore timezone google_fonts
flutter pub add 'flutter_local_notifications:^21.0.0'
```

## 4. Android ayarı (`android/app/build.gradle.kts`)

Bu dosyayı aç ve aşağıdaki 3 değişikliği yap:

```kotlin
android {
    // ...
    compileOptions {
        isCoreLibraryDesugaringEnabled = true        // <-- EKLE
        sourceCompatibility = JavaVersion.VERSION_17  // 11 yazıyorsa 17 yap
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString() // 11 yazıyorsa 17 yap
    }

    defaultConfig {
        // ...
        minSdk = 24                                   // flutter.minSdkVersion yerine 24 yaz
        // ...
    }
}

// Dosyanın EN ALTINA ekle (zaten bir dependencies bloğu varsa içine yaz):
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

> `kotlinOptions` yerine `kotlin { compilerOptions { ... } }` görüyorsan
> oradaki `jvmTarget` değerini `JvmTarget.JVM_17` yap.

## 5. Firebase projesini aç (tarayıcıda)

1. <https://console.firebase.google.com> → **Add project** → adı `hobit`
   (Google Analytics kapalı olabilir).
2. **Build → Authentication → Get started → Sign-in method**
   - **Email/Password** → Enable → Save
   - **Google** → Enable → "Project support email" seç → Save
3. **Build → Firestore Database → Create database**
   - Location: `eur3 (europe-west)` → **Start in production mode**
4. Firestore'da **Rules** sekmesi → içeriği sil, `firestore.rules`
   dosyasındakini yapıştır → **Publish**.

## 6. Flutter'ı Firebase'e bağla (FlutterFire CLI)

1. <https://nodejs.org> adresinden **Node.js LTS** kur (kurulumdan sonra VS Code'u kapatıp aç).
2. Terminalde:

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<FIREBASE-PROJE-ID> --platforms=android,ios
```

- `<FIREBASE-PROJE-ID>`: Firebase konsolunda proje adının altında yazan id (ör. `hobit-1a2b3`).
- `flutterfire` komutu bulunamazsa şunu kullan:
  `dart pub global run flutterfire_cli:flutterfire configure --project=<ID> --platforms=android,ios`

Bu komut `lib/firebase_options.dart` ve `android/app/google-services.json`
dosyalarını oluşturur. `main.dart` bu dosyayı kullanır; **bu adım bitmeden
proje derlenmez**.

## 7. Google ile giriş için SHA-1 ekle

```powershell
cd android
.\gradlew signingReport
cd ..
```

Çıktıda `Variant: debug` altındaki **SHA1** satırını kopyala →
Firebase konsolu → ⚙️ **Project settings → Your apps → Android uygulaması →
Add fingerprint** → yapıştır → Save. Sonra `flutterfire configure` komutunu
bir kez daha çalıştır.

## 8. Çalıştır

Telefonu USB ile bağla (Geliştirici seçenekleri → USB hata ayıklama açık) veya
Android emülatörünü aç:

```powershell
flutter run
```

## 9. Test ve analiz

```powershell
flutter analyze
flutter test
```

## 10. APK al (teslim için)

```powershell
flutter build apk --release
```

APK: `build\app\outputs\flutter-apk\app-release.apk`

---

## Demo kontrol listesi (hocanın istediği "offline/online")

1. Kayıt ol / giriş yap (email veya Google).
2. **Add habit** → Adım 1: ad + başlangıç tarihi → Adım 2: günler + hatırlatma saati → Save.
3. Home'da alışkanlığı işaretle; Calendar ve Progress ekranlarının güncellendiğini göster.
4. **Uçak modunu aç** → yeni alışkanlık ekle ve işaretle (uygulama çalışmaya devam eder,
   Home'da "You are offline…" uyarısı çıkar).
5. **Uçak modunu kapat** → Settings → **Sync now** → Firebase konsolunda
   `users/{uid}/habits` ve `completions` altında verinin geldiğini göster.
6. Settings → **Send a test notification** ile bildirimi göster; 1-2 dakika
   sonrasına hatırlatmalı bir alışkanlık kurup gerçek hatırlatmayı göster.
7. Uzun basma (veya ⋯) → **Edit / Archive**.

## Sık karşılaşılan hatalar

| Hata | Çözüm |
|---|---|
| `Target of URI doesn't exist: 'firebase_options.dart'` | 6. adımı (flutterfire configure) yap. |
| `Dependency ':flutter_local_notifications' requires core library desugaring` | 4. adımdaki desugaring satırlarını ekle. |
| `minSdkVersion 21 cannot be smaller than version 23/24` | `minSdk = 24` yap. |
| Google girişinde `DEVELOPER_ERROR` / hata kodu 10 | SHA-1 eklenmedi (7. adım). |
| Giriş sonrası `PERMISSION_DENIED` | Firestore kurallarını yayınla (5.4) ve Firestore veritabanının oluşturulduğundan emin ol. |
| Bildirim gelmiyor | Telefonda uygulama bildirim izni açık mı? Settings → Daily reminders açık mı? Pil tasarrufu uygulamayı kısıtlıyor olabilir. |
| Gradle / AGP sürüm hatası | Hata mesajını Claude'a yapıştır. |

## iOS (Rana / Leyla – Mac)

1. Projeyi Mac'e al, `flutter pub get`, ardından aynı Firebase projesiyle
   `flutterfire configure --platforms=ios`.
2. `cd ios && pod install`.
3. Google ile giriş için Xcode'da `Runner → Info → URL Types` kısmına
   `GoogleService-Info.plist` içindeki `REVERSED_CLIENT_ID` değerini ekle.
4. `flutter run` ile iPhone'da test et.
