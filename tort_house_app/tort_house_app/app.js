(() => {
  "use strict";

  const ASSET = "https://tort-house-mobile-prototype.asadbekibnalijon571.chatgpt.site/assets/";
  const STORE_KEY = "tort-house-mobile-local-v1";
  const products = [
    { id: "cake", name: "Bantli tort", category: "cake", categoryName: "Tortlar", image: "cake.webp", unit: "1 kg", displayUnit: "Bayram torti", price: 185000, description: "Nafis krem bezagi va qizil bantlar. Bayramingiz uchun chiroyli tanlov.", options: [{ label: "1 kg", price: 185000 }, { label: "1,5 kg", price: 270000 }, { label: "2 kg", price: 350000 }] },
    { id: "cheese", name: "Cheesecake", category: "dessert", categoryName: "Desertlar", image: "cheese.webp", unit: "1 bo‘lak", price: 25000, description: "Yumshoq kremli pishloq ta’mi va nozik pechenyeli asos." },
    { id: "tart", name: "Mevali tart", category: "dessert", categoryName: "Desertlar", image: "tart.webp", unit: "1 dona", price: 30000, description: "Yangi mevalar bilan bezatilgan yengil va xushbo‘y desert." },
    { id: "pastry", name: "Kruassan", category: "pastry", categoryName: "Pishiriqlar", image: "pastry.webp", unit: "1 dona", price: 23000, description: "Qat-qat xamirli, yangi pishirilgan oltinrang kruassan." },
    { id: "coffee", name: "Kapuchino", category: "drink", categoryName: "Ichimliklar", image: "coffee.webp", unit: "1 stakan", price: 20000, description: "Mayin sut ko‘pigi bilan tayyorlangan xushbo‘y kapuchino.", hidden: true }
  ];
  const branches = [
    { name: "Chortoq", phone: "+998 99 845 56 51" },
    { name: "Uychi", phone: "+998 94 888 04 09" },
    { name: "Yangiqo‘rg‘on", phone: "+998 93 325 64 54" },
    { name: "Uchqo‘rg‘on", phone: "+998 50 095 54 05" }
  ];
  const categories = [
    { id: "all", uz: "Barchasi", ru: "Все", image: "cake.webp" },
    { id: "cake", uz: "Tortlar", ru: "Торты", image: "cake.webp" },
    { id: "dessert", uz: "Desertlar", ru: "Десерты", image: "cheese.webp" },
    { id: "pastry", uz: "Pishiriqlar", ru: "Выпечка", image: "pastry.webp" },
    { id: "drink", uz: "Ichimliklar", ru: "Напитки", image: "coffee.webp" }
  ];
  const screenCopy = {
    uz: {
      welcomeTag: "Mehr bilan!", welcomeLine: "Har bir quvonch", welcomeLine2: "shirin xotiraga aylansin", start: "Boshlash", homeHeroTitle: "Mehr bilan", homeHeroText: "Shirin quvonch ulashing.", bonusTitle: "Bonuslar", brandName: "TORT HOUSE",
      detailBadge: "Bayram uchun", detailPageTitle: "Mahsulot", branchTitle: "Filialni tanlang", checkoutTitle: "Buyurtma berish", bonusSection: "Mening imkoniyatlarim", weightOne: "1 kg", weightTwo: "1,5 kg", weightThree: "2 kg", productOrderHint: "Buyurtma shartlari keyingi bosqichda",
      promoCodeTitle: "Promokod", promoCodeAction: "Kodni kiriting", orderSummary: "Buyurtma hisobi", deliveryLater: "Keyingi bosqichda",
      checkoutMethod: "Qabul qilish usuli", deliveryOption: "Yetkazib berish", pickupOption: "Olib ketish", addressPlaceholder: "Manzilni kiriting",
      phonePlaceholder: "+998 __ ___ __ __", pickupTime: "Vaqt", quick: "Imkon qadar tezroq", card: "Bank kartasi", cash: "Naqd to‘lov",
      confirmOrder: "Buyurtmani tasdiqlash", deliveryCostHint: "Yetkazib berish narxi tasdiqlashdan oldin aniqlanadi",
      bonusBalance: "Bonus balansingiz", bonus: "bonus", bonusHistory: "Bonuslar tarixi", useBonusTitle: "Bonuslarni ishlatish", useBonusHint: "Buyurtma vaqtida qo‘llash",
      bonusHistoryHint: "Hisoblangan va ishlatilgan bonuslar", promotionTitle: "Aksiyalar", promotionHint: "Yangi takliflardan xabardor bo‘ling",
      favoritesTitle: "Sevimli shirinliklar", favoritesSub: "yana ham yoqimli bo‘lsin.", goCatalog: "Katalogga o‘tish",
      accountWelcome: "Xush kelibsiz!", accountSub: "Hisobingizga kiring", orderHistoryHint: "Buyurtmalar holati va tarixi",
      favoriteHint: "Sevimli mahsulotlaringiz", addressHint: "Saqlangan manzillar", bonusHint: "Bonus balansi va tarixi",
      branchHint: "Eng yaqin filialni tanlang", contactHint: "Savol va takliflar", language: "Ilova tili", branchQuestion: "Qaysi filial sizga qulay?",
      branchDescriptionTitle: "Filial bo‘yicha buyurtma", branchDescription: "Mahsulotlar mavjudligi va yetkazish hududi tanlangan filialga bog‘liq.", confirmBranch: "Filialni tasdiqlash",
      selectedBranch: "filiali", quantity: "Miqdor", remove: "Mahsulotni o‘chirish"
    },
    ru: {
      welcomeTag: "С теплом!", welcomeLine: "Пусть каждая радость", welcomeLine2: "станет сладким воспоминанием", start: "Начать", homeHeroTitle: "С теплом", homeHeroText: "Делитесь сладкой радостью.", bonusTitle: "Бонусы", brandName: "TORT HOUSE",
      detailBadge: "Для праздника", detailPageTitle: "Товар", branchTitle: "Выберите филиал", checkoutTitle: "Оформление заказа", bonusSection: "Мои возможности", weightOne: "1 кг", weightTwo: "1,5 кг", weightThree: "2 кг", productOrderHint: "Условия заказа — на следующем шаге",
      promoCodeTitle: "Промокод", promoCodeAction: "Введите код", orderSummary: "Счёт заказа", deliveryLater: "На следующем шаге",
      checkoutMethod: "Способ получения", deliveryOption: "Доставка", pickupOption: "Самовывоз", addressPlaceholder: "Введите адрес",
      phonePlaceholder: "+998 __ ___ __ __", pickupTime: "Время", quick: "Как можно скорее", card: "Банковская карта", cash: "Наличными",
      confirmOrder: "Подтвердить заказ", deliveryCostHint: "Стоимость доставки уточняется до подтверждения",
      bonusBalance: "Ваш бонусный баланс", bonus: "бонусов", bonusHistory: "История бонусов", useBonusTitle: "Использовать бонусы", useBonusHint: "Применить при заказе",
      bonusHistoryHint: "Начисленные и потраченные бонусы", promotionTitle: "Акции", promotionHint: "Узнавайте о новых предложениях",
      favoritesTitle: "Любимые сладости", favoritesSub: "пусть будет ещё приятнее.", goCatalog: "Перейти в каталог",
      accountWelcome: "Добро пожаловать!", accountSub: "Войдите в аккаунт", orderHistoryHint: "Статус и история заказов",
      favoriteHint: "Ваши любимые товары", addressHint: "Сохранённые адреса", bonusHint: "Бонусный баланс и история",
      branchHint: "Выберите ближайший филиал", contactHint: "Вопросы и предложения", language: "Язык приложения", branchQuestion: "Какой филиал вам удобен?",
      branchDescriptionTitle: "Заказ в филиале", branchDescription: "Наличие товаров и зона доставки зависят от выбранного филиала.", confirmBranch: "Подтвердить филиал",
      selectedBranch: "филиал", quantity: "Количество", remove: "Удалить товар"
    }
  };
  const words = {
    uz: {
      home: "Bosh sahifa", catalog: "Katalog", bonus: "Bonus", cart: "Savatcha", profile: "Profil", search: "Tort yoki desert qidiring", searchLabel: "Mahsulot qidirish", searchButton: "Qidirish", hero: "Bayramingizga<br>mehr qo‘shing", heroSub: "Tortlar va desertlar", seeCakes: "Tortlarni ko‘rish", categories: "Kategoriyalar", recommended: "Tavsiya etamiz", all: "Barchasi", products: "Mahsulotlar", sort: "Saralash", noProducts: "Mahsulot topilmadi", noProductsHint: "Qidiruv so‘zini yoki kategoriyani o‘zgartirib ko‘ring.", add: "Savatchaga qo‘shish", favoriteAdd: "Saralanganlarga qo‘shish", favoriteRemove: "Saralanganlardan olib tashlash", back: "Orqaga", details: "Mahsulot haqida", quantity: "Miqdor", chooseWeight: "Og‘irlikni tanlang", addToCart: "Savatchaga qo‘shish", emptyCart: "Savatchangiz hozircha bo‘sh", emptyCartHint: "Mazali mahsulotlarni katalogdan tanlang.", goCatalog: "Katalogga o‘tish", promo: "Promokod", enterCode: "Kodni kiriting", useBonus: "Bonuslarni ishlatish", bonusAvailable: "bonus mavjud", applied: "Qo‘llanildi", orderSummary: "Buyurtma hisobi", items: "Mahsulotlar", delivery: "Yetkazib berish", determined: "Aniqlanadi", subtotal: "Mahsulotlar jami", total: "Jami", checkout: "Buyurtma berish", bonusBalance: "Bonus balansingiz", demo: "bonus · demo", bonusUse: "Bonuslardan foydalanish", bonusHistory: "Bonuslar tarixi", bonusHistorySub: "Kirim va sarflangan bonuslar", promotions: "Aksiyalar", demoOffers: "Demo takliflarni ko‘rish", myAccount: "Mening hisobim", member: "Tort House a’zosi · demo", myOrders: "Buyurtmalarim", orderHistorySub: "Holati va buyurtmalar tarixi", favorites: "Saralanganlar", favoritesSub: "Sevimli mahsulotlar", addresses: "Manzillarim", myBonus: "Bonuslarim", branches: "Filiallar", contact: "Biz bilan bog‘lanish", language: "Ilova tili", uzbek: "O‘zbekcha", russian: "Русский", deliveryMethod: "Qabul qilish usuli", deliveryOption: "Yetkazib berish", pickupOption: "Olib ketish", branch: "Filial", pickupTime: "Qabul qilish vaqti", address: "Yetkazish manzili", phone: "Telefon raqami", payment: "To‘lov usuli", card: "Bank kartasi", cash: "Naqd to‘lov", fillDemo: "Demo ma’lumot bilan to‘ldirish", deliveryDemo: "Yetkazib berish (demo)", demoNotice: "Demo buyurtma: haqiqiy to‘lov yoki buyurtma yuborilmaydi. Sinov uchun namunaviy ma’lumotlardan foydalaning.", confirmDemo: "Demo buyurtmani tasdiqlash", orderPlaced: "Demo buyurtma tayyor!", localOnly: "Bu buyurtma faqat ushbu qurilmada saqlandi. Haqiqiy to‘lov yoki buyurtma yuborilmadi.", viewOrders: "Buyurtmalarimni ko‘rish", continueShop: "Xaridni davom ettirish", noOrders: "Hozircha buyurtmalar yo‘q", noFavorites: "Saralangan mahsulotlar yo‘q", noAddresses: "Saqlangan manzillar yo‘q", addAddress: "Manzil qo‘shish", save: "Saqlash", cancel: "Bekor qilish", name: "Ismingiz", addressName: "Manzil nomi", addressLine: "Manzil", note: "Izoh", quick: "Tezroq", later: "Keyinroq", promoApplied: "Promokod qo‘llanildi", invalidPromo: "Promokod noto‘g‘ri. SHIRIN10 kodini sinab ko‘ring.", promoHint: "Demo kod: SHIRIN10 — 10% chegirma", remove: "Olib tashlash", accountHint: "Ma’lumotlaringiz ushbu qurilmada saqlanadi.", saveProfile: "Saqlash", contactHint: "Savolingiz bo‘lsa, filial bilan bog‘laning.", orderNo: "Buyurtma", date: "Sana", status: "Holati", demoStatus: "Demo", useAtCart: "Savatchada qo‘llash", noBonusHistory: "Bonus tarixi hozircha bo‘sh.", points: "bonus", profileGreeting: "Tort House a’zosi · demo", newOrder: "Yangi buyurtma"
    },
    ru: {
      home: "Главная", catalog: "Каталог", bonus: "Бонусы", cart: "Корзина", profile: "Профиль", search: "Найти торт или десерт", searchLabel: "Поиск товаров", searchButton: "Поиск", hero: "Добавьте радость<br>в ваш праздник", heroSub: "Торты и десерты", seeCakes: "Смотреть торты", categories: "Категории", recommended: "Рекомендуем", all: "Все", products: "Товары", sort: "Сортировка", noProducts: "Товары не найдены", noProductsHint: "Измените запрос или выберите другую категорию.", add: "В корзину", favoriteAdd: "Добавить в избранное", favoriteRemove: "Убрать из избранного", back: "Назад", details: "О товаре", quantity: "Количество", chooseWeight: "Выберите вес", addToCart: "Добавить в корзину", emptyCart: "Корзина пока пуста", emptyCartHint: "Выберите что-нибудь вкусное в каталоге.", goCatalog: "Перейти в каталог", promo: "Промокод", enterCode: "Введите код", useBonus: "Использовать бонусы", bonusAvailable: "доступно бонусов", applied: "Применено", orderSummary: "Ваш заказ", items: "Товары", delivery: "Доставка", determined: "Уточняется", subtotal: "Стоимость товаров", total: "Итого", checkout: "Оформить заказ", bonusBalance: "Ваш бонусный баланс", demo: "бонусов · демо", bonusUse: "Использование бонусов", bonusHistory: "История бонусов", bonusHistorySub: "Начисления и списания", promotions: "Акции", demoOffers: "Демо-предложения", myAccount: "Мой аккаунт", member: "Участник Tort House · демо", myOrders: "Мои заказы", orderHistorySub: "Статусы и история заказов", favorites: "Избранное", favoritesSub: "Любимые товары", addresses: "Мои адреса", myBonus: "Мои бонусы", branches: "Филиалы", contact: "Связаться с нами", language: "Язык приложения", uzbek: "O‘zbekcha", russian: "Русский", deliveryMethod: "Способ получения", deliveryOption: "Доставка", pickupOption: "Самовывоз", branch: "Филиал", pickupTime: "Время получения", address: "Адрес доставки", phone: "Номер телефона", payment: "Способ оплаты", card: "Банковская карта", cash: "Наличные", fillDemo: "Заполнить демо-данными", deliveryDemo: "Доставка (демо)", demoNotice: "Демо-заказ: оплата и отправка заказа не выполняются. Используйте тестовые данные.", confirmDemo: "Подтвердить демо-заказ", orderPlaced: "Демо-заказ готов!", localOnly: "Заказ сохранён только на этом устройстве. Реальная оплата или отправка не выполнялась.", viewOrders: "Мои заказы", continueShop: "Продолжить покупки", noOrders: "Заказов пока нет", noFavorites: "В избранном пока пусто", noAddresses: "Сохранённых адресов нет", addAddress: "Добавить адрес", save: "Сохранить", cancel: "Отмена", name: "Ваше имя", addressName: "Название адреса", addressLine: "Адрес", note: "Комментарий", quick: "Как можно скорее", later: "Позже", promoApplied: "Промокод применён", invalidPromo: "Неверный промокод. Попробуйте SHIRIN10.", promoHint: "Демо-код: SHIRIN10 — скидка 10%", remove: "Удалить", accountHint: "Данные сохраняются на этом устройстве.", saveProfile: "Сохранить", contactHint: "Если есть вопросы, свяжитесь с филиалом.", orderNo: "Заказ", date: "Дата", status: "Статус", demoStatus: "Демо", useAtCart: "Применить в корзине", noBonusHistory: "История бонусов пока пуста.", points: "бонусов", profileGreeting: "Участник Tort House · демо", newOrder: "Новый заказ"
    }
  };

  const blankState = () => ({
    language: "uz", view: "welcome", welcomeSeen: false, backTo: "home", category: "all", query: "", sort: "recommended", detailId: "cake", detailWeight: "1 kg", detailQty: 1,
    cart: [], favorites: [], orders: [], addresses: [], bonusBalance: 12500, bonusUsed: false, promoCode: "", promoDiscount: 0,
    branch: "Chortoq", pendingBranch: "Chortoq", profile: { name: "", phone: "" },
    checkout: { method: "delivery", branch: "Chortoq", time: "Tezroq", address: "", phone: "", payment: "card", note: "" }
  });
  let state = readState();
  if (!state.welcomeSeen) state.view = "welcome";
  let toastTimer;
  const screen = document.getElementById("screen");
  const nav = document.getElementById("bottom-nav");
  const modalRoot = document.getElementById("modal-root");

  function readState() {
    try {
      const saved = JSON.parse(localStorage.getItem(STORE_KEY) || "null");
      return saved && typeof saved === "object" ? { ...blankState(), ...saved, profile: { ...blankState().profile, ...saved.profile }, checkout: { ...blankState().checkout, ...saved.checkout } } : blankState();
    } catch { return blankState(); }
  }
  function persist() {
    try { localStorage.setItem(STORE_KEY, JSON.stringify(state)); } catch { /* local storage may be unavailable */ }
  }
  function t(key) { return words[state.language]?.[key] || words.uz[key] || key; }
  function c(key) { return screenCopy[state.language]?.[key] || screenCopy.uz[key] || key; }
  function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;" })[char]);
  }
  function money(value) { return `${Math.max(0, Math.round(Number(value) || 0)).toLocaleString(state.language === "ru" ? "ru-RU" : "uz-UZ")} so‘m`; }
  function imageUrl(product) { return `${ASSET}${product.image}`; }
  function product(id) { return products.find(item => item.id === id) || products[0]; }
  function unitPrice(item) {
    const itemProduct = product(item.id);
    return itemProduct.options?.find(option => option.label === item.weight)?.price || itemProduct.price;
  }
  function cartCount() { return state.cart.reduce((sum, item) => sum + item.qty, 0); }
  function subtotal() { return state.cart.reduce((sum, item) => sum + unitPrice(item) * item.qty, 0); }
  function discount() { return Math.min(subtotal(), state.promoDiscount || 0); }
  function bonusDiscount() { return state.bonusUsed ? Math.min(state.bonusBalance, Math.max(0, subtotal() - discount())) : 0; }
  function cartTotal() { return Math.max(0, subtotal() - discount() - bonusDiscount()); }
  function checkoutTotal() { return cartTotal(); }
  function activeTab() { return ["home", "catalog", "bonus", "cart", "profile"].includes(state.view) ? state.view : ["branches", "contact", "account", "order-history", "favorites", "addresses"].includes(state.view) ? "profile" : ""; }
  function icon(name) {
    const paths = {
      home: '<path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1z"/>',
      catalog: '<rect x="3" y="4" width="7" height="7" rx="1"/><rect x="14" y="4" width="7" height="7" rx="1"/><rect x="3" y="15" width="7" height="6" rx="1"/><rect x="14" y="15" width="7" height="6" rx="1"/>',
      bonus: '<path d="M12 3v18M5 7h14M5 17h14"/><circle cx="12" cy="7" r="4"/><circle cx="12" cy="17" r="4"/>',
      cart: '<path d="M3 4h2l2.2 11.2a2 2 0 0 0 2 1.6h8.5a2 2 0 0 0 1.9-1.5L21 8H6"/><circle cx="10" cy="20" r="1"/><circle cx="18" cy="20" r="1"/>',
      profile: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
      search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="m15.5 15.5 5 5"/>',
      pin: '<path d="M20 10c0 6-8 11-8 11S4 16 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/>',
      heart: '<path d="M20.8 8.7c0 4.7-8.8 10.6-8.8 10.6S3.2 13.4 3.2 8.7a4.6 4.6 0 0 1 8.8-1.9 4.6 4.6 0 0 1 8.8 1.9Z"/>',
      back: '<path d="m15 18-6-6 6-6M9 12h12"/>',
      filter: '<path d="M4 6h16M7 12h10M10 18h4"/>',
      plus: '<path d="M12 5v14M5 12h14"/>',
      check: '<path d="m5 12 4 4L19 6"/>',
      gift: '<rect x="3" y="9" width="18" height="12" rx="1"/><path d="M12 9v12M2 5h20v4H2zM12 5H8a2 2 0 1 1 2-2c0 1.1 2 2 2 2ZM12 5h4a2 2 0 1 0-2-2c0 1.1-2 2-2 2Z"/>',
      list: '<path d="M9 6h12M9 12h12M9 18h12"/><circle cx="4" cy="6" r="1"/><circle cx="4" cy="12" r="1"/><circle cx="4" cy="18" r="1"/>',
      bell: '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4"/>',
      phone: '<path d="M5 3h4l2 5-3 2a16 16 0 0 0 6 6l2-3 5 2v4c0 1-1 2-2 2C10 20 4 14 3 5c0-1 1-2 2-2Z"/>',
      truck: '<path d="M3 6h11v11H3zM14 10h4l3 3v4h-7z"/><circle cx="7" cy="19" r="2"/><circle cx="18" cy="19" r="2"/>',
      brand: '<path d="m3 11 9-8 9 8v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/><path d="M8 11h8v3H8zM9 10V8h6v2"/>',
      bag: '<path d="M5 8h14l1 13H4L5 8Z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/>',
      card: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 10h18M7 15h4"/>',
      trash: '<path d="M4 7h16M10 11v7M14 11v7M6 7l1 14h10l1-14M9 7V4h6v3"/>',
      chevron: '<path d="m9 18 6-6-6-6"/>'
    };
    return `<svg viewBox="0 0 24 24" aria-hidden="true">${paths[name] || paths.plus}</svg>`;
  }
  function button(label, action, attrs = "", cls = "btn") { return `<button type="button" class="${cls}" data-action="${action}" ${attrs}>${label}</button>`; }
  function pageHeader(title, back = "back") {
    return `<header class="page-header"><button class="back-button" type="button" data-action="${back}" aria-label="${escapeHtml(t("back"))}">${icon("back")}</button><h1>${escapeHtml(title)}</h1></header>`;
  }
  function productCard(item) {
    const favorite = state.favorites.includes(item.id);
    return `<article class="product-card">
      <button type="button" class="product-photo" data-action="product" data-id="${item.id}" aria-label="${escapeHtml(item.name)}"><img src="${imageUrl(item)}" alt="${escapeHtml(item.name)}" loading="lazy"></button>
      <button type="button" class="favorite-button" data-action="favorite" data-id="${item.id}" aria-label="${escapeHtml(favorite ? t("favoriteRemove") : t("favoriteAdd"))}: ${escapeHtml(item.name)}" aria-pressed="${favorite}">${icon("heart")}</button>
      <button type="button" class="product-title" data-action="product" data-id="${item.id}">${escapeHtml(item.name)}</button>
      <span class="product-meta">${escapeHtml(item.displayUnit || item.unit)}</span>
      <div class="card-bottom"><span class="price">${money(item.price)}</span><button type="button" class="add-button" data-action="add" data-id="${item.id}" aria-label="${escapeHtml(t("add"))}: ${escapeHtml(item.name)}">${icon("plus")}</button></div>
    </article>`;
  }
  function renderNav() {
    const tabs = [
      ["home", t("home"), "home"], ["catalog", t("catalog"), "catalog"], ["bonus", t("bonus"), "gift"], ["cart", t("cart"), "cart"], ["profile", t("profile"), "profile"]
    ];
    nav.innerHTML = tabs.map(([id, label, glyph]) => `<button type="button" class="tab-button ${activeTab() === id ? "active" : ""}" data-action="tab" data-view="${id}" ${activeTab() === id ? 'aria-current="page"' : ""}>${icon(glyph)}<span>${escapeHtml(label)}</span>${id === "cart" && cartCount() ? `<span class="tab-count">${cartCount()}</span>` : ""}</button>`).join("");
    nav.hidden = ["welcome", "detail", "checkout", "order-success", "order-history", "favorites", "addresses", "contact", "bonus-history", "promotions", "account"].includes(state.view);
  }
  function renderSearch(query = state.query) {
    return `<form class="search" id="search-form" role="search"><button type="submit" aria-label="${escapeHtml(t("searchButton"))}">${icon("search")}</button><input id="search-input" name="query" value="${escapeHtml(query)}" placeholder="${escapeHtml(t("search"))}" autocomplete="off" aria-label="${escapeHtml(t("searchLabel"))}"></form>`;
  }
  function renderWelcome() {
    return `<section class="welcome-screen">
      <div class="welcome-brand"><div class="welcome-wordmark">${icon("brand")}<strong>${escapeHtml(c("brandName"))}</strong></div><p>${escapeHtml(c("welcomeTag"))}</p></div>
      <div class="welcome-message"><h1>${escapeHtml(c("welcomeLine"))}</h1><p>${escapeHtml(c("welcomeLine2"))}</p></div>
      <div class="welcome-actions"><button class="welcome-start" type="button" data-action="welcome-start">${escapeHtml(c("start"))}</button><div class="welcome-languages"><button type="button" data-action="welcome-language" data-language="uz" aria-pressed="${state.language === "uz"}">O‘zbekcha</button><span>•</span><button type="button" data-action="welcome-language" data-language="ru" aria-pressed="${state.language === "ru"}">Русский</button></div></div>
    </section>`;
  }
  function renderHome() {
    return `<header class="mobile-header"><img class="brand-logo" src="${ASSET}logo_horizontal.png" alt="Tort House"><button class="branch" type="button" data-action="choose-branch">${icon("pin")}<span>${escapeHtml(state.branch)}</span><span aria-hidden="true">⌄</span></button></header>
      ${renderSearch("")}
      <section class="hero"><div class="hero-copy"><h1>${escapeHtml(c("homeHeroTitle"))}</h1><p>${escapeHtml(c("homeHeroText"))}</p>${button(escapeHtml(t("seeCakes")), "choose-category", 'data-category="cake"', "btn small")}</div><img class="hero-image" src="${ASSET}cake.webp" alt="Bantli tort"></section>
      <div class="section-head"><h2>${escapeHtml(t("categories"))}</h2><button class="link-button" type="button" data-action="all-catalog">${escapeHtml(t("all"))}${icon("back")}</button></div>
      <div class="category-rail" aria-label="${escapeHtml(t("categories"))}">${categories.slice(1).map(category => `<button type="button" class="category-card" data-action="choose-category" data-category="${category.id}"><img src="${ASSET}${category.image}" alt=""><b>${state.language === "ru" ? category.ru : category.uz}</b></button>`).join("")}</div>
      <div class="section-head"><h2>${escapeHtml(t("recommended"))}</h2><button class="link-button" type="button" data-action="all-catalog">${escapeHtml(t("all"))}${icon("back")}</button></div>
      <div class="product-rail">${products.filter(item => !item.hidden).map(productCard).join("")}</div>`;
  }
  function renderCatalog() {
    let listed = products.filter(item => !item.hidden && (!state.category || state.category === "all" || item.category === state.category) && (!state.query || item.name.toLowerCase().includes(state.query.toLowerCase())));
    if (state.sort === "price-asc") listed = [...listed].sort((a, b) => a.price - b.price);
    if (state.sort === "price-desc") listed = [...listed].sort((a, b) => b.price - a.price);
    return `<header class="catalog-header"><h1>${escapeHtml(t("catalog"))}</h1></header>${renderSearch()}
      <div class="chip-rail">${categories.map(category => `<button type="button" class="chip ${state.category === category.id ? "active" : ""}" data-action="filter-category" data-category="${category.id}">${state.language === "ru" ? category.ru : category.uz}</button>`).join("")}</div>
      <div class="catalog-tools"><h2>${escapeHtml(t("products"))}</h2><button type="button" class="sort-button" data-action="sort">${escapeHtml(t("sort"))} ⌄</button></div>
      ${listed.length ? `<div class="product-grid">${listed.map(productCard).join("")}</div>` : `<div class="empty-state"><div class="empty-icon">⌕</div><h2>${escapeHtml(t("noProducts"))}</h2><p>${escapeHtml(t("noProductsHint"))}</p><button class="btn secondary" type="button" data-action="clear-search">${escapeHtml(t("all"))}</button></div>`}`;
  }
  function renderDetail() {
    const item = product(state.detailId);
    const favorite = state.favorites.includes(item.id);
    const selected = item.options?.find(option => option.label === state.detailWeight) || { label: item.unit, price: item.price };
    return `<header class="page-header product-page-header"><button class="back-button" type="button" data-action="back" aria-label="${escapeHtml(t("back"))}">${icon("back")}</button><h1>${escapeHtml(c("detailPageTitle"))}</h1><button type="button" class="header-favorite" data-action="favorite" data-id="${item.id}" aria-label="${escapeHtml(t(favorite ? "favoriteRemove" : "favoriteAdd"))}" aria-pressed="${favorite}">${icon("heart")}</button></header>
      <div class="detail-image"><img src="${imageUrl(item)}" alt="${escapeHtml(item.name)}"><span class="detail-badge">${escapeHtml(c("detailBadge"))}</span><div class="gallery-dots" aria-hidden="true"><i class="active"></i><i></i><i></i></div></div>
      <h2 class="detail-product-name">${escapeHtml(item.name)}</h2>
      <div class="detail-price-row"><strong>${money(selected.price * state.detailQty)}</strong><span>${escapeHtml(selected.label)}</span></div>
      <p class="detail-description">${escapeHtml(item.description)}</p>
      ${item.options ? `<div class="detail-divider"></div><div class="option-label">${escapeHtml(t("chooseWeight"))}</div><div class="weight-options">${item.options.map(option => `<button type="button" class="option-button ${state.detailWeight === option.label ? "selected" : ""}" data-action="weight" data-weight="${escapeHtml(option.label)}">${escapeHtml(option.label)}</button>`).join("")}</div>` : ""}
      <div class="row detail-quantity-row"><b>${escapeHtml(c("quantity"))}</b><div class="quantity"><button type="button" data-action="detail-qty" data-delta="-1" aria-label="Kamaytirish">−</button><span>${state.detailQty}</span><button type="button" data-action="detail-qty" data-delta="1" aria-label="Ko‘paytirish">+</button></div></div>
      <div class="detail-purchase"><button type="button" class="btn full" data-action="add-detail">${escapeHtml(t("addToCart"))} <span>·</span> ${money(selected.price * state.detailQty)}</button><small>${escapeHtml(c("productOrderHint"))}</small></div>`;
  }
  function renderCart() {
    if (!state.cart.length) return `${pageHeader(t("cart"))}<div class="empty-state"><div class="empty-icon">${icon("cart")}</div><h2>${escapeHtml(t("emptyCart"))}</h2><p>${escapeHtml(t("emptyCartHint"))}</p><button class="btn" type="button" data-action="tab" data-view="catalog">${escapeHtml(t("goCatalog"))}</button></div>${state.orders.length ? `<h2 class="section-label">${escapeHtml(t("myOrders"))}</h2><div class="notice">${state.orders.length} ${escapeHtml(t("demoStatus"))}</div>` : ""}`;
    const rows = state.cart.map(item => {
      const info = product(item.id);
      return `<article class="cart-item"><img src="${imageUrl(info)}" alt="${escapeHtml(info.name)}"><div class="cart-item-content"><h2 class="cart-item-title">${escapeHtml(info.name)}</h2><div class="cart-item-meta">${escapeHtml(item.weight || info.unit)}</div><b class="cart-item-price">${money(unitPrice(item) * item.qty)}</b><div class="cart-item-bottom"><div class="quantity" aria-label="${escapeHtml(c("quantity"))}"><button type="button" data-action="quantity" data-id="${item.key}" data-delta="-1" aria-label="Kamaytirish">−</button><span>${item.qty}</span><button type="button" data-action="quantity" data-id="${item.key}" data-delta="1" aria-label="Ko‘paytirish">+</button></div></div></div><button class="remove-item" type="button" data-action="remove" data-id="${item.key}" aria-label="${escapeHtml(c("remove"))}">${icon("trash")}</button></article>`;
    }).join("");
    return `${pageHeader(t("cart"))}<div class="cart-list">${rows}</div>
      <button class="inline-action promo-action" type="button" data-action="promo-modal"><span class="promo-icon">${icon("gift")}</span><span class="promo-copy"><b>${escapeHtml(c("promoCodeTitle"))}</b><small>${escapeHtml(state.promoCode ? `${state.promoCode} · ${t("promoApplied")}` : c("promoCodeAction"))}</small></span><span class="action-end">${state.promoCode ? "✓" : icon("chevron")}</span></button>
      <section class="summary-card"><h2>${escapeHtml(c("orderSummary"))}</h2><div class="summary-line"><span>${escapeHtml(t("items"))} (${cartCount()} ta)</span><strong>${money(subtotal())}</strong></div><div class="summary-line"><span>${escapeHtml(t("delivery"))}</span><strong>${escapeHtml(c("deliveryLater"))}</strong></div>${state.promoDiscount ? `<div class="summary-line"><span>${escapeHtml(t("promo"))}</span><strong>−${money(discount())}</strong></div>` : ""}${state.bonusUsed ? `<div class="summary-line"><span>${escapeHtml(t("useBonus"))}</span><strong>−${money(bonusDiscount())}</strong></div>` : ""}<div class="summary-line total"><span>${escapeHtml(t("subtotal"))}</span><strong>${money(cartTotal())}</strong></div></section>
      <div class="spacer"></div><button type="button" class="btn full" data-action="checkout">${escapeHtml(t("checkout"))}</button>`;
  }
  function profileAction(action, glyph, title, subtitle = "") {
    return `<button class="profile-card" type="button" data-action="${action}"><span class="profile-icon">${glyph}</span><span class="profile-info"><b>${escapeHtml(title)}</b>${subtitle ? `<small>${escapeHtml(subtitle)}</small>` : ""}</span><span class="chevron">${icon("chevron")}</span></button>`;
  }
  function renderBonus() {
    return `<header class="plain-page-title"><h1>${escapeHtml(c("bonusTitle"))}</h1></header><section class="balance-card"><div class="bonus-logo">${icon("brand")}<strong>${escapeHtml(c("brandName"))}</strong></div><div class="eyebrow">${escapeHtml(c("bonusBalance"))}</div><p class="balance-number">${state.bonusBalance.toLocaleString(state.language === "ru" ? "ru-RU" : "uz-UZ")}</p><strong class="bonus-word">${escapeHtml(c("bonus"))}</strong><button class="bonus-history-button" type="button" data-action="open-bonus-history">${escapeHtml(c("bonusHistory"))}</button></section>
      <h2 class="section-label">${escapeHtml(c("bonusSection"))}</h2>
      ${profileAction("bonus-to-cart", icon("gift"), c("useBonusTitle"), c("useBonusHint"))}
      ${profileAction("open-bonus-history", icon("list"), c("bonusHistory"), c("bonusHistoryHint"))}
      ${profileAction("open-promotions", icon("bell"), c("promotionTitle"), c("promotionHint"))}
      <section class="bonus-promo"><h2>${escapeHtml(c("favoritesTitle"))}</h2><p>${escapeHtml(c("favoritesSub"))}</p><button class="btn" type="button" data-action="tab" data-view="catalog">${escapeHtml(c("goCatalog"))}</button></section>`;
  }
  function renderProfile() {
    const sub = state.profile.name ? `${state.profile.name}${state.profile.phone ? ` · ${state.profile.phone}` : ""}` : t("profileGreeting");
    return `<header class="plain-page-title"><h1>${escapeHtml(t("profile"))}</h1></header><button class="account-welcome" type="button" data-action="open-account"><span class="account-avatar">${icon("profile")}</span><span><b>${escapeHtml(c("accountWelcome"))}</b><small>${escapeHtml(state.profile.name ? sub : c("accountSub"))}</small></span><span class="chevron">${icon("chevron")}</span></button>
      ${profileAction("open-orders", icon("list"), t("myOrders"), c("orderHistoryHint"))}
      ${profileAction("open-favorites", icon("heart"), t("favorites"), c("favoriteHint"))}
      ${profileAction("open-addresses", icon("pin"), t("addresses"), c("addressHint"))}
      ${profileAction("open-bonus", icon("gift"), t("myBonus"), c("bonusHint"))}
      ${profileAction("open-branches", icon("pin"), t("branches"), c("branchHint"))}
      ${profileAction("open-contact", icon("phone"), state.language === "ru" ? t("contact") : "Biz bilan bog‘lanish", c("contactHint"))}
      <button class="language-card" type="button" data-action="choose-language"><b>${escapeHtml(c("language"))}</b><span>${escapeHtml(state.language === "ru" ? t("russian") : t("uzbek"))}</span>${icon("chevron")}</button>`;
  }
  function renderCheckout() {
    const delivery = state.checkout.method === "delivery";
    const phone = state.checkout.phone || state.profile.phone;
    return `${pageHeader(c("checkoutTitle"))}<form class="checkout-form" id="checkout-form" novalidate><h2 class="checkout-section-title">${escapeHtml(c("checkoutMethod"))}</h2>
      <div class="method-cards"><button type="button" class="method-card ${delivery ? "selected" : ""}" data-action="delivery-method" data-method="delivery">${icon("truck")}<b>${escapeHtml(c("deliveryOption"))}</b></button><button type="button" class="method-card ${!delivery ? "selected" : ""}" data-action="delivery-method" data-method="pickup">${icon("bag")}<b>${escapeHtml(c("pickupOption"))}</b></button></div>
      <div class="field"><label for="branch">${escapeHtml(t("branch"))}</label><select name="branch" id="branch">${branches.map(branch => `<option ${state.checkout.branch === branch.name ? "selected" : ""}>${escapeHtml(branch.name)}</option>`).join("")}</select></div>
      ${delivery ? `<div class="field"><label for="address">${escapeHtml(t("address"))}</label><input id="address" name="address" value="${escapeHtml(state.checkout.address)}" placeholder="${escapeHtml(c("addressPlaceholder"))}" required></div>` : ""}
      <div class="field"><label for="phone">${escapeHtml(t("phone"))}</label><input id="phone" name="phone" type="tel" value="${escapeHtml(phone)}" placeholder="${escapeHtml(c("phonePlaceholder"))}" required></div>
      <div class="field"><label for="time">${escapeHtml(c("pickupTime"))}</label><select name="time" id="time"><option value="Tezroq" ${state.checkout.time === "Tezroq" ? "selected" : ""}>${escapeHtml(c("quick"))}</option><option value="Keyinroq" ${state.checkout.time === "Keyinroq" ? "selected" : ""}>${escapeHtml(t("later"))}</option></select></div>
      <h2 class="checkout-section-title payment-title">${escapeHtml(t("payment"))}</h2><div class="payment-list"><button type="button" class="payment-choice ${state.checkout.payment === "card" ? "selected" : ""}" data-action="payment-method" data-method="card"><span>${icon("card")}<b>${escapeHtml(c("card"))}</b></span><i></i></button><button type="button" class="payment-choice ${state.checkout.payment === "cash" ? "selected" : ""}" data-action="payment-method" data-method="cash"><span><b>${escapeHtml(c("cash"))}</b></span><i></i></button></div>
      <div class="checkout-total"><strong>${escapeHtml(t("items"))} ${escapeHtml(t("total"))}</strong><b>${money(checkoutTotal())}</b></div><button class="btn full checkout-confirm" type="submit">${escapeHtml(c("confirmOrder"))}</button><p class="checkout-hint">${escapeHtml(c("deliveryCostHint"))}</p>
      </form>`;
  }
  function renderOrders() {
    const rows = state.orders.map(order => `<article class="order-card"><div class="row"><h3>${escapeHtml(t("orderNo"))} #${escapeHtml(order.id)}</h3><span class="chip active">${escapeHtml(t("demoStatus"))}</span></div><p>${escapeHtml(new Date(order.date).toLocaleString(state.language === "ru" ? "ru-RU" : "uz-UZ"))} · ${escapeHtml(order.method === "pickup" ? t("pickupOption") : t("deliveryOption"))}</p><p>${order.items.map(item => `${escapeHtml(item.name)} × ${item.qty}`).join(", ")}</p><div class="summary-line total"><span>${escapeHtml(t("total"))}</span><strong>${money(order.total)}</strong></div></article>`).join("");
    return `${pageHeader(t("myOrders"))}${rows || `<div class="empty-state"><div class="empty-icon">▤</div><h2>${escapeHtml(t("noOrders"))}</h2><p>${escapeHtml(t("orderHistorySub"))}</p><button class="btn secondary" type="button" data-action="tab" data-view="catalog">${escapeHtml(t("goCatalog"))}</button></div>`}`;
  }
  function renderFavorites() {
    const liked = products.filter(item => !item.hidden && state.favorites.includes(item.id));
    return `${pageHeader(t("favorites"))}${liked.length ? `<div class="product-grid">${liked.map(productCard).join("")}</div>` : `<div class="empty-state"><div class="empty-icon">♡</div><h2>${escapeHtml(t("noFavorites"))}</h2><p>${escapeHtml(t("favoritesSub"))}</p><button class="btn secondary" type="button" data-action="tab" data-view="catalog">${escapeHtml(t("goCatalog"))}</button></div>`}`;
  }
  function renderAddresses() {
    return `${pageHeader(t("addresses"))}${state.addresses.length ? state.addresses.map((item, index) => `<article class="address-card"><div class="row"><b>${escapeHtml(item.name)}</b><button type="button" class="text-button" data-action="delete-address" data-index="${index}">${escapeHtml(t("remove"))}</button></div><p>${escapeHtml(item.address)}</p></article>`).join("") : `<div class="empty-state"><div class="empty-icon">⌖</div><h2>${escapeHtml(t("noAddresses"))}</h2><p>${escapeHtml(t("addresses"))}</p></div>`}<button type="button" class="btn full" data-action="add-address">${escapeHtml(t("addAddress"))}</button>`;
  }
  function renderBranches() {
    return `${pageHeader(c("branchTitle"))}<p class="branch-question">${escapeHtml(c("branchQuestion"))}</p><div class="branch-choices">${branches.map(item => `<button type="button" class="branch-choice ${state.pendingBranch === item.name ? "selected" : ""}" data-action="pick-branch" data-branch="${escapeHtml(item.name)}"><span class="branch-choice-icon">${icon("pin")}</span><span class="branch-choice-copy"><b>${escapeHtml(item.name)}</b><small>${escapeHtml(item.name)} ${escapeHtml(c("selectedBranch"))}</small></span><i></i></button>`).join("")}</div><section class="branch-info"><h2>${escapeHtml(c("branchDescriptionTitle"))}</h2><p>${escapeHtml(c("branchDescription"))}</p></section><button class="btn full branch-confirm" type="button" data-action="confirm-branch">${escapeHtml(c("confirmBranch"))}</button>`;
  }
  function renderContact() {
    return `${pageHeader(t("contact"))}<p class="muted" style="font-size:12px;line-height:1.5">${escapeHtml(t("contactHint"))}</p>${branches.map(item => `<a class="profile-card" href="tel:${item.phone.replace(/\s/g, "")}" style="text-decoration:none"><span class="profile-icon">☎</span><span class="profile-info"><b>${escapeHtml(item.name)}</b><small>${escapeHtml(item.phone)}</small></span><span class="chevron">›</span></a>`).join("")}`;
  }
  function renderBonusHistory() {
    return `${pageHeader(t("bonusHistory"))}<div class="notice">${escapeHtml(t("noBonusHistory"))}</div><article class="order-card"><h3>${escapeHtml(t("bonusBalance"))}</h3><p>${state.bonusBalance.toLocaleString()} ${escapeHtml(t("points"))} · demo</p></article>`;
  }
  function renderPromotions() {
    return `${pageHeader(t("promotions"))}<article class="promo-card"><span class="chip active">Demo</span><h3 style="margin-top:12px">SHIRIN10</h3><p>${escapeHtml(t("promoHint"))}</p><button type="button" class="btn secondary small" style="margin-top:12px" data-action="promo-modal">${escapeHtml(t("useAtCart"))}</button></article><article class="promo-card"><span class="chip">Tort House</span><h3 style="margin-top:12px">${escapeHtml(t("heroSub"))}</h3><p>${escapeHtml(t("demoOffers"))}</p></article>`;
  }
  function renderAccount() {
    return `${pageHeader(t("myAccount"))}<p class="muted" style="font-size:12px">${escapeHtml(t("accountHint"))}</p><form class="form-card" id="account-form"><div class="field"><label for="account-name">${escapeHtml(t("name"))}</label><input id="account-name" name="name" value="${escapeHtml(state.profile.name)}" placeholder="${escapeHtml(t("name"))}"></div><div class="field"><label for="account-phone">${escapeHtml(t("phone"))}</label><input id="account-phone" name="phone" type="tel" value="${escapeHtml(state.profile.phone)}" placeholder="+998 __ ___ __ __"></div><button type="submit" class="btn full">${escapeHtml(t("saveProfile"))}</button></form>`;
  }
  function renderSuccess() {
    const last = state.orders[0];
    return `${pageHeader(t("orderPlaced"), "tab-home")}<section class="success-card"><div class="success-mark">✓</div><h1>${escapeHtml(t("orderPlaced"))}</h1><p>${escapeHtml(t("localOnly"))}</p>${last ? `<div class="summary-line total"><span>${escapeHtml(t("orderNo"))} #${escapeHtml(last.id)}</span><strong>${money(last.total)}</strong></div>` : ""}<button class="btn full" type="button" data-action="open-orders">${escapeHtml(t("viewOrders"))}</button><button class="btn outline full" style="margin-top:9px" type="button" data-action="tab-home">${escapeHtml(t("continueShop"))}</button></section>`;
  }
  function render() {
    const screens = {
      welcome: renderWelcome, home: renderHome, catalog: renderCatalog, detail: renderDetail, cart: renderCart, bonus: renderBonus, profile: renderProfile,
      checkout: renderCheckout, "order-success": renderSuccess, "order-history": renderOrders, favorites: renderFavorites,
      addresses: renderAddresses, branches: renderBranches, contact: renderContact, "bonus-history": renderBonusHistory,
      promotions: renderPromotions, account: renderAccount
    };
    screen.innerHTML = (screens[state.view] || renderHome)();
    renderNav();
    screen.classList.toggle("no-tabs", nav.hidden);
    document.querySelector(".app-frame").classList.toggle("welcome-active", state.view === "welcome");
    document.documentElement.lang = state.language;
    persist();
  }
  function toast(message) {
    const node = document.getElementById("toast");
    node.textContent = message;
    node.classList.add("show");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => node.classList.remove("show"), 2100);
  }
  function changeView(view, remember = true) {
    if (remember) state.backTo = state.view;
    state.view = view;
    modalRoot.innerHTML = "";
    render();
    screen.scrollTop = 0;
    window.scrollTo(0, 0);
  }
  function addToCart(id, qty = 1, weight = "") {
    const item = product(id);
    const selectedWeight = weight || item.unit;
    const key = `${id}::${selectedWeight}`;
    const existing = state.cart.find(entry => entry.key === key);
    if (existing) existing.qty += qty;
    else state.cart.push({ key, id, weight: selectedWeight, qty });
    state.bonusUsed = false;
    persist();
    render();
    toast(`${item.name} · ${t("add")}`);
  }
  function closeModal() { modalRoot.innerHTML = ""; }
  function modal(title, content, formId = "") {
    modalRoot.innerHTML = `<div class="modal-backdrop" data-action="backdrop-close"><section class="modal" role="dialog" aria-modal="true" aria-label="${escapeHtml(title)}"><div class="modal-head"><h2>${escapeHtml(title)}</h2><button type="button" class="modal-close" data-action="close-modal" aria-label="${escapeHtml(t("cancel"))}">×</button></div>${content}</section></div>`;
    if (formId) modalRoot.querySelector(`#${formId}`)?.querySelector("input")?.focus();
  }
  function showPromoModal() {
    const content = `<form id="promo-form"><p class="modal-copy">${escapeHtml(t("promoHint"))}</p><div class="modal-field"><label for="promo-code">${escapeHtml(t("promo"))}</label><input id="promo-code" name="code" value="${escapeHtml(state.promoCode)}" placeholder="${escapeHtml(t("enterCode"))}" autocomplete="off"></div><p class="modal-error" id="promo-error"></p><button class="btn full" type="submit">${escapeHtml(t("save"))}</button>${state.promoCode ? `<button type="button" class="btn outline full" style="margin-top:8px" data-action="remove-promo">${escapeHtml(t("remove"))}</button>` : ""}</form>`;
    modal(t("promo"), content, "promo-form");
  }
  function showLanguageModal() {
    modal(t("language"), `<button type="button" class="modal-option ${state.language === "uz" ? "selected" : ""}" data-action="set-language" data-language="uz">O‘zbekcha <span>${state.language === "uz" ? "✓" : ""}</span></button><button type="button" class="modal-option ${state.language === "ru" ? "selected" : ""}" data-action="set-language" data-language="ru">Русский <span>${state.language === "ru" ? "✓" : ""}</span></button>`);
  }
  function showBranchModal() {
    modal(t("branch"), branches.map(item => `<button type="button" class="modal-option ${state.branch === item.name ? "selected" : ""}" data-action="select-branch" data-branch="${escapeHtml(item.name)}"><span><b>${escapeHtml(item.name)}</b><br><small class="muted">${escapeHtml(item.phone)}</small></span><span>${state.branch === item.name ? "✓" : "›"}</span></button>`).join(""));
  }
  function showSortModal() {
    modal(t("sort"), `<button type="button" class="modal-option ${state.sort === "recommended" ? "selected" : ""}" data-action="set-sort" data-sort="recommended">${escapeHtml(t("recommended"))}<span>${state.sort === "recommended" ? "✓" : ""}</span></button><button type="button" class="modal-option ${state.sort === "price-asc" ? "selected" : ""}" data-action="set-sort" data-sort="price-asc">${state.language === "ru" ? "Сначала дешевле" : "Arzonidan boshlab"}<span>${state.sort === "price-asc" ? "✓" : ""}</span></button><button type="button" class="modal-option ${state.sort === "price-desc" ? "selected" : ""}" data-action="set-sort" data-sort="price-desc">${state.language === "ru" ? "Сначала дороже" : "Qimmatidan boshlab"}<span>${state.sort === "price-desc" ? "✓" : ""}</span></button>`);
  }
  function showAccountModal() {
    modal(t("myAccount"), `<form id="modal-account-form"><div class="modal-field"><label>${escapeHtml(t("name"))}</label><input name="name" value="${escapeHtml(state.profile.name)}"></div><div class="modal-field"><label>${escapeHtml(t("phone"))}</label><input name="phone" type="tel" value="${escapeHtml(state.profile.phone)}"></div><p class="modal-copy">${escapeHtml(t("accountHint"))}</p><button class="btn full" type="submit">${escapeHtml(t("save"))}</button></form>`);
  }
  function showAddressModal() {
    modal(t("addAddress"), `<form id="address-form"><div class="modal-field"><label>${escapeHtml(t("addressName"))}</label><input name="name" required placeholder="${escapeHtml(t("addressName"))}"></div><div class="modal-field"><label>${escapeHtml(t("addressLine"))}</label><textarea name="address" required placeholder="${escapeHtml(t("addressLine"))}"></textarea></div><button class="btn full" type="submit">${escapeHtml(t("save"))}</button></form>`);
  }
  function saveCheckoutDraft() {
    if (state.view !== "checkout") return;
    const form = document.getElementById("checkout-form");
    if (!form) return;
    const data = new FormData(form);
    state.checkout.branch = data.get("branch") || state.checkout.branch;
    state.checkout.time = data.get("time") || state.checkout.time;
    state.checkout.address = data.get("address") || "";
    state.checkout.phone = data.get("phone") || "";
    state.checkout.note = data.get("note") || "";
  }
  function placeDemoOrder(form) {
    const data = new FormData(form);
    const phone = String(data.get("phone") || "").trim();
    const address = String(data.get("address") || "").trim();
    if (!phone || (state.checkout.method === "delivery" && !address)) {
      form.reportValidity();
      return;
    }
    state.checkout.branch = String(data.get("branch") || state.checkout.branch);
    state.checkout.time = String(data.get("time") || state.checkout.time);
    state.checkout.phone = phone;
    state.checkout.address = address;
    state.checkout.note = String(data.get("note") || "");
    state.profile.phone = phone;
    const order = {
      id: `${Date.now().toString().slice(-6)}`,
      date: new Date().toISOString(),
      method: state.checkout.method,
      total: checkoutTotal(),
      items: state.cart.map(item => ({ name: product(item.id).name, qty: item.qty, weight: item.weight }))
    };
    state.orders.unshift(order);
    state.bonusBalance = Math.max(0, state.bonusBalance - bonusDiscount());
    state.cart = [];
    state.bonusUsed = false;
    state.promoCode = "";
    state.promoDiscount = 0;
    changeView("order-success", false);
  }

  document.addEventListener("click", event => {
    const target = event.target.closest("[data-action]");
    if (!target) return;
    const action = target.dataset.action;
    if (action !== "fill-demo") saveCheckoutDraft();
    const id = target.dataset.id;
    if (action === "welcome-start") { state.welcomeSeen = true; changeView("home", false); }
    else if (action === "welcome-language") { state.language = target.dataset.language; render(); }
    else if (action === "tab") { state.query = ""; changeView(target.dataset.view, false); }
    else if (action === "tab-home") changeView("home", false);
    else if (action === "all-catalog") { state.category = "all"; state.query = ""; changeView("catalog"); }
    else if (action === "choose-category" || action === "filter-category") { state.category = target.dataset.category || "all"; state.query = ""; changeView("catalog"); }
    else if (action === "clear-search") { state.query = ""; state.category = "all"; render(); }
    else if (action === "choose-branch") showBranchModal();
    else if (action === "product") { state.detailId = id; state.detailQty = 1; state.detailWeight = product(id).options?.[0]?.label || product(id).unit; changeView("detail"); }
    else if (action === "favorite") { state.favorites = state.favorites.includes(id) ? state.favorites.filter(item => item !== id) : [...state.favorites, id]; render(); toast(state.favorites.includes(id) ? t("favoriteAdd") : t("favoriteRemove")); }
    else if (action === "add") addToCart(id);
    else if (action === "add-detail") addToCart(state.detailId, state.detailQty, state.detailWeight);
    else if (action === "weight") { state.detailWeight = target.dataset.weight; render(); }
    else if (action === "detail-qty") { state.detailQty = Math.max(1, state.detailQty + Number(target.dataset.delta)); render(); }
    else if (action === "quantity") { const item = state.cart.find(entry => entry.key === target.dataset.id); if (item) item.qty = Math.max(1, item.qty + Number(target.dataset.delta)); render(); }
    else if (action === "remove") { state.cart = state.cart.filter(item => item.key !== target.dataset.id); if (!state.cart.length) state.bonusUsed = false; render(); }
    else if (action === "promo-modal") showPromoModal();
    else if (action === "toggle-bonus") { state.bonusUsed = !state.bonusUsed; render(); }
    else if (action === "checkout") { state.checkout.phone = state.checkout.phone || state.profile.phone; changeView("checkout"); }
    else if (action === "delivery-method") { state.checkout.method = target.dataset.method; saveCheckoutDraft(); render(); }
    else if (action === "payment-method") { state.checkout.payment = target.dataset.method; saveCheckoutDraft(); render(); }
    else if (action === "fill-demo") { const form = document.getElementById("checkout-form"); if (form) { const address = form.elements.address; if (address) address.value = "Chortoq, markaziy ko‘cha 12"; form.elements.phone.value = "+998 90 123 45 67"; saveCheckoutDraft(); toast(t("fillDemo")); } }
    else if (action === "back") { const next = state.view === "checkout" ? "cart" : state.backTo || "home"; changeView(next, false); }
    else if (action === "bonus-to-cart") { state.bonusUsed = true; changeView("cart", false); }
    else if (action === "open-bonus") changeView("bonus");
    else if (action === "open-bonus-history") changeView("bonus-history");
    else if (action === "open-promotions") changeView("promotions");
    else if (action === "open-orders") changeView("order-history");
    else if (action === "open-favorites") changeView("favorites");
    else if (action === "open-addresses") changeView("addresses");
    else if (action === "open-branches") { state.pendingBranch = state.branch; changeView("branches"); }
    else if (action === "open-contact") changeView("contact");
    else if (action === "open-account") changeView("account");
    else if (action === "choose-language") showLanguageModal();
    else if (action === "set-language") { state.language = target.dataset.language; closeModal(); render(); }
    else if (action === "select-branch") { state.branch = target.dataset.branch; state.pendingBranch = state.branch; state.checkout.branch = state.branch; closeModal(); render(); toast(state.branch); }
    else if (action === "pick-branch") { state.pendingBranch = target.dataset.branch; render(); }
    else if (action === "confirm-branch") { state.branch = state.pendingBranch || state.branch; state.checkout.branch = state.branch; changeView("profile", false); toast(state.branch); }
    else if (action === "sort") showSortModal();
    else if (action === "set-sort") { state.sort = target.dataset.sort; closeModal(); render(); }
    else if (action === "add-address") showAddressModal();
    else if (action === "delete-address") { state.addresses.splice(Number(target.dataset.index), 1); render(); }
    else if (action === "close-modal") closeModal();
    else if (action === "backdrop-close" && target === event.target) closeModal();
    else if (action === "remove-promo") { state.promoCode = ""; state.promoDiscount = 0; closeModal(); render(); }
    else if (action === "select-language") showLanguageModal();
  });

  document.addEventListener("submit", event => {
    const form = event.target;
    if (form.id === "search-form") {
      event.preventDefault();
      state.query = String(new FormData(form).get("query") || "").trim();
      state.category = "all";
      changeView("catalog");
    } else if (form.id === "checkout-form") {
      event.preventDefault();
      placeDemoOrder(form);
    } else if (form.id === "account-form" || form.id === "modal-account-form") {
      event.preventDefault();
      const data = new FormData(form);
      state.profile = { name: String(data.get("name") || "").trim(), phone: String(data.get("phone") || "").trim() };
      closeModal();
      render();
      toast(t("save"));
    } else if (form.id === "address-form") {
      event.preventDefault();
      const data = new FormData(form);
      state.addresses.push({ name: String(data.get("name")).trim(), address: String(data.get("address")).trim() });
      closeModal();
      render();
    } else if (form.id === "promo-form") {
      event.preventDefault();
      const data = new FormData(form);
      const code = String(data.get("code") || "").trim().toUpperCase();
      if (code === "SHIRIN10") {
        state.promoCode = code;
        state.promoDiscount = Math.round(subtotal() * .1);
        closeModal();
        render();
        toast(t("promoApplied"));
      } else {
        const error = form.querySelector("#promo-error");
        if (error) error.textContent = t("invalidPromo");
      }
    }
  });

  document.addEventListener("input", event => {
    if (event.target.id === "search-input") {
      const form = event.target.closest("form");
      if (form) form.dataset.dirty = "true";
    }
  });
  document.addEventListener("change", event => {
    if (state.view === "checkout") saveCheckoutDraft();
  });
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && modalRoot.innerHTML) closeModal();
  });

  render();
})();