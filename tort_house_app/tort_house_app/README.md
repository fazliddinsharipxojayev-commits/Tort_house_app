# Tort House ilovasi

| Papka | Nima |
| --- | --- |
| [`mobile`](./mobile) | Mijozlar ilovasi (Flutter, Android va iOS) |
| [`admin_panel`](./admin_panel) | Admin paneli (brauzerda ochiladi) |
| [`backend`](./backend) | Tort House API va PostgreSQL sxemasi |
| `dist` | Tayyor fayllar: APK va internetga qo'yiladigan admin panel |

Ilova va admin panel yangi Tort House API/PostgreSQL backendiga mo'ljallangan. [Render Blueprint](../../render.yaml) API, admin panel va ma'lumotlar bazasini bitta Render Blueprint orqali joylaydi. `Tort_house_app` nomli alohida web xizmati mijozlar uchun vitrinalik sahifani ko'rsatadi; u admin panel emas. Blueprint xizmatlari hali alohida yaratilmagan va eski ma'lumotlar ko'chirilmagan; Clopos va katalogni Render'da qo'lda sozlash kerak. Hozirgi tarqatilgan APK yangi backendga ulanmaydi; API manzili bilan qayta yig'ish kerak.

`admin_panel/supabase` ichidagi migratsiyalar oldingi backend tarixi sifatida saqlangan, yangi hostingni sozlash uchun ishlatilmaydi.

Backendni sozlash va ma'lumot ko'chirish bo'yicha: [`backend/README.md`](./backend/README.md). Tekshiruv natijalari: [`TEST_REPORT.md`](./TEST_REPORT.md).
