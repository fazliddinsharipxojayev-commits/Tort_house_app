# Tort House admin paneli

Ilovadagi buyurtmalar, mahsulotlar, filiallar, aksiyalar, bannerlar va sozlamalar shu yerdan boshqariladi. Panel Railway'dagi Tort House API orqali PostgreSQL bazasiga ulanadi; ilova ham shu API'dan ma'lumot oladi.

## Ochish

`NEXT_PUBLIC_API_URL` qiymatini Railway API manziliga sozlang (lokal sinovda `http://localhost:8080`), keyin `npm install` va `npm run dev` ni bajaring. Panel `http://localhost:3000/banners/` manzilida ochiladi. Login Railway'dagi `ADMIN_LOGIN`; dastlabki parol Railway'dagi `ADMIN_PASSWORD`. Keyin parolni «Sozlamalar» bo'limida almashtiring.

Fayldan ochilganda filialning kartadagi joyi Google Maps'dan ko'chirib yoziladi. Kartada bosib tanlash uchun panelni internetga qo'ying.

## Render'ga joylash

Monorepo ildizidagi `render.yaml` Render uchun konfiguratsiyani beradi. Render service variables qismida `NEXT_PUBLIC_API_URL` ni Railway API manziliga qo'ying. Railway API'da `CORS_ORIGINS` ga Render domenini kiriting.

## Kodni o'zgartirgandan keyin

```powershell
npm install
npm run dev
```

`npm run dev` panelni `http://localhost:3000` da ko'rsatadi.

## Bo'limlar

- **Buyurtmalar**: yangi buyurtma sahifani yangilamasdan darhol chiqadi va oynadan javob berilguncha baland signal chalinadi. Panel ochiq turishi kerak. Tayyor bo'lgan, kuryerga berilgan yoki topshirilgan buyurtma faqat parol bilan bekor qilinadi, parolni baza tekshiradi (`private.panel_pins` jadvali).
- **Clopos**: har filialning Clopos kaliti, bog'langan mahsulotlar va oxirgi yangilanish vaqti. Clopos kalitlari Railway API'da shifrlanib saqlanadi.
- **Mahsulotlar**: har bir mahsulot qaysi filialda borligi, o'sha filialdagi narxi, rasmi va tartibi.
- **Filiallar**: telefon, ish vaqti, xaritadagi joyi. «Yetkazish narxlari» tugmasida har filialning joylari va har joyning narxi yoziladi. Ro'yxat bo'sh filialda «Sozlamalar»dagi bitta narx ishlaydi.
- **Kategoriyalar, Bannerlar, Aksiyalar, Sozlamalar**: ilovadagi matn, rasm va shartlar.

## Clopos

Narx va qoldiq Clopos'dan olinadi. Ulanish faqat o'qiydi: Clopos'ga kirish, kategoriya, mahsulot va stop-list so'rovlaridan boshqa hech narsa yubormaydi.

- Qoldiq har 2 daqiqada, mahsulot va narxlar har 30 daqiqada yangilanadi; «Hozir yangilash» tugmasi ham bor. Hosting xizmati uxlayotganda jadval bo'yicha yangilash bajarilmaydi.
- Kalit Railway API'da `CLOPOS_ENCRYPTION_KEY` orqali shifrlanadi. Uni kodga yoki faylga yozmang.

## Admin hisob

Boshlang'ich hisob Railway'dagi `ADMIN_LOGIN` va `ADMIN_PASSWORD` orqali yaratiladi. Paneldagi «Sozlamalar» bo'limida parolni almashtirish mumkin. Maxfiy qiymatlarni brauzer kodiga yoki repozitoriyga yozmang.

## Tekshirish

```powershell
npm run lint
npm run build
```
