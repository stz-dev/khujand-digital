// Копирует общие данные и иллюстрации, чтобы сайт и приложение брали одно и то же.
import { copyFileSync, cpSync, mkdirSync } from "node:fs";

const root = new URL("../", import.meta.url);
mkdirSync(new URL("public/data/", root), { recursive: true });
copyFileSync(new URL("../assets/data/places_osm.json", root), new URL("public/data/places.json", root));
copyFileSync(new URL("../assets/data/places_curated.json", root), new URL("public/data/curated.json", root));
cpSync(new URL("../assets/art/", root), new URL("public/art/", root), { recursive: true });
