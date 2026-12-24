-- Boshlang‘ich ma’lumotlar. Qayta ishga tushirilsa, admin panelda o‘zgartirilgan
-- yozuvlarga tegmaydi (faqat yo‘qlarini qo‘shadi).

-- Koordinatalar taxminiy (shahar markazi yoki ko‘cha bo‘yicha). Aniq nuqtani
-- admin paneldagi «Filiallar» bo‘limida kartadan belgilang.
insert into public.branches (
  id, name, address, phone, map_url, latitude, longitude, opens_at, closes_at, sort_order
) values
  ('chortoq', 'Chortoq', 'Ishonch ko‘chasi, 16', '+998998455651',
   'https://maps.app.goo.gl/NsK8ekWAH299V2R39', 41.0727779, 71.8115019, '08:00', '00:00', 0),
  ('uychi', 'Uychi', 'Mustaqillik shoh ko‘chasi', '+998948880409',
   'https://maps.app.goo.gl/cdfDrQ19kTt7cZpV7', 41.0288140, 71.8495000, '08:00', '00:00', 1),
  ('yangiqorgon', 'Yangiqo‘rg‘on', 'Dehqon bozori yonida', '+998933256454',
   'https://maps.app.goo.gl/8Pniqq58dNEKRCySA', 41.1883775, 71.7277545, '08:00', '00:00', 2),
  ('uchqorgon', 'Uchqo‘rg‘on', 'Uchqo‘rg‘on markazi', '+998500955405',
   'https://maps.app.goo.gl/gK5ZBj7h4kp8rFJG6', 41.1145600, 72.0776281, '08:00', '00:00', 3)
on conflict (id) do nothing;

-- Mahsulotlar mavjud qoldiqdan sotiladi; rasmiylashtirish eng yaqin vaqtni ko'rsatadi.
insert into public.categories (id, name, image_key, lead_days, sort_order) values
  ('tort', 'Tortlar', 'product_heart_cake', 0, 0),
  ('pir', 'Pirojniylar', 'product_tart', 0, 1),
  ('sh', 'Shirinliklar', 'product_cheesecake', 0, 2),
  ('pish', 'Pishiriqlar', 'product_pastry', 0, 3),
  ('non', 'Non', 'product_bread', 0, 4),
  ('ich', 'Kofe va ichimliklar', 'product_coffee', 0, 5)
on conflict (id) do nothing;

insert into public.products (
  id, category_id, name, price, image_url, description, tag, ingredients, allergens, sort_order
) values
  ('p1', 'tort', 'Yurakli tort "Mehr"', 189000, 'assets/images/product_heart_cake.jpg',
   'Vanilli biskvit, qaymoqli krem va qizil lenta bezagi. 1 kg, 8 porsiya.',
   'Bestseller', 'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 0),
  ('p2', 'sh', 'Cheesecake "Nyu-York"', 34000, 'assets/images/product_cheesecake.jpg',
   'Klassik tvorogli cheesecake, qumli asos.', 'Yangi',
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 1),
  ('p3', 'pir', 'Qulupnayli tartaletka', 18000, 'assets/images/product_tart.jpg',
   'Qumli xamir, vanil krem, yangi qulupnay.', 'Ommabop',
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 2),
  ('p4', 'pish', 'Qatlamali pishiriq', 16000, 'assets/images/product_pastry.jpg',
   'Sariyog‘li qatlamali xamir, issiq holda.', null,
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 3),
  ('p5', 'ich', 'Kapuchino', 22000, 'assets/images/product_coffee.jpg',
   'Ikki espresso, ipakdek sut ko‘pigi.', null,
   'espresso, sut', 'sut', 4),
  ('p6', 'pir', 'Pirojniy "Medovik"', 29000, 'assets/images/product_cheesecake.jpg',
   'Asalli qatlamli biskvit, smetanali krem.', 'Ommabop',
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 5),
  ('p7', 'tort', 'Tort "Napoleon"', 165000, 'assets/images/product_heart_cake.jpg',
   'Qatlamli xamir va nozik vanil krem.', null,
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 6),
  ('p8', 'non', 'Qo‘lda tayyorlangan non', 14000, 'assets/images/product_bread.jpg',
   'Hamirturushli, qarsildoq po‘stloq.', null,
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 7),
  ('p9', 'sh', 'Mini tartaletka', 9500, 'assets/images/product_tart.jpg',
   'Shokoladli savat, rezavorlar.', null,
   'un, sariyog‘, tuxum, qaymoq, shakar', 'gluten, sut', 8),
  ('p10', 'ich', 'Latte', 24000, 'assets/images/product_coffee.jpg',
   'Yumshoq sutli kofe.', null,
   'espresso, sut', 'sut', 9),
  ('p11', 'ich', 'Americano', 18000, 'assets/images/product_coffee.jpg',
   'Klassik espresso va issiq suv.', null,
   'espresso, suv', '', 10),
  ('p12', 'ich', 'Flat white', 25000, 'assets/images/product_coffee.jpg',
   'Kuchli espresso va baxmal sut.', null,
   'espresso, sut', 'sut', 11),
  ('p13', 'ich', 'Issiq shokolad', 26000, 'assets/images/product_coffee.jpg',
   'Quyuq belgiya shokoladi.', null,
   'belgiya shokoladi, sut', 'sut', 12)
on conflict (id) do nothing;

-- Har filialda faqat o‘zida bor mahsulotlar ko‘rinadi. Bu namunaviy taqsimot:
-- haqiqiysini admin paneldagi «Mahsulotlar» bo‘limida belgilang.
insert into public.product_branch_availability (product_id, branch_id, in_stock)
select p.id, b.id,
  case b.id
    when 'chortoq' then true
    when 'uychi' then p.id not in ('p7', 'p12', 'p13')
    when 'yangiqorgon' then p.id not in ('p2', 'p9', 'p11', 'p12')
    when 'uchqorgon' then p.id in ('p1', 'p3', 'p4', 'p6', 'p7', 'p8', 'p5')
    else true
  end
from public.products p cross join public.branches b
on conflict (product_id, branch_id) do nothing;

insert into public.banners (id, image_url, title, focus_y, sort_order, active) values
  ('00000000-0000-4000-8000-000000000001', 'assets/images/banner_1.jpg', 'Yangi yil shukuhiga mos tortlar', 0.24, 0, true),
  ('00000000-0000-4000-8000-000000000002', 'assets/images/banner_2.jpg', 'Yangicha uslubdagi shirinliklar', 0.16, 1, true),
  ('00000000-0000-4000-8000-000000000003', 'assets/images/banner_3.jpg', 'Har tishlamda bayram sehri', -0.04, 2, true),
  ('00000000-0000-4000-8000-000000000004', 'assets/images/banner_4.jpg', 'Sovg‘a qilishga arziydigan lazzat', -0.10, 3, true)
on conflict (id) do nothing;

insert into public.promos (
  id, title, subtitle, code, style, cta_label, cta_action, discount_percent, first_order_only, sort_order, active
) values
  ('00000000-0000-4000-8000-000000000011', 'Birinchi buyurtmaga −15%', 'Promokod: TORT15', 'TORT15', 'burgundy', 'Nusxalash', 'copy_code', 15, true, 0, true),
  ('00000000-0000-4000-8000-000000000012', 'Do‘stingizni taklif qiling', 'Ikkalangizga ham 20 000 so‘m sovg‘a', null, 'gold', 'Taklif qilish', 'invite', 0, false, 1, true),
  ('00000000-0000-4000-8000-000000000013', 'Kofe + desert kombo', 'Istalgan desert va kofe — 39 000 so‘m', null, 'sand', 'Ko‘rish', 'open_coffee', 0, false, 2, true)
on conflict (id) do nothing;

insert into public.settings (key, value) values
  ('delivery_fee', to_jsonb(15000)),
  ('delivery_radius_km', to_jsonb(0)),
  ('orders_enabled', to_jsonb(true)),
  ('bonus_percent', to_jsonb(3)),
  ('telegram_username', to_jsonb('tort_house_chartak'::text)),
  ('complaints_username', to_jsonb('taklif_shikoyatlarbot'::text)),
  ('instagram_username', to_jsonb('tort_house_uz'::text)),
  ('custom_cake_note', to_jsonb('Zakaz tortlar 24 soatdan keyin tayyor bo‘ladi'::text)),
  ('map_tile_url', to_jsonb('https://tile.openstreetmap.org/{z}/{x}/{y}.png'::text)),
  ('map_attribution', to_jsonb('© OpenStreetMap'::text))
on conflict (key) do nothing;

-- Chortoq: joyiga qarab yetkazib berish narxi. Admin paneldan o‘zgartirilgan bo‘lsa, tegilmaydi.
update public.branches set delivery_zones = '[
  {"id": "chortoq-chortoq-sentri", "name": "Chortoq sentri", "fee": 15000},
  {"id": "chortoq-baqatoshi", "name": "Baqatoshi", "fee": 15000},
  {"id": "chortoq-baynal", "name": "Baynal", "fee": 15000},
  {"id": "chortoq-oqtikan", "name": "Oqtikan", "fee": 15000},
  {"id": "chortoq-toshloq", "name": "Toshloq", "fee": 15000},
  {"id": "chortoq-muchum", "name": "Muchum", "fee": 15000},
  {"id": "chortoq-oktyabr", "name": "Oktyabr", "fee": 15000},
  {"id": "chortoq-kolobod", "name": "Kolobod", "fee": 15000},
  {"id": "chortoq-ijmaj", "name": "Ijmaj", "fee": 15000},
  {"id": "chortoq-orikzor", "name": "O‘rikzor", "fee": 15000},
  {"id": "chortoq-qirgiz-mahalla", "name": "Qirg‘iz mahalla", "fee": 15000},
  {"id": "chortoq-most-pasti", "name": "Most pasti", "fee": 15000},
  {"id": "chortoq-lelen-kocha", "name": "Lelen ko‘cha", "fee": 15000},
  {"id": "chortoq-beshkapa", "name": "Beshkapa", "fee": 15000},
  {"id": "chortoq-sport-kollej", "name": "Sport kollej", "fee": 15000},
  {"id": "chortoq-7-maktab", "name": "7-maktab", "fee": 30000},
  {"id": "chortoq-koroskon", "name": "Koroskon", "fee": 30000},
  {"id": "chortoq-keskanyor", "name": "Keskanyor", "fee": 30000},
  {"id": "chortoq-chortoq-sovxoz", "name": "Chortoq sovxoz", "fee": 30000},
  {"id": "chortoq-gulshan", "name": "Gulshan", "fee": 30000},
  {"id": "chortoq-koshan", "name": "Koshan", "fee": 30000},
  {"id": "chortoq-detskiy-sanatoriya", "name": "Detskiy sanatoriya", "fee": 30000},
  {"id": "chortoq-katta-sanatoriya", "name": "Katta sanatoriya", "fee": 30000},
  {"id": "chortoq-oq-yol", "name": "Oq yo‘l", "fee": 30000},
  {"id": "chortoq-laskidon", "name": "Laskidon", "fee": 30000},
  {"id": "chortoq-past-qorabog", "name": "Past Qorabog‘", "fee": 30000},
  {"id": "chortoq-bolon", "name": "Bolon", "fee": 30000},
  {"id": "chortoq-shula", "name": "Shula", "fee": 30000},
  {"id": "chortoq-guldurov", "name": "Guldurov", "fee": 50000},
  {"id": "chortoq-yuqori-qorabog", "name": "Yuqori Qorabog‘", "fee": 50000},
  {"id": "chortoq-fargona-sovxoz", "name": "Farg‘ona sovxoz", "fee": 50000}
]'::jsonb
where id = 'chortoq' and delivery_zones = '[]'::jsonb;
