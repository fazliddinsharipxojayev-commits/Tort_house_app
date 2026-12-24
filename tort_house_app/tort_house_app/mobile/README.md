# Tort House mobil ilovasi

Flutter'da yozilgan, Android va iOS uchun. Android ID: `uz.torthouse.app`, eng past versiya Android 7.0 (API 24) va iOS 13. Ekran faqat tik holatda ishlaydi.

Menyu, filiallar, narxlar, aksiyalar va buyurtmalar Tort House API orqali olinadi; admin panel shu API bilan ishlaydi. APKni yangi backendga ulash uchun `API_BASE_URL` ni Railway API manziliga sozlab yig'ing. `API_BASE_URL` bo'sh bo'lsa, ilova sinov ma'lumotlaridan foydalanadi.

## Ishga tushirish

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

## Ilovaga kirish animatsiyasi

Sovuq ishga tushganda native ekran burgundy rangda turadi, so‘ng logotip va
yozuvlar ko‘rsatiladi; oxirida haqiqiy bosh ekran markazdan kengayuvchi doira
orqali ochiladi. Splash rasmlari `assets/images/splash_*.png` da saqlanadi.
Animatsiyani qisqartirish uchun `MediaQuery.disableAnimations` qo‘llanadi.

Ishlab chiqishda uni o‘tkazib yuborish:

```powershell
flutter run --dart-define=SKIP_SPLASH=true
```

Native launch resurslarini qayta yaratish:

```powershell
dart run flutter_native_splash:create
```

Status-bar ikonkalari ko‘rinib turishi uchun native splash fullscreen emas;
status-bar burgundy rangda, ikonkalari oq bo‘ladi.

## Ilova belgisi

Android adaptive icon uchun xavfsiz chetli rasmlar `assets/icon/` papkasida.
Launcher ikonkasini qayta yaratish:

```powershell
dart run flutter_launcher_icons
```

## APK yig'ish

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://YOUR-RAILWAY-API
```

Tayyor fayl: `build\app\outputs\flutter-apk\app-release.apk`. U `android\app\tort-house.jks` kaliti bilan imzolanadi, paroli `android\key.properties` faylida. Shu ikki faylning nusxasini xavfsiz joyda saqlang va hech kimga bermang: ular yo'qolsa, yangi versiyani eskisining ustidan o'rnatib bo'lmaydi. Fayllar bo'lmasa, APK sinov kaliti bilan imzolanadi.

iOS uchun yig'ish faqat macOS va Xcode'da bo'ladi.

## Kod qayerda

- `lib/core/config.dart`: API manzili.
- `lib/data`: bazadan o'qish, buyurtma yuborish, telefonda saqlash.
- `lib/state`: savat, filial, buyurtma shartlari.
- `lib/features`: ekranlar.
- `lib/widgets`, `lib/core/theme`: umumiy qismlar va ranglar.
- `assets/cakes`, `assets/images`: rasmlar. `python tool\extract_assets.py` asl rasmlarni qayta chiqaradi.

Buyurtma shartlari (narx, filialda borligi, ish vaqti, buyurtmadan kamida 2 soat keyin, yetkazib berish masofasi) API va PostgreSQL'da tekshiriladi.
