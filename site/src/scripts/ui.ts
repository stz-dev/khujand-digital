// Общие помощники страниц. Пользовательский текст вставляется только как текст.
import { cardChecks, hiddenCards, publishedPlaces, ratings } from "./api.ts";
import { merge } from "./merge.ts";
import { staleAfterDays, type Place, type Point } from "./search.ts";
import { socialLinks } from "./social.ts";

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

const json = (path: string) =>
  fetch(link(path)).then((r) => {
    if (!r.ok) throw new Error("data");
    return r.json();
  });

let placesOnce: Promise<Place[]> | undefined;
/** Каталог загружается один раз на страницу, даже если его просят несколько частей. */
export function loadPlaces(): Promise<Place[]> {
  placesOnce ??= fetchPlaces().catch((e) => { placesOnce = undefined; throw e; });
  return placesOnce;
}

const serverCache = "server-cache-v1";

/**
 * Ответ сервера, но не дольше 4 секунд: при медленном интернете места
 * показываются сразу с прошлым ответом, а свежий запоминается на следующий раз.
 */
function soft<T>(name: string, request: Promise<T>, empty: T): Promise<T> {
  let saved: Record<string, unknown> = {};
  try { saved = JSON.parse(localStorage.getItem(serverCache) ?? "{}"); } catch { /* пусто */ }
  const last = (saved[name] as T | undefined) ?? empty;
  const fresh = request.then((value) => {
    try {
      const now = JSON.parse(localStorage.getItem(serverCache) ?? "{}");
      localStorage.setItem(serverCache, JSON.stringify({ ...now, [name]: value }));
    } catch { /* память браузера заполнена */ }
    return value;
  }, () => last);
  return Promise.race([fresh, new Promise<T>((done) => setTimeout(() => done(last), 4000))]);
}

async function fetchPlaces(): Promise<Place[]> {
  const [curated, osm, users, hidden, scores, checks] = await Promise.all([
    json("data/curated.json"),
    json("data/places.json"),
    // Недоступный или медленный сервер заявок не должен прятать остальные места.
    soft("places", publishedPlaces(), [] as Awaited<ReturnType<typeof publishedPlaces>>),
    soft("hidden", hiddenCards(), [] as string[]),
    soft("ratings", ratings(), {} as Record<string, [number, number]>),
    soft("checks", cardChecks(), {} as Record<string, string>),
  ]);
  return merge([...curated.places, ...osm.places.map((p: Place) => ({ ...p, source: "osm", dataDate: osm.fetchedAt }))], users, hidden)
    .map((p) => {
      const scored = scores[p.id] ? { ...p, score: scores[p.id] } : p;
      // Отметка команды ставится только после настоящей проверки в админ-панели.
      return checks[p.id] ? { ...scored, checkedAt: checks[p.id], checkedBy: "team" as const } : scored;
    });
}

const artFor = { food: "food", coffee: "coffee", friends: "cafe", shop: "shop", service: "service", space: "cowork" };

/** Фото пользователя или тематическая иллюстрация с подписью. */
export function cover(p: Pick<Place, "photo" | "art" | "category">, className = "cover"): HTMLElement {
  return h("span", { class: className },
    h("img", { src: p.photo ?? link(`art/${p.art ?? artFor[p.category]}.svg`), alt: "", loading: "lazy", width: 400, height: 300 }),
    h("span", { class: "cover__label" }, p.photo ? "Фото от жителя" : "Иллюстрация"));
}

export const formatDate = (iso: string) => new Date(iso).toLocaleDateString("ru-RU", { timeZone: "Asia/Dushanbe" });
export const formatDateTime = (iso: string) =>
  new Date(iso).toLocaleString("ru-RU", { timeZone: "Asia/Dushanbe", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" });

export function badge(p: Place): HTMLElement {
  const stale = p.checkedAt && Date.now() - Date.parse(p.checkedAt) > staleAfterDays * 86400_000;
  if (p.source === "user" && p.verified === false) return h("span", { class: "badge badge--new" }, "? Не проверено");
  if (p.checkedBy === "team" && !stale) return h("span", { class: "badge badge--editor" }, "⛨ Проверено командой");
  const [cls, text] = stale
    ? ["badge--stale", "◷ Информация могла устареть"]
    : {
        owner: ["badge--owner", "✓ Подтверждено владельцем"],
        editor: ["badge--editor", "⛨ Проверено редакцией"],
        user: ["badge--user", "✓ Проверено жителями"],
        partial: ["badge--stale", "◐ Частично подтверждено"],
        unverified: ["badge--osm", "? Требует дополнительной проверки"],
        osm: ["badge--osm", "Из OpenStreetMap, редакцией не проверено"],
      }[p.source];
  return h("span", { class: `badge ${cls}` }, text);
}

/** Откуда сведения и кто их проверял. Только то, что действительно известно. */
export function trustInfo(p: Place): HTMLElement {
  const origin = p.isDemo ? "Демо-пример, не настоящее место"
    : p.source === "osm" ? `Источник: OpenStreetMap${p.dataDate ? `, выгрузка ${formatDate(p.dataDate)}` : ""}`
    : p.source === "user" ? "Добавлено жителем"
    : p.source === "owner" ? "Сведения от владельца места"
    : "Собрано командой Khujand Digital";
  const check = p.checkedBy === "team" && p.checkedAt ? `Проверено командой ${formatDate(p.checkedAt)}`
    : p.checkedBy === "people" && p.checkedAt ? `Подтверждено голосами жителей ${formatDate(p.checkedAt)}`
    : p.source === "user" && p.verified === false ? "Пока проверила только нейросеть: жители ещё не подтвердили"
    : p.source === "user" ? "Подтверждено жителями"
    : p.checkedAt ? `Информация подтверждена ${formatDate(p.checkedAt)}`
    : "Командой ещё не проверено";
  const extra = (p.sources ?? []).filter((s) => s !== "OpenStreetMap");
  return h("div", { class: "trust" },
    h("strong", {}, "Откуда эти сведения"),
    h("span", {}, origin),
    !!extra.length && h("span", {}, `Дополнено из: ${extra.join(", ")}`),
    h("span", {}, check),
    h("span", { class: "muted small" }, "Нашли ошибку? Нажмите «Сообщить об ошибке» — модератор проверит."));
}

export const socialRow = (p: Place) => {
  const list = socialLinks(p);
  return list.length > 0 && h("div", { class: "row socials" }, ...list.map(([label, href]) =>
    h("a", { class: "button button--small button--ghost", target: "_blank", rel: "noopener nofollow", href }, label)));
};

export const priceText = (p: Place) => (p.avgPrice ? `≈ ${p.avgPrice} сомони` : "Цена неизвестна");
/** Маршрут строится на нашем сайте, без перехода в сторонние карты. */
export const routeUrl = (p: Point, name?: string) =>
  link(`route/?to=${p.lat.toFixed(6)},${p.lng.toFixed(6)}${name ? `&name=${encodeURIComponent(name.slice(0, 80))}` : ""}`);
/** Маршрут к месту без координат: точка ищется по адресу и названию. */
export const routeSearchUrl = (name: string, address?: string) =>
  link(`route/?name=${encodeURIComponent(name.slice(0, 80))}${address ? `&q=${encodeURIComponent(address.slice(0, 120))}` : ""}`);

/** «★★★★☆» по числу от 0 до 5. */
export const stars = (value: number) => "★★★★★".slice(0, Math.round(value)) + "☆☆☆☆☆".slice(Math.round(value));
export const scoreText = (score: [number, number]) => `★ ${Number(score[0]).toFixed(1)} (${score[1]})`;

export function rating(p: Place): string {
  if (p.score) return scoreText(p.score);
  const list = p.reviews ?? [];
  if (!list.length) return "Пока нет оценок";
  const average = list.reduce((s, r) => s + r[0], 0) / list.length;
  return `★ ${average.toFixed(1)}, отзывов: ${list.length}${list.length < 3 ? " (мало оценок)" : ""}`;
}

export function card(p: Place, extra: { distance?: number; reason?: string; ai?: boolean; index?: number } = {}): HTMLElement {
  return h("a", { class: extra.ai ? "card card--ai reveal" : "card reveal", style: `--i:${Math.min(extra.index ?? 0, 8)}`, href: link(`place/?id=${encodeURIComponent(p.id)}`) },
    cover(p),
    h("span", { class: "card__body" },
      extra.ai && h("span", { class: "ai-badge" }, "✨ Рекомендует ИИ"),
      h("strong", { class: "card__title", "data-no-i18n": true }, p.name),
      h("span", { class: "muted" }, [p.typeLabel, p.avgPrice ? priceText(p) : "", extra.distance !== undefined ? `${extra.distance.toFixed(1)} км` : ""].filter(Boolean).join(" · ")),
      p.description && h("span", { class: "two-lines" }, p.description),
      h("span", { class: "muted" }, p.address ? `${p.address}${p.addressNote ? " (уточняется)" : ""}` : "Адрес неизвестен"),
      extra.reason && h("span", { class: "reason" }, `Почему подходит: ${extra.reason}`),
      (p.score || p.reviews) && h("span", { class: p.score ? "score" : "muted" }, rating(p)),
      badge(p),
      p.checkedAt && h("span", { class: "muted" }, `Информация подтверждена: ${formatDate(p.checkedAt)}`),
    ),
  );
}

export function locate(): Promise<Point & { accuracy?: number }> {
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) return reject(new Error("Браузер не умеет определять место."));
    navigator.geolocation.getCurrentPosition(
      (p) => resolve({ lat: p.coords.latitude, lng: p.coords.longitude, accuracy: p.coords.accuracy }),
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

/** Просит войти прямо на странице формы. */
export function loginNotice(): HTMLElement {
  return h("p", { class: "panel" }, "Чтобы добавлять и голосовать, ",
    h("a", { href: link(`account/?next=${encodeURIComponent(location.pathname + location.search)}`) }, "войдите или создайте аккаунт"), ".");
}

/** Поле фото с предпросмотром и отменой: выбранное или уже загруженное можно убрать. */
export function photoField(input: HTMLInputElement) {
  const preview = h("img", { class: "preview", alt: "Выбранное фото", hidden: true });
  const remove = h("button", { class: "button button--small button--ghost", type: "button", hidden: true }, "✕ Убрать фото");
  input.after(preview, remove);
  let saved: { path: string; url: string } | undefined;
  let removed = false;
  const paint = () => {
    const file = input.files?.[0];
    const src = file ? URL.createObjectURL(file) : saved?.url;
    preview.hidden = remove.hidden = !src;
    if (src) preview.src = src;
  };
  input.addEventListener("change", paint);
  remove.addEventListener("click", () => {
    if (input.files?.length) input.value = "";
    else { saved = undefined; removed = true; }
    paint();
  });
  return {
    set(path: string | undefined, url: string | undefined) { saved = path && url ? { path, url } : undefined; paint(); },
    get file() { return input.files?.[0]; },
    get path() { return saved?.path; },
    get removed() { return removed; },
  };
}

/** Кнопка, которая показывает и прячет панель фильтров. Выбор запоминается. */
export function filterToggle(button: HTMLButtonElement, panel: HTMLElement, key: string) {
  let open = false;
  let count = 0;
  try { open = localStorage.getItem(key) === "1"; } catch {}
  const paint = () => {
    panel.hidden = !open;
    button.setAttribute("aria-expanded", String(open));
    button.textContent = `${open ? "✕ Скрыть фильтры" : "⚙ Фильтры"}${count ? ` · ${count}` : ""}`;
  };
  button.addEventListener("click", () => {
    open = !open;
    try { localStorage.setItem(key, open ? "1" : "0"); } catch {}
    paint();
    button.dispatchEvent(new CustomEvent("toggled"));
  });
  paint();
  /** Число включённых фильтров на кнопке. */
  return (active: number) => { count = active; paint(); };
}
