# Tekshiruv natijalari (2026-12-24)

## Supabase o'rnini bosuvchi backend holati

- Yangi API/PostgreSQL uchun 10 ta test o'tdi: katalog, buyurtma shartlari va zaxirasi, Clopos API orqali menyu/qoldiq sinxronlash, buzilgan bo'sh javoblarda eski ma'lumotni saqlash, parol va tokenlar.
- Admin panel: `npm run lint`, `npm run build` va `npx tsc --noEmit` o'tdi.
- Flutter tekshiruvi bu muhitda qayta bajarilmadi: `flutter` CLI topilmadi. Backend manziliga o'tkazilgan mobil kod oldingi tekshiruvlarda tahlil va testdan o'tgan.
- Railway/Render'ga hali joylashtirilmagan; yangi PostgreSQL bazasiga eski ma'lumotlar ko'chirilmagan va Clopos kalitlari qayta kiritilmagan.
- `dist` dagi APK eski Supabase backendidan foydalanadi. Yangi API URL berilib deploy qilinmaguncha yangi backendga ulanadigan APK yo'q.

## O'tgan tekshiruvlar

- Joriy mobil versiya: `flutter analyze` toza, to'liq `flutter test` dagi 81 ta test o'tdi.
- Buyurtma vaqti: bugun birinchi, har bir vaqt kamida 2 soat keyin; olib ketishda aniq ikki soatlik variant ham bor.
- Maxsus tort: yangi tort kategoriyalari mavjud katalogdan ko'rsatiladi, eng yaqin tayyor vaqt 24 soatdan oldin bo'lmaydi.
- Baza qoidalari: 45 ta oldingi tekshiruv o'tdi (narx, filialda borligi, ish vaqti, yetkazish masofasi, promokod, takroriy buyurtma, begona odam ko'ra olmasligi). Yangi server qoidalari `202612240001_two_hour_order_window.sql` migratsiyasida; ishlab turgan Supabase bazasiga hali qo'llanmagan.
- Admin panel: `tsc`, `eslint` va `next build` xatosiz. Buyurtmalar, mahsulotlar, filiallar, kategoriyalar, bannerlar, aksiyalar, sozlamalar va parol almashtirish brauzerda, kompyuter va telefon o'lchamida sinaldi.
- Ilova brauzerda boshidan oxirigacha sinaldi: filial, savat, kartadan manzil, buyurtma, holatni kuzatish, internet uzilishi, Telegram matni.
- APK: `uz.torthouse.app`, joriy versiya 1.3.4, Android 7.0 va undan yangi.
- Yangi buyurtma signali: buyurtma sahifani yangilamasdan 0,2 soniyada chiqdi, jonli aloqa uzilganda 4,3 soniyada; internet uzilganda ogohlantirish chiqadi.
- Joyiga qarab yetkazish narxi: ilovada joy tanlash, narxning savat va buyurtmaga tushishi, panelda tahrirlash (17 ta tekshiruv) sinaldi.
- Tayyor yoki topshirilgan buyurtmani parol bilan bekor qilish: panel va bazaning o'zida 24 ta tekshiruv o'tdi.
- Animatsiyalar: savatga uchish, rasmning sahifaga kattalashishi, buyurtma tabrigi, bannerdagi qor (10-dekabrdan 14-yanvargacha). Telefonda animatsiya o'chirilgan bo'lsa, ilova ham o'ynatmaydi.
- Kirish animatsiyasi: logotip, markazdan ochiladigan yozuv, yoziladigan shior, markaziy doira va 5 soniyalik yuklash chegarasi widget-testlarda tekshirildi; 360×640 va 430×932 o'lchamlarda doira burchaklarni yopishi tekshirildi.
- 2026-12-24 yangilanishi: bosh sahifadagi uch xizmat kartasi `TILES_SPEC.md` geometriyasi va asl PNG rasmlari bo'yicha joylandi; kartalar 360 dp ekran o'lchamida tekshirildi. Mahsulot kartalari, ichimlik tavsiyalari, menyu/savat/aksiya/profil tarkibi, manzil koordinatalari va yangi launcher icon ham tekshirildi; `flutter analyze` va 78 ta test o'tdi.
- 2026-12-24 yangilanishi: pastki menyu ikonkalari bosilganda o'lchamini saqlaydi; rasmiylashtirishdagi usul tanlovi slayd animatsiyasi bilan ishlaydi, to'lov vaqti va izoh maydonlari yangilandi. Tort buyurtmasi sahifasiga katalog kategoriyalari qo'shildi.
- Yangi 1.3.4 APK'lar release kaliti bilan yig'ildi; universal, ARM64, ARMv7 va x86-64 imzolari tekshirildi. ARM64: version code 5005, min SDK 24.
- Native kirish ekrani: Android/iOS resurslari burgundy rangga yangilandi; Android 12 belgisi shaffof, Android APK imzosi tekshirildi. Haqiqiy telefonda sovuq ishga tushirishni ko'z bilan solishtirish hali bajarilmadi.
- Clopos haqiqiy kalitlar bilan: to'rttala filialdan narx va mahsulotlar keldi, har 30 soniyada yangilanyapti. Clopos'dan faqat o'qiladi.
- Clopos ulanishi sinov serverida: 82 ta baza va aloqa tekshiruvi, admin paneldagi bo'lim uchun 21 ta tekshiruv o'tdi.
- Admin panel bitta fayl holida diskdan ochib sinaldi: kirish, hamma bo'limlar, rasm bilan mahsulot saqlash, chiqish.
- Internetdagi haqiqiy baza bilan: ilovadan berilgan buyurtma admin panelda chiqdi, qabul qilingani ilovada ko'rindi, filial belgisi, mahsulot qo'shish va rasm yuklash ishladi. Sinov ma'lumotlari o'chirilgan.

## Fayllar (`dist` papkasida)

- `Tort_House-1.3.4-arm64-v8a.apk`: Android 11 va boshqa zamonaviy Android telefonlar uchun.
- `Tort_House-1.3.4.apk`: qo'llab-quvvatlanadigan arxitekturalarni o'z ichiga olgan universal APK.
- `Tort_House-1.3.3-arm64-v8a.apk`: oldingi ARM64 reliz.
- `Tort_House-1.3.3-armeabi-v7a.apk`: eski, 32 bitli telefonlar uchun.
- `Tort_House-1.3.3.apk`: barcha qo'llab-quvvatlanadigan arxitekturalarni o'z ichiga olgan universal APK.
- `Tort_House-x86_64.apk`: Android emulyatorlari va x86-64 qurilmalar uchun.
- `Tort_House.apk` ildiz papkada — yangilangan universal APK nusxasi.
- `Tort_House_admin.html`: admin panel, ikki marta bosib ochiladi.
- `admin-panel.zip`: ichidagi papkani hostingga tashlash uchun tayyor admin panel.

## Hali tekshirilmagani

- Clopos'dagi qoldiq soni: 22-dekabr kechqurun Clopos hamma filial uchun bo'sh qoldiq ro'yxati berdi, shuning uchun sonlar bilan haqiqiy sinov hali o'tkazilmagan.
- Haqiqiy Android telefonda o'rnatish va ishlatish.
- iPhone versiyasi: yig'ish uchun macOS kerak.

## Imzo

1.1.1 dan boshlab APK doimiy kalit bilan imzolanadi, keyingi versiyalar ustidan o'rnatiladi. Undan oldingi versiya telefonda bo'lsa, bir marta o'chirish kerak, chunki uning imzosi boshqa. Kalit `mobile\android\app\tort-house.jks` va `mobile\android\key.properties` fayllarida: ularning nusxasini saqlang va hech kimga bermang.
