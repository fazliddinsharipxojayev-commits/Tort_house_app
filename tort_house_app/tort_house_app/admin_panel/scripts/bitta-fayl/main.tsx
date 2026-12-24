import { useEffect } from "react";
import { createRoot } from "react-dom/client";
import LoginPage from "@/app/login/page";
import Home from "@/app/page";
import { AdminPanel } from "@/components/admin-panel";
import { SessionProvider } from "@/components/session";
import { ToastProvider } from "@/components/ui";
import { sections } from "@/lib/sections";
import { usePathname } from "./navigation";

function App() {
  const page = usePathname().replaceAll("/", "");
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [page]);
  const section = sections.find((item) => item.id === page);
  if (section) return <AdminPanel section={section.id} />;
  return page === "login" ? <LoginPage /> : <Home />;
}

createRoot(document.getElementById("root")!).render(
  <ToastProvider>
    <SessionProvider>
      <App />
    </SessionProvider>
  </ToastProvider>,
);
