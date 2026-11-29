import { admin, errorText, myId, photoUrl, type EventItem } from "./api.ts";
import { formatDateTime, h, link, routeUrl, toast } from "./ui.ts";

export function eventCard(event: EventItem, asAdmin = false): HTMLElement {
  return h("article", { class: "panel stack reveal" },
    h("span", { class: "cover cover--event" },
      h("img", { src: photoUrl(event.photo) ?? link("art/learn.svg"), alt: "", loading: "lazy", width: 400, height: 300 }),
      h("span", { class: "cover__label" }, event.photo ? "Фото от жителя" : "Иллюстрация")),
    h("span", { class: "demo" }, formatDateTime(event.starts_at)),
    h("h3", { "data-no-i18n": true }, event.title),
    h("span", { class: "muted", "data-no-i18n": true }, event.place_name),
    event.description && h("span", { "data-no-i18n": true }, event.description),
    h("div", { class: "row" },
      event.lat != null && event.lng != null && h("a", {
        class: "button button--small button--ghost", target: "_blank", rel: "noopener",
        href: routeUrl({ lat: event.lat, lng: event.lng }),
      }, "Маршрут"),
      !asAdmin && !!event.author && event.author === myId() &&
        h("a", { class: "button button--small button--ghost", href: link(`events/add/?edit=${event.id}`) }, "Изменить"),
      asAdmin && h("a", { class: "button button--small", href: link(`events/add/?admin=${event.id}`) }, "Изменить (админ)"),
      asAdmin && h("button", { class: "button button--small button--danger", type: "button", onclick: async (e: Event) => {
        const card = (e.currentTarget as HTMLElement).closest("article");
        if (!confirm(`Удалить ивент «${event.title}» навсегда?`)) return;
        try { await admin.deleteEvent(event.id); card?.remove(); toast("Ивент удалён."); }
        catch (err) { toast(errorText(err)); }
      } }, "Удалить"),
    ),
  );
}
