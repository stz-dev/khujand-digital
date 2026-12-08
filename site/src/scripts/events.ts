import { admin, currentUser, errorText, eventStats, joinEvent, myId, photoUrl, type EventItem, type EventStat } from "./api.ts";
import { reportButton } from "./report.ts";
import { formatDateTime, h, link, routeUrl, toast } from "./ui.ts";

/** «Сегодня», «Завтра» или «Через N дн.» по времени Худжанда. */
function whenLabel(iso: string): string | undefined {
  const day = (t: number) => Math.floor((t + 5 * 3600_000) / 86400_000);
  const diff = day(Date.parse(iso)) - day(Date.now());
  if (diff < 0) return Date.parse(iso) > Date.now() - 6 * 3600_000 ? "Идёт сейчас" : undefined;
  return diff === 0 ? "Сегодня" : diff === 1 ? "Завтра" : diff < 7 ? `Через ${diff} дн.` : undefined;
}

/** Сколько участвует и кнопка «Участвовать». */
function participation(event: EventItem, stat: EventStat, past: boolean): HTMLElement {
  const count = h("strong", { class: "going" });
  const joined = h("strong", {}, "✓ Вы участвуете");
  const button = h("button", { class: "button button--small", type: "button" });
  const paint = () => {
    count.textContent = past ? `Участвовало: ${stat.count}` : `Участвуют: ${stat.count}`;
    joined.hidden = past || !stat.going;
    button.textContent = stat.going ? "Отменить участие" : "Участвовать";
    button.classList.toggle("button--ghost", stat.going);
  };
  button.addEventListener("click", async () => {
    if (!currentUser()) { location.href = link(`account/?next=${encodeURIComponent(link(`events/?id=${event.id}`))}`); return; }
    button.disabled = true;
    try { Object.assign(stat, await joinEvent(event.id, !stat.going)); paint(); }
    catch (err) { toast(errorText(err)); }
    button.disabled = false;
  });
  paint();
  return h("div", { class: "row" }, joined, !past && button, count);
}

/** Карточки вместе с числом участников. Без счётчиков, если сервер их не отдаёт. */
export async function eventCards(list: EventItem[], asAdmin = false, past = false): Promise<HTMLElement[]> {
  const stats = await eventStats(list.map((e) => e.id)).catch(() => new Map<string, EventStat>());
  return list.map((e) => eventCard(e, asAdmin, past, stats.get(e.id)));
}

export function eventCard(event: EventItem, asAdmin = false, past = false, stat?: EventStat): HTMLElement {
  const own = !!event.author && event.author === myId();
  const soon = !past && whenLabel(event.starts_at);
  return h("article", { class: past ? "panel stack reveal event event--past" : "panel stack reveal event", id: `event-${event.id}` },
    h("span", { class: "cover cover--event" },
      h("img", { src: photoUrl(event.photo) ?? link("art/learn.svg"), alt: "", loading: "lazy", width: 400, height: 300 }),
      h("span", { class: "cover__label" }, event.photo ? "Фото от жителя" : "Иллюстрация")),
    h("span", { class: "row event__when" },
      h("span", { class: past ? "demo demo--past" : "demo" }, formatDateTime(event.starts_at)),
      soon && h("span", { class: "demo demo--soon" }, soon),
      event.visibility === "private" && h("span", { class: "demo demo--private" }, "🔒 Для друзей"),
      past && h("span", { class: "muted" }, "Прошло")),
    h("h3", { "data-no-i18n": true }, event.title),
    h("span", { class: "muted", "data-no-i18n": true }, event.place_name),
    event.description && h("span", { "data-no-i18n": true }, event.description),
    event.contact && h("span", { class: "muted" }, `Контакт: ${event.contact}`),
    stat && participation(event, stat, past),
    h("div", { class: "row" },
      !past && event.lat != null && event.lng != null && h("a", {
        class: "button button--small button--ghost", href: routeUrl({ lat: event.lat, lng: event.lng }, event.title),
      }, "Маршрут"),
      !asAdmin && !past && own &&
        h("a", { class: "button button--small button--ghost", href: link(`events/add/?edit=${event.id}`) }, event.visibility === "private" ? "Изменить и пригласить" : "Изменить"),
      !asAdmin && !own && reportButton("event", event.id),
      asAdmin && h("a", { class: "button button--small", href: link(`events/add/?admin=${event.id}`) }, "Изменить (админ)"),
      asAdmin && h("button", { class: "button button--small button--danger", type: "button", onclick: async (e: Event) => {
        const card = (e.currentTarget as HTMLElement).closest("article");
        if (!confirm(`Удалить событие «${event.title}» навсегда?`)) return;
        try { await admin.deleteEvent(event.id); card?.remove(); toast("Событие удалено."); }
        catch (err) { toast(errorText(err)); }
      } }, "Удалить"),
    ),
  );
}
