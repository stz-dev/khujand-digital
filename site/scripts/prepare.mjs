// Копирует места из общей выгрузки, чтобы сайт и приложение брали одни данные.
import { copyFileSync, mkdirSync } from "node:fs";

const root = new URL("../", import.meta.url);
mkdirSync(new URL("public/data/", root), { recursive: true });
copyFileSync(new URL("../assets/data/places_osm.json", root), new URL("public/data/places.json", root));
