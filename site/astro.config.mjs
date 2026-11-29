import { existsSync, readFileSync } from "node:fs";
import { defineConfig } from "astro/config";

// config/public.json — открытые значения (в git).
// secrets.json — ключ Gemini только на этом компьютере (не в git).
for (const file of ["../config/public.json", "../secrets.json"]) {
  const url = new URL(file, import.meta.url);
  if (!existsSync(url)) continue;
  const values = JSON.parse(readFileSync(url, "utf8"));
  for (const name of ["SUPABASE_URL", "SUPABASE_ANON_KEY", "GEMINI_API_KEY", "GEMINI_MODEL"]) {
    if (values[name]) process.env[`PUBLIC_${name}`] = values[name];
  }
}

export default defineConfig({
  site: "https://stz-dev.github.io",
  base: "/khujand-digital",
  trailingSlash: "always",
});
