# Tort House admin paneli

Ilovadagi buyurtmalar, mahsulotlar, filiallar, aksiyalar, bannerlar va sozlamalar shu yerdan boshqariladi. Panel Render'dagi Tort House API orqali PostgreSQL bazasiga ulanadi; ilova ham shu API'dan ma'lumot oladi.

## Ochish

Lokal sinov uchun `.env.example` faylini `.env.local` ga nusxalab, `NEXT_PUBLIC_API_URL` ni `http://localhost:8080` qiling. Keyin `npm install` va `npm run dev` ni bajaring. Panel `http://localhost:3000/banners/` manzilida ochiladi. Internetdagi panel API URL'ni Render Blueprint orqali oladi.

Fayldan ochilganda filialning kartadagi joyi Google Maps'dan ko'chirib yoziladi. Kartada bosib tanlash uchun panelni internetga qo'ying.

## Render'ga joylash

Monorepo ildizidagi `render.yaml` API, admin panel va PostgreSQL'ni birgalikda joylaydi. Sinov uchun bepul rejada API va panel uxlab qolishi mumkin, bepul PostgreSQL esa 30 kundan keyin tugaydi.

Admin panelni boshqa hostingga joylash ham mumkin. Admin build vaqtida `NEXT_PUBLIC_API_URL` ni Render API'ning ommaviy HTTPS manziliga sozlang. API hostingida `CORS_ORIGINS` ni admin panelning aniq HTTPS origin'iga sozlang (masalan, `https://admin.example.com`, oxirida `/` bo'lmasin). Bu panelni ma'lumotlar bazasiga emas, Tort House API'ga ulaydi.

## Kodni o'zgartirgandan keyin

```powershell
npm install
npm run dev
```

`npm run dev` panelni `http://localhost:3000` da ko'rsatadi.

## Bo'limlar

- **Buyurtmalar**: yangi buyurtma sahifani yangilamasdan darhol chiqadi va oynadan javob berilguncha baland signal chalinadi. Panel ochiq turishi kerak. Tayyor bo'lgan, kuryerga berilgan yoki topshirilgan buyurtma admin bekor qilish PIN'i bilan bekor qilinadi.
- **Clopos**: har filialning Clopos kaliti, bog'langan mahsulotlar va oxirgi yangilanish vaqti. Clopos kalitlari API'da shifrlanib saqlanadi.
- **Mahsulotlar**: har bir mahsulot qaysi filialda borligi, o'sha filialdagi narxi, rasmi va tartibi.
- **Filiallar**: telefon, ish vaqti, xaritadagi joyi. «Yetkazish narxlari» tugmasida har filialning joylari va har joyning narxi yoziladi. Ro'yxat bo'sh filialda «Sozlamalar»dagi bitta narx ishlaydi.
- **Kategoriyalar, Bannerlar, Aksiyalar, Sozlamalar**: ilovadagi matn, rasm va shartlar.

## Clopos

Narx va qoldiq Clopos'dan olinadi. Ulanish faqat o'qiydi: Clopos'ga kirish, kategoriya, mahsulot va stop-list so'rovlaridan boshqa hech narsa yubormaydi.

- Qoldiq har 2 daqiqada, mahsulot va narxlar har 30 daqiqada yangilanadi; «Hozir yangilash» tugmasi ham bor. Hosting xizmati uxlayotganda jadval bo'yicha yangilash bajarilmaydi.
- Kalit API'da `CLOPOS_ENCRYPTION_KEY` orqali shifrlanadi. Uni kodga yoki faylga yozmang.

## Admin hisob

Boshlang'ich hisob Render Blueprint sozlash paytida kiritilgan `ADMIN_LOGIN` va `ADMIN_PASSWORD` orqali yaratiladi. Paneldagi «Sozlamalar» bo'limida parolni almashtirish mumkin. Maxfiy qiymatlarni brauzer kodiga yoki repozitoriyga yozmang.

## Tekshirish

```powershell
npm run lint
npm run build
```
