import { useSyncExternalStore } from "react";

/** Diskdagi faylda server yo‘q, shuning uchun sahifa manzili `#` dan keyin turadi. */
export const toHash = (path: string) => `#${path}`;

function current() {
  return window.location.hash.slice(1) || "/";
}

function listen(callback: () => void) {
  window.addEventListener("hashchange", callback);
  return () => window.removeEventListener("hashchange", callback);
}

export const usePathname = () => useSyncExternalStore(listen, current);

const router = {
  push(path: string) {
    window.location.hash = path;
  },
  replace(path: string) {
    window.location.replace(toHash(path));
  },
};

export const useRouter = () => router;
