// Несколько мест из OpenStreetMap, сведения о которых стоит перепроверить.
// Набор меняется каждый день и по кнопке (как lib/widgets/check_places.dart).
import type { Place } from "./search.ts";
import { $, h, link } from "./ui.ts";

const count = 3;

export function checkPlaces(places: Place[]) {
  const list = places.filter((p) => p.source === "osm" && p.address);
  if (!list.length) return;
  let page = Math.floor((Date.now() - Date.UTC(2026, 0, 1)) / 86400_000);
  const paint = () => {
    // Шаг 37 разносит соседние по списку (одинаковые) места по разным дням.
    const shown = new Set(Array.from({ length: count }, (_, i) => list[(page * count + i) * 37 % list.length]));
    $("#verify-list").replaceChildren(...[...shown].map((p) =>
      h("a", { class: "panel stack plain", href: link(`place/?id=${encodeURIComponent(p.id)}`) },
        h("strong", { "data-no-i18n": true }, p.name),
        h("span", { class: "muted" }, p.typeLabel),
        h("span", { class: "muted" }, p.address!))));
  };
  $("#verify-more").addEventListener("click", () => { page++; paint(); });
  paint();
  $("#verify").hidden = false;
}
