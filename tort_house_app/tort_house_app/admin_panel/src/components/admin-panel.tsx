"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { type ReactNode, useEffect, useState } from "react";
import { BranchesSection } from "@/components/branches-section";
import { CategoriesSection } from "@/components/categories-section";
import { CloposSection } from "@/components/clopos-section";
import { BannersSection, PromosSection } from "@/components/content-sections";
import { DashboardSection } from "@/components/dashboard-section";
import { OrderAlarm, testSignal } from "@/components/order-alarm";
import { OrdersSection } from "@/components/orders-section";
import { ProductsSection } from "@/components/products-section";
import { RecommendationsSection } from "@/components/recommendations-section";
import { useSession } from "@/components/session";
import { SettingsSection } from "@/components/settings-section";
import { Icon } from "@/components/ui";
import { asset } from "@/lib/asset";
import { type Section, sections } from "@/lib/sections";

// Increase by 0.1 for each admin update published to GitHub.
const ADMIN_VERSION = "1.4";

const views: Record<Section, () => ReactNode> = {
  dashboard: () => <DashboardSection />,
  orders: () => <OrdersSection />,
  products: () => <ProductsSection />,
  categories: () => <CategoriesSection />,
  recommendations: () => <RecommendationsSection />,
  branches: () => <BranchesSection />,
  clopos: () => <CloposSection />,
  banners: () => <BannersSection />,
  promos: () => <PromosSection />,
  settings: () => <SettingsSection />,
};

export function AdminPanel({ section }: { section: Section }) {
  const router = useRouter();
  const { status, login, problem, retry, signOut, newOrders, sound, setSound } = useSession();
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    if (status === "guest") router.replace("/login/");
  }, [status, router]);

  if (status === "loading" || status === "guest") {
    return <div className="loading full">Yuklanmoqda…</div>;
  }

  if (status === "denied" || status === "offline") {
    return (
      <main className="login-page">
        <div className="login-card">
          <h1>{status === "denied" ? "Ruxsat yo‘q" : "Ulanib bo‘lmadi"}</h1>
          <p>
            {status === "denied"
              ? `«${login}» hisobi adminlar ro‘yxatida yo‘q. Boshqa hisob bilan kiring.`
              : problem}
          </p>
          {status === "offline" && (
            <button type="button" className="button primary" onClick={retry}>Qayta urinish</button>
          )}
          <button type="button" className="button" onClick={() => void signOut()}>Chiqish</button>
        </div>
      </main>
    );
  }

  return (
    <div className="shell">
      <aside className={menuOpen ? "sidebar open" : "sidebar"}>
        <div className="brand">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={asset("/assets/images/logo_icon_gold.png")} alt="" width={42} height={42} />
          <b>Tort House</b>
          <small className="brand-version">Tort_house_app&amp;&amp;admin_v{ADMIN_VERSION}</small>
        </div>
        <nav id="menu" aria-label="Bo‘limlar">
          {sections.map((item) => (
            <Link
              key={item.id}
              href={`/${item.id}/`}
              className={item.id === section ? "nav-link active" : "nav-link"}
              aria-current={item.id === section ? "page" : undefined}
              onClick={() => setMenuOpen(false)}
            >
              <Icon name={item.icon} />
              {item.label}
              {item.id === "orders" && newOrders > 0 && <span className="nav-count">{newOrders}</span>}
            </Link>
          ))}
        </nav>
        <div className="sidebar-foot">
          <button type="button" className="nav-link" onClick={() => setSound(!sound)} aria-pressed={sound}>
            <Icon name={sound ? "bell" : "bellOff"} />
            {sound ? "Signal yoqilgan" : "Signal o‘chirilgan"}
          </button>
          {sound && (
            <button type="button" className="nav-link" onClick={testSignal}>
              <Icon name="play" />
              Signalni sinash
            </button>
          )}
          <button type="button" className="nav-link" onClick={() => void signOut()}>
            <Icon name="logout" />
            Chiqish ({login})
          </button>
        </div>
      </aside>
      {menuOpen && <button type="button" className="scrim" aria-label="Menyuni yopish" onClick={() => setMenuOpen(false)} />}
      <div className="workspace">
        <header className="mobile-bar">
          <button
            type="button"
            className="icon-button"
            aria-label="Menyu"
            aria-expanded={menuOpen}
            aria-controls="menu"
            onClick={() => setMenuOpen(true)}
          >
            <Icon name="menu" />
          </button>
          <b>{sections.find((item) => item.id === section)?.label}</b>
          {newOrders > 0 && (
            <Link href="/orders/" className="nav-count" aria-label={`${newOrders} ta yangi buyurtma`}>
              {newOrders}
            </Link>
          )}
        </header>
        <OrderAlarm />
        <main className="content" key={section}>{views[section]()}</main>
      </div>
    </div>
  );
}
