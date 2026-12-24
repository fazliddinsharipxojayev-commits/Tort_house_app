-- Buyurtma holatlari: yangi, tayyor (olib ketish uchun) va bekor qilingan.
-- Yangi enum qiymatlari shu tranzaksiyada ishlatilmasligi uchun alohida faylda.
alter type public.order_status add value if not exists 'new' before 'accepted';
alter type public.order_status add value if not exists 'ready' after 'preparing';
alter type public.order_status add value if not exists 'cancelled' after 'delivered';
