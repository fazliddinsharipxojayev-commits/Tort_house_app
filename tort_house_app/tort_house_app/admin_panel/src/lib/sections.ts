export const sections = [
  { id: "dashboard", label: "Bugun", icon: "home" },
  { id: "orders", label: "Buyurtmalar", icon: "orders" },
  { id: "products", label: "Mahsulotlar", icon: "cake" },
  { id: "categories", label: "Kategoriyalar", icon: "grid" },
  { id: "recommendations", label: "Tavsiyalar", icon: "cake" },
  { id: "branches", label: "Filiallar", icon: "store" },
  { id: "clopos", label: "Clopos", icon: "refresh" },
  { id: "banners", label: "Bannerlar", icon: "image" },
  { id: "promos", label: "Aksiyalar", icon: "gift" },
  { id: "settings", label: "Sozlamalar", icon: "settings" },
] as const;

export type Section = (typeof sections)[number]["id"];
