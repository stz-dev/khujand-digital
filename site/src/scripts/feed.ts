// Лента «Сегодня в Худжанде»: ближайшие события, свежие истории и фото мест, новые места.
import { historyFeed, photoFeed, photoUrl, type EventItem, type UserPlace } from "./api.ts";
import type { Place } from "./search.ts";
import { formatDate, formatDateTime, h, link } from "./ui.ts";

interface Entry { kind: string; title: string; text?: string; own?: boolean; when: string; date: number; image: string; href: string; unchecked?: boolean }

const place = (id: string) => link(`place/?id=${encodeURIComponent(id)}`);
const art = (p: Place) => p.photo ?? link(`art/${p.art ?? { food: "food", coffee: "coffee", friends: "cafe", shop: "shop", service: "service", space: "cowork" }[p.category]}.svg`);

function row(e: Entry, index: number): HTMLElement {
  return h("a", { class: "feed__item reveal", style: `--i:${Math.min(index, 8)}`, href: e.href },
    h("img", { src: e.image, alt: "", loading: "lazy", width: 96, height: 96 }),
    h("span", { class: "feed__body" },
      h("span", { class: "feed__top" }, h("span", { class: "feed__kind" }, e.kind), h("span", { class: "muted" }, e.when)),
      h("strong", { "data-no-i18n": true }, e.title),
      e.text && h("span", { class: "two-lines", "data-no-i18n": true }, e.text),
      e.unchecked && h("span", { class: "badge badge--new" }, "? Не проверено")));
}

export async function todayFeed(box: HTMLElement, places: Promise<Place[]>, events: Promise<EventItem[]>, users: Promise<UserPlace[]>) {
  // Каждый источник отдельный: недоступный не прячет остальные.
  const [catalog, soon, history, photos, added] = await Promise.all([
    places.catch(() => [] as Place[]), events.catch(() => [] as EventItem[]),
    historyFeed().catch(() => []), photoFeed().catch(() => []), users.catch(() => [] as UserPlace[]),
  ]);
  const byId = new Map(catalog.map((p) => [p.id, p]));
  const first: Entry[] = soon.slice(0, 3).map((e) => ({
    kind: "Событие", title: e.title, text: e.place_name, when: formatDateTime(e.starts_at), date: Date.parse(e.starts_at),
    image: photoUrl(e.photo) ?? link("art/learn.svg"), href: link(`events/?id=${e.id}`),
  }));
  const rest: Entry[] = [];
  for (const item of history) {
    const p = byId.get(item.card);
    if (!p) continue;
    rest.push({ kind: "История", title: p.name, text: item.text, when: formatDate(item.date), date: Date.parse(item.date),
      image: photoUrl(item.path) ?? art(p), href: `${place(p.id)}#history`, unchecked: !item.verified });
  }
  const seen = new Set<string>();
  for (const item of photos) {
    const p = byId.get(item.card);
    // Несколько снимков одного места занимают одну строку.
    if (!p || seen.has(p.id)) continue;
    seen.add(p.id);
    rest.push({ kind: "Новое фото", title: p.name, text: p.address, when: formatDate(item.date), date: Date.parse(item.date),
      image: photoUrl(item.path)!, href: place(p.id) });
  }
  for (const p of added.filter((p) => p.publishedAt && byId.has(p.id)).slice(-4)) {
    rest.push({ kind: "Новое место", title: p.name, text: p.description ?? p.address, when: formatDate(p.publishedAt!), date: Date.parse(p.publishedAt!),
      image: art(p), href: place(p.id), unchecked: p.verified === false });
  }
  rest.sort((a, b) => b.date - a.date);
  const list = [...first, ...rest.slice(0, 12 - first.length)];
  box.replaceChildren(...(list.length ? list.map(row) : [h("p", { class: "panel" }, "Пока тихо. Добавьте место, фото или историю — и они появятся здесь.")]));
}
