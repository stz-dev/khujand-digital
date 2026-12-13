// Типы и поиск. Та же логика, что в приложении (lib/search.dart).
import { openAt } from "./hours.ts";

export const categories = {
  food: "Поесть",
  coffee: "Выпить кофе",
  friends: "Пойти с друзьями",
  shop: "Магазины",
  service: "Услуги",
  space: "Учёба и коворкинги",
} as const;
export type Category = keyof typeof categories;

export const prices = { low: "Недорого", medium: "Средне", high: "Дорого" } as const;
export type Price = keyof typeof prices;
export const cheapUpTo = 30;
export const mediumUpTo = 80;
export const staleAfterDays = 90;

export const features = {
  friends: "Для компании",
  interior: "Красивый интерьер",
  family: "С детьми",
  outdoor: "Места на улице",
  takeaway: "Навынос",
  wifi: "Wi-Fi",
} as const;
export type Feature = keyof typeof features;

export interface Place {
  id: string;
  name: string;
  category: Category;
  alsoIn?: Category[];
  typeLabel: string;
  address?: string;
  description?: string;
  lat?: number;
  lng?: number;
  phone?: string;
  instagram?: string;
  telegram?: string;
  tiktok?: string;
  whatsapp?: string;
  website?: string;
  /** Средняя оценка жителей и число отзывов. */
  score?: [number, number];
  openingHours?: string;
  /** Подтверждённые часы, минуты от полуночи. */
  hours?: [number, number];
  avgPrice?: number;
  checkedAt?: string;
  /** Кто подтвердил: команда платформы или голоса жителей. */
  checkedBy?: "team" | "people";
  /** Дата выгрузки данных из открытого источника. */
  dataDate?: string;
  source: "owner" | "editor" | "partial" | "unverified" | "user" | "osm";
  /** false: добавлено жителем и ещё не подтверждено людьми. */
  verified?: boolean;
  /** Имя тематической иллюстрации из assets/art. */
  art?: string;
  /** Адрес загруженного пользователем фото и путь в хранилище. */
  photo?: string;
  photoPath?: string;
  sources?: string[];
  addressNote?: string;
  phoneNote?: string;
  /** Номер заявки, если карточку добавил или исправил житель. */
  rowId?: string;
  mine?: boolean;
  isDemo?: boolean;
  tags?: string[];
  features?: Feature[];
  menu?: [string, number][];
  reviews?: [number, string, string][];
}

export type Condition =
  | { type: "category"; value: Category }
  | { type: "price"; value: Price }
  | { type: "feature"; value: Feature }
  | { type: "tag"; value: string }
  | { type: "word"; value: string }
  | { type: "open" };

export const conditionKey = (c: Condition) => (c.type === "open" ? "open" : `${c.type}:${c.value}`);

export function conditionLabel(c: Condition): string {
  switch (c.type) {
    case "category": return categories[c.value];
    case "price": return `Цена: ${prices[c.value].toLowerCase()}`;
    case "feature": return features[c.value];
    case "tag": return c.value;
    case "word": return `«${c.value}»`;
    case "open": return "Открыто сейчас";
  }
}

export const priceStems: Record<string, Price> = { недорог: "low", дешев: "low", бюджет: "low", арзон: "low" };
export const featureStems: Record<string, Feature> = {
  друз: "friends", компани: "friends", красив: "interior", интерьер: "interior", уютн: "interior",
  дет: "family", семь: "family", интернет: "wifi", улиц: "outdoor", навынос: "takeaway", wifi: "wifi", вайфай: "wifi",
};
export const categoryStems: Record<string, Category> = {
  поесть: "food", покушать: "food", кофе: "coffee", кахва: "coffee", магазин: "shop", купить: "shop", услуг: "service", учеб: "space", поучить: "space", учить: "space",
};
export const tagStems: Record<string, string> = {
  самс: "самса", самбус: "самса", самбӯс: "самса", обед: "обед", пообедат: "обед", ужин: "ужин",
  плов: "плов", шашлык: "шашлык", лепешк: "лепешка", чай: "чай", орех: "орехи", сухофрукт: "сухофрукты",
  ремонт: "ремонт", телефон: "телефон", аптек: "аптека", лекарств: "лекарства", стриж: "стрижка",
  парикмах: "парикмахер", одежд: "одежда", обув: "обувь", пицц: "пицца", бургер: "бургер", суши: "суши",
  банк: "банк", заправ: "заправка", автомой: "автомойка", стоматолог: "стоматолог", продукт: "продукты",
  мебел: "мебель", книг: "книги", коворк: "коворкинг", cowork: "коворкинг", мероприят: "мероприятия",
  образован: "образование", обучен: "обучение", технолог: "технологии", технопарк: "технопарк",
};
const nearbyStems = ["рядом", "поблизости", "близко"];
const stopWords = new Set(
  ("с со в во на и а где куда что мне хочу можно пойти сходить вкусно вкусную вкусная вкусный но бы по для мной нами место места найти к сейчас до сомони the a an me i want where now to find in of дар ба ман куҷо ҳозир "
    + "хороший хорошим хорошая хорошее хорошую хорошо лучший лучшие лучшее какой какое какая какие есть провести посидеть время этих эти этой этом этот "
    + "интересные интересное интересный тот там тут очень самый самые good best nice some place places").split(" "),
);

export const normalize = (text: string) => text.toLowerCase().replaceAll("ё", "е");

/** Начала слов, которые дают ложные совпадения («Самсунг», «чайхана», «банкет»). */
const strictStems: Record<string, RegExp> = {
  самс: /^самс(а|у|ы|е|ой|ою|ам|ами|ах)?$/,
  чай: /^ча(й|я|ю|ем|е|и|ев|йку|йка|йок)$/,
  банк: /^банк(а|у|и|е|ом|ов|ам|ами|ах|омат|оматы)?$/,
};

const exactCategories: Record<string, Category> = {
  қаҳва: "coffee", кахва: "coffee", қаҳвахона: "coffee", coffee: "coffee",
  food: "food", eat: "food", хӯрок: "food", ошхона: "food",
  shop: "shop", shops: "shop", мағоза: "shop", мағозаҳо: "shop",
  services: "service", хизматрасонӣ: "service", study: "space", таҳсил: "space",
};

/** Слова, которые понимаются только целиком. */
const exactTags: Record<string, string> = {
  cafe: "кафе", pharmacy: "аптека", дорухона: "аптека", bank: "банк", бонк: "банк", coworking: "коворкинг", bread: "хлеб",
  clothes: "одежда", либос: "одежда", books: "книги", китоб: "книги", pizza: "пицца", burger: "бургер",
  samsa: "самса", somsa: "самса", сомса: "самса", сомсу: "самса", сомсаи: "самса", нон: "хлеб", хлеб: "хлеб", хлеба: "хлеб",
};

const byStem = <T>(stems: Record<string, T>, word: string): T | undefined =>
  Object.entries(stems).find(([stem]) => strictStems[stem]?.test(word) ?? word.startsWith(stem))?.[1];

export interface Parsed { conditions: Condition[]; nearby: boolean }

export function parseQuery(text: string): Parsed {
  const words = normalize(text).replaceAll("wi-fi", "wifi").split(/[^a-zа-яғӣқӯҳҷ0-9]+/).filter(Boolean);
  const found = new Map<string, Condition>();
  let nearby = false;
  const add = (c: Condition) => found.set(conditionKey(c), c);
  // Латинское «coffee» рядом с другими латинскими словами — часть названия.
  const brand = words.some((w) => w === "moose");
  for (const word of words) {
    if (nearbyStems.some((s) => word.startsWith(s))) { nearby = true; continue; }
    if (stopWords.has(word) || /^\d+$/.test(word)) continue;
    if (word.startsWith("открыт")) { add({ type: "open" }); continue; }
    if (brand && word === "coffee") { add({ type: "word", value: word }); continue; }
    if (Object.hasOwn(exactCategories, word)) { add({ type: "category", value: exactCategories[word] }); continue; }
    if (word === "open" || word === "кушода") { add({ type: "open" }); continue; }
    if (word === "near" || word === "наздик" || word === "наздикӣ") { nearby = true; continue; }
    if (Object.hasOwn(exactTags, word)) { add({ type: "tag", value: exactTags[word] }); continue; }
    const price = byStem(priceStems, word), tag = byStem(tagStems, word);
    const category = byStem(categoryStems, word), feature = byStem(featureStems, word);
    if (price) add({ type: "price", value: price });
    else if (tag) add({ type: "tag", value: tag });
    else if (category) add({ type: "category", value: category });
    else if (feature) add({ type: "feature", value: feature });
    else add({ type: "word", value: word });
  }
  return { conditions: [...found.values()], nearby };
}

export const priceLevel = (price?: number): Price | undefined =>
  price === undefined ? undefined : price <= cheapUpTo ? "low" : price <= mediumUpTo ? "medium" : "high";

export interface Point { lat: number; lng: number }

export function distanceKm(a: Point, b: Point): number {
  const rad = (d: number) => (d * Math.PI) / 180;
  const h = Math.sin(rad(b.lat - a.lat) / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(rad(b.lng - a.lng) / 2) ** 2;
  return 12742 * Math.asin(Math.sqrt(h));
}

export const distanceTo = (p: Place, from?: Point) =>
  from && p.lat !== undefined && p.lng !== undefined ? distanceKm(from, { lat: p.lat, lng: p.lng }) : undefined;

export function isOpen(hours: [number, number], now: Date): boolean {
  const local = new Date(now.getTime() + 5 * 3600_000); // Худжанд, UTC+5
  const minute = local.getUTCHours() * 60 + local.getUTCMinutes();
  const [from, to] = hours;
  return to <= from ? minute >= from || minute < to : minute >= from && minute < to;
}

export function matches(p: Place, c: Condition, now = new Date()): boolean {
  switch (c.type) {
    case "category": return p.category === c.value || !!p.alsoIn?.includes(c.value);
    case "price": return priceLevel(p.avgPrice) === c.value;
    case "feature": return !!p.features?.includes(c.value);
    case "tag": return !!p.tags?.includes(c.value);
    case "word":
      return normalize([p.name, p.typeLabel, p.address ?? "", p.description ?? "", ...(p.tags ?? []), ...(p.menu ?? []).map((m) => m[0])].join(" ")).includes(c.value);
    case "open": {
      if (p.hours) return isOpen(p.hours, now);
      if (!p.openingHours) return false;
      const local = new Date(now.getTime() + 5 * 3600_000);
      return openAt(p.openingHours, (local.getUTCDay() + 6) % 7, local.getUTCHours() * 60 + local.getUTCMinutes()) === true;
    }
  }
}

/** Сначала проверенные и курируемые карточки, демо-примеры в конце. */
export const rank = (p: Place) =>
  p.isDemo ? 5 : { owner: 0, editor: 1, partial: 2, user: 3, unverified: 3, osm: 4 }[p.source];

export function search(places: Place[], conditions: Condition[], from?: Point, now = new Date()): Place[] {
  const result = places.filter((p) => conditions.every((c) => matches(p, c, now)));
  return result.sort(
    from
      ? (a, b) => (distanceTo(a, from) ?? Infinity) - (distanceTo(b, from) ?? Infinity)
      : (a, b) => rank(a) - rank(b) || (b.checkedAt ?? "").localeCompare(a.checkedAt ?? "") || a.name.localeCompare(b.name, "ru", { sensitivity: "base" }),
  );
}

export function reasonFor(p: Place, conditions: Condition[]): string {
  const parts: string[] = [];
  for (const c of conditions) {
    if (c.type === "tag") {
      const item = p.menu?.find(([name]) => normalize(name).includes(c.value));
      parts.push(item ? `${item[0].toLowerCase()} за ${item[1]} сомони` : `есть «${c.value}»`);
    } else if (c.type === "price" && p.avgPrice) parts.push(`около ${p.avgPrice} сомони на человека`);
    else if (c.type === "feature") parts.push(features[c.value].toLowerCase());
  }
  return parts.join(", ");
}

/** Цены пока есть не у всех: без них условие цены не применяется, а не прячет всё. */
export function usable(places: Place[], conditions: Condition[]): Condition[] {
  return places.some((p) => p.avgPrice !== undefined) ? conditions : conditions.filter((c) => c.type !== "price");
}

/**
 * Слова, которых нет ни в одной карточке («хорошим», «провести»), не обнуляют
 * поиск: они пропускаются, а остальные условия работают.
 */
export function soften(places: Place[], conditions: Condition[]): { applied: Condition[]; ignored: string[] } {
  const ignored: string[] = [];
  const applied = conditions.filter((c) => {
    if (c.type !== "word" || places.some((p) => matches(p, c))) return true;
    ignored.push(c.value);
    return false;
  });
  // Если понятных слов не осталось, честно показываем «ничего не нашлось».
  if (!applied.length && ignored.length) return { applied: conditions, ignored: [] };
  return { applied, ignored };
}

const eventStems = ["событи", "мероприят", "ивент", "афиш", "концерт", "чорабин", "event", "выходн", "фестивал", "мастер-класс", "лекци"];
/** Человек ищет события, а не места. */
export const wantsEvents = (text: string) =>
  normalize(text).split(/[^a-zа-яғӣқӯҳҷ0-9-]+/).some((w) => eventStems.some((s) => w.startsWith(s)));

/**
 * Нужна ли нейросеть. Она дорогая, поэтому не зовётся, когда обычный поиск
 * понял запрос сам: название места или запрос, где все слова знакомы.
 */
export function needsAi(text: string, places: Place[], conditions: Condition[], ignored: string[]): boolean {
  const words = normalize(text).split(/[^a-zа-яғӣқӯҳҷ0-9]+/).filter((w) => w && !stopWords.has(w));
  if (!words.length) return false;
  // Точное название: «Tcell Cafe», «Райхон».
  if (places.some((p) => similarName(p.name, text))) return false;
  const unknown = conditions.filter((c) => c.type === "word").length;
  return unknown > 0 || ignored.length > 0 || words.length > 3;
}

/** Убирает из текста запроса слова, породившие снятое условие. */
export const withoutCondition = (text: string, key: string) =>
  text.split(/\s+/).filter((w) => !parseQuery(w).conditions.some((c) => conditionKey(c) === key)).join(" ").trim();

/** Похожие названия: совпадают целиком или все слова одного есть в другом. */
export function similarName(a: string, b: string): boolean {
  const words = (s: string) => normalize(s).split(/[^a-zа-яғӣқӯҳҷ0-9]+/).filter(Boolean);
  const x = words(a), y = words(b);
  if (!x.length || !y.length) return false;
  if (x.join("") === y.join("")) return true;
  const [short, long] = x.length <= y.length ? [x, y] : [y, x];
  return short.join("").length >= 4 && short.every((w) => long.includes(w));
}
