import type { EventItem } from "./api.ts";
import { formatDateTime, h, routeUrl } from "./ui.ts";

export function eventCard(event: EventItem): HTMLElement {
  return h("article", { class: "panel stack" },
    h("span", { class: "demo" }, formatDateTime(event.starts_at)),
    h("h3", {}, event.title),
    h("span", { class: "muted" }, event.place_name),
    event.description && h("span", {}, event.description),
    event.lat != null && event.lng != null && h("a", {
      class: "button button--small button--ghost", target: "_blank", rel: "noopener",
      href: routeUrl({ lat: event.lat, lng: event.lng }),
    }, "Маршрут"),
  );
}
