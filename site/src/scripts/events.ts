import { admin, errorText, myId, photoUrl, type EventItem } from "./api.ts";
import { formatDateTime, h, link, routeUrl, toast } from "./ui.ts";

/** «Сегодня», «Завтра» или «Через N дн.» по времени Худжанда. */
function whenLabel(iso: string): string | undefined {
  const day = (t: number) => Math.floor((t + 5 * 3600_000) / 86400_000);
  const diff = day(Date.parse(iso)) - day(Date.now());
  if (diff < 0) return Date.parse(iso) > Date.now() - 6 * 3600_000 ? "Идёт сейчас" : undefined;
  return diff === 0 ? "Сегодня" : diff === 1 ? "Завтра" : diff < 7 ? `Через ${diff} дн.` : undefined;
}

export function eventCard(event: EventItem, asAdmin = false, past = false): HTMLElement {
  const soon = !past && whenLabel(event.starts_at);
  return h("article", { class: past ? "panel stack reveal event event--past" : "panel stack reveal event" },
    h("span", { class: "cover cover--event" },
      h("img", { src: photoUrl(event.photo) ?? link("art/learn.svg"), alt: "", loading: "lazy", width: 400, height: 300 }),
      h("span", { class: "cover__label" }, event.photo ? "Фото от жителя" : "Иллюстрация")),
    h("span", { class: "row event__when" },
      h("span", { class: past ? "demo demo--past" : "demo" }, formatDateTime(event.starts_at)),
      soon && h("span", { class: "demo demo--soon" }, soon),
      past && h("span", { class: "muted" }, "Прошёл")),
    h("h3", { "data-no-i18n": true }, event.title),
    h("span", { class: "muted", "data-no-i18n": true }, event.place_name),
    event.description && h("span", { "data-no-i18n": true }, event.description),
    h("div", { class: "row" },
      !past && event.lat != null && event.lng != null && h("a", {
        class: "button button--small button--ghost", href: routeUrl({ lat: event.lat, lng: event.lng }, event.title),
      }, "Маршрут"),
      !asAdmin && !past && !!event.author && event.author === myId() &&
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
