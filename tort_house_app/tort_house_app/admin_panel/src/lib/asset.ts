declare global {
  interface Window {
    __TH_ASSETS?: Record<string, string>;
  }
}

/** Bitta faylga yig‘ilgan panelda rasmlar faylning o‘zida turadi, saytda esa `public` papkasida. */
export function asset(path: string) {
  return (typeof window !== "undefined" && window.__TH_ASSETS?.[path]) || path;
}
