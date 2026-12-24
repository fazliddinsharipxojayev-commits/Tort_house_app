import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // `npm run build` tayyor saytni `out` papkasiga yozadi: uni istalgan
  // hostingga (masalan, Netlify) shunchaki yuklash kifoya, server kerak emas.
  output: "export",
  trailingSlash: true,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
