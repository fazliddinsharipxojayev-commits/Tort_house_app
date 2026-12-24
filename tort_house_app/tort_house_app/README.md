# Tort House ilovasi

| Papka | Nima |
| --- | --- |
| [`mobile`](./mobile) | Mijozlar ilovasi (Flutter, Android va iOS) |
| [`admin_panel`](./admin_panel) | Admin paneli (brauzerda ochiladi) |
| [`backend`](./backend) | Tort House API va PostgreSQL sxemasi |
| `dist` | Tayyor fayllar: APK va internetga qo'yiladigan admin panel |

Ilova va admin panel yangi Tort House API/PostgreSQL backendiga mo'ljallangan. Backend Railway'da, admin panel Render'da joylashtirilishi uchun `railway.json` va `render.yaml` konfiguratsiyalari tayyor. Hozircha joylashtirilmagan: Railway/Render manzillari, maxfiy sozlamalar va mavjud Supabase ma'lumotlarining ko'chirilishi talab qilinadi. Hozirgi tarqatilgan APK yangi backendga ulanmaydi; API manzili bilan qayta yig'ish kerak.

`admin_panel/supabase` ichidagi migratsiyalar oldingi backend tarixi sifatida saqlangan, yangi hostingni sozlash uchun ishlatilmaydi.

Backendni sozlash va ma'lumot ko'chirish bo'yicha: [`backend/README.md`](./backend/README.md). Tekshiruv natijalari: [`TEST_REPORT.md`](./TEST_REPORT.md).
