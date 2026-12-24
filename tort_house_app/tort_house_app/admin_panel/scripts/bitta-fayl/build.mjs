// Panelni ikki marta bosib ochiladigan bitta HTML faylga yig‘adi.
// `npm run fayl` avval `out` papkasini yangilaydi, uslublar o‘sha yerdan olinadi.
import { build } from "esbuild";
import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { dirname, extname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "../..");
const envFile = join(root, ".env.local");
if (existsSync(envFile)) process.loadEnvFile(envFile);
const types = { ".jpg": "image/jpeg", ".png": "image/png", ".ttf": "font/ttf" };

const files = (folder) =>
  readdirSync(folder, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map((entry) => join(entry.parentPath, entry.name));

const assets = {};
for (const folder of ["assets", "fonts"]) {
  for (const file of files(join(root, "public", folder))) {
    const path = file.slice(join(root, "public").length).replaceAll("\\", "/");
    assets[path] = `data:${types[extname(file)]};base64,${readFileSync(file).toString("base64")}`;
  }
}

const css = files(join(root, "out/_next/static"))
  .filter((file) => file.endsWith(".css"))
  .map((file) => readFileSync(file, "utf8"))
  .join("\n")
  .replace(/url\((["']?)(\/(?:assets|fonts)\/[^"')]+)\1\)/g, (_, __, path) => {
    if (!assets[path]) throw new Error(`Fayl topilmadi: ${path}`);
    return `url("${assets[path]}")`;
  });

const { outputFiles } = await build({
  entryPoints: [join(here, "main.tsx")],
  bundle: true,
  minify: true,
  write: false,
  outdir: join(root, "out"),
  format: "iife",
  target: "es2020",
  jsx: "automatic",
  charset: "utf8",
  tsconfig: join(root, "tsconfig.json"),
  alias: { "next/link": join(here, "link.tsx"), "next/navigation": join(here, "navigation.ts") },
  loader: { ".css": "empty" },
  define: {
    "process.env.NODE_ENV": '"production"',
    "process.env.NEXT_PUBLIC_SUPABASE_URL": JSON.stringify(process.env.NEXT_PUBLIC_SUPABASE_URL ?? ""),
    "process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY": JSON.stringify(process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? ""),
  },
});

const safe = (code) => code.replaceAll("</script", "<\\/script");
const images = Object.fromEntries(Object.entries(assets).filter(([path]) => path.startsWith("/assets/")));

const html = `<!doctype html>
<html lang="uz">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<meta name="theme-color" content="#66001e">
<title>Tort House boshqaruvi</title>
<link rel="icon" href="${assets["/assets/images/logo_icon_burgundy.png"]}">
<style>${css}</style>
</head>
<body>
<div id="root"><div class="loading full">Yuklanmoqda…</div></div>
<script>window.__TH_ASSETS=${safe(JSON.stringify(images))}</script>
<script>${safe(outputFiles.find((file) => file.path.endsWith(".js")).text)}</script>
</body>
</html>
`;

const target = join(root, "Tort_House_admin.html");
writeFileSync(target, html);
console.log(`${target}: ${(html.length / 1e6).toFixed(1)} MB`);
