import type { Metadata, Viewport } from "next";
import { SessionProvider } from "@/components/session";
import { ToastProvider } from "@/components/ui";
import "./globals.css";

export const metadata: Metadata = {
  title: "Tort House boshqaruvi",
  description: "Tort House ilovasi uchun buyurtmalar va mahsulotlar boshqaruvi",
  robots: { index: false, follow: false },
  icons: { icon: "/assets/images/logo_icon_burgundy.png" },
};

export const viewport: Viewport = {
  themeColor: "#66001e",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="uz">
      <body>
        <ToastProvider>
          <SessionProvider>{children}</SessionProvider>
        </ToastProvider>
      </body>
    </html>
  );
}
