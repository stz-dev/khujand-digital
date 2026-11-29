// Общие помощники страниц. Пользовательский текст вставляется только как текст.
import { publishedPlaces } from "./api.ts";
import { demoPlaces } from "./demo.ts";
import { staleAfterDays, type Place, type Point } from "./search.ts";

export const base = import.meta.env.BASE_URL.replace(/\/?$/, "/");
export const link = (path: string) => base + path;

type Child = Node | string | false | null | undefined;
export function h<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  props: Record<string, unknown> = {},
  ...children: Child[]
): HTMLElementTagNameMap[K] {
  const el = document.createElement(tag);
  for (const [name, value] of Object.entries(props)) {
    if (value === undefined || value === false || value === null) continue;
    if (name.startsWith("on")) el.addEventListener(name.slice(2), value as EventListener);
    else if (name === "class") el.className = String(value);
    else el.setAttribute(name, value === true ? "" : String(value));
  }
  el.append(...(children.filter(Boolean) as (Node | string)[]));
  return el;
}

export const $ = <T extends Element = HTMLElement>(selector: string) => document.querySelector(selector) as T;

export async function loadPlaces(): Promise<Place[]> {
  const [osm, users] = await Promise.all([
    fetch(link("data/places.json")).then((r) => {
      if (!r.ok) throw new Error("data");
      return r.json();
    }),
    // Недоступный сервер заявок не должен прятать остальные места.
    publishedPlaces().catch(() => []),
  ]);
  return [...demoPlaces, ...users, ...osm.places.map((p: Place) => ({ ...p, source: "osm" }))];
}

export const formatDate = (iso: string) => new Date(iso).toLocaleDateString("ru-RU", { timeZone: "Asia/Dushanbe" });
export const formatDateTime = (iso: string) =>
  new Date(iso).toLocaleString("ru-RU", { timeZone: "Asia/Dushanbe", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" });

export function badge(p: Place): HTMLElement {
  const stale = p.checkedAt && Date.now() - Date.parse(p.checkedAt) > staleAfterDays * 86400_000;
  const [cls, text] = stale
    ? ["badge--stale", "◷ Информация могла устареть"]
    : {
        owner: ["badge--owner", "✓ Подтверждено владельцем"],
        editor: ["badge--editor", "⛨ Проверено редакцией"],
        user: ["badge--user", "✓ Одобрено жителями"],
        osm: ["badge--osm", "Из OpenStreetMap, редакцией не проверено"],
      }[p.source];
  return h("span", { class: `badge ${cls}` }, text);
}

export const priceText = (p: Place) => (p.avgPrice ? `≈ ${p.avgPrice} сомони` : "Цена неизвестна");
export const routeUrl = (p: Point) => `https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}`;

export function rating(p: Place): string {
  const list = p.reviews ?? [];
  if (!list.length) return "Пока нет оценок";
  const average = list.reduce((s, r) => s + r[0], 0) / list.length;
  return `★ ${average.toFixed(1)}, отзывов: ${list.length}${list.length < 3 ? " (мало оценок)" : ""}`;
}

export function card(p: Place, extra: { distance?: number; reason?: string } = {}): HTMLElement {
  return h("a", { class: "card", href: link(`place/?id=${encodeURIComponent(p.id)}`) },
    h("span", { class: `card__art art--${p.category}`, "aria-hidden": "true" }),
    h("span", { class: "card__body" },
      p.isDemo && h("span", { class: "demo" }, "Демо-пример"),
      h("strong", { class: "card__title" }, p.name),
      h("span", { class: "muted" }, [p.typeLabel, priceText(p), extra.distance !== undefined ? `${extra.distance.toFixed(1)} км` : ""].filter(Boolean).join(" · ")),
      (p.description || p.address) && h("span", { class: "one-line" }, p.description || p.address || ""),
      extra.reason && h("span", { class: "reason" }, `Почему подходит: ${extra.reason}`),
      h("span", { class: "muted" }, rating(p)),
      badge(p),
      h("span", { class: "muted" }, p.checkedAt ? `Информация подтверждена: ${formatDate(p.checkedAt)}` : "Дата подтверждения неизвестна"),
    ),
  );
}

export function locate(): Promise<Point> {
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) return reject(new Error("Браузер не умеет определять место."));
    navigator.geolocation.getCurrentPosition(
      (p) => resolve({ lat: p.coords.latitude, lng: p.coords.longitude }),
      (e) => reject(new Error(e.code === e.PERMISSION_DENIED
        ? "Доступ к местоположению запрещён. Разрешите его в настройках браузера."
        : "Не получилось определить, где вы.")),
      { enableHighAccuracy: true, timeout: 15000 },
    );
  });
}

export function toast(text: string) {
  const box = $("#toast");
  box.textContent = text;
  box.classList.add("toast--on");
  clearTimeout(Number(box.dataset.timer));
  box.dataset.timer = String(setTimeout(() => box.classList.remove("toast--on"), 5000));
}
