import { myId, photoUrl, type EventItem } from "./api.ts";
import { formatDateTime, h, link, routeUrl } from "./ui.ts";

export function eventCard(event: EventItem): HTMLElement {
  return h("article", { class: "panel stack" },
    h("span", { class: "cover cover--event" },
      h("img", { src: photoUrl(event.photo) ?? link("art/learn.svg"), alt: "", loading: "lazy", width: 400, height: 300 }),
      h("span", { class: "cover__label" }, event.photo ? "Фото от жителя" : "Иллюстрация")),
    h("span", { class: "demo" }, formatDateTime(event.starts_at)),
    h("h3", {}, event.title),
    h("span", { class: "muted" }, event.place_name),
    event.description && h("span", {}, event.description),
    h("div", { class: "row" },
      event.lat != null && event.lng != null && h("a", {
        class: "button button--small button--ghost", target: "_blank", rel: "noopener",
        href: routeUrl({ lat: event.lat, lng: event.lng }),
      }, "Маршрут"),
      !!event.author && event.author === myId() &&
        h("a", { class: "button button--small button--ghost", href: link(`events/add/?edit=${event.id}`) }, "Изменить"),
    ),
  );
}
