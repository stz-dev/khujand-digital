// Фильтры меток и результатов поиска. Та же логика, что в приложении (lib/filters.dart).
import { distanceTo, matches, priceLevel, prices, type Place, type Point } from "./search.ts";

interface Kind { id: string; label: string; types: string[]; words: RegExp }
const kind = (id: string, label: string, types: string[], words: RegExp): Kind => ({ id, label, types, words });

export const kindGroups: [string, Kind[]][] = [
  ["Еда и напитки", [
    kind("cafe", "Кафе", ["Кафе", "Кафе / Кофейня"], /кафе/),
    kind("restaurant", "Рестораны", ["Ресторан"], /ресторан/),
    kind("fastfood", "Фастфуд", ["Быстрое питание"], /фастфуд|бургер|шаурм|пицц/),
    kind("coffee", "Кофейни", ["Кофейня", "Кафе / Кофейня"], /кофе/),
    kind("sweets", "Сладости", ["Кондитерская", "Мороженое"], /кондитер|морожен|торт/),
  ]],
  ["Магазины", [
    kind("market", "Супермаркеты", ["Супермаркет", "Универмаг"], /супермаркет|универмаг/),
    kind("grocery", "Продукты", ["Продуктовый магазин"], /продукт/),
    kind("clothes", "Одежда", ["Магазин одежды"], /одежд|обув/),
    kind("tech", "Техника и связь", ["Электроника", "Салон связи"], /электроник|телефон|техник/),
    kind("furniture", "Мебель", ["Мебель"], /мебел/),
    kind("mall", "Торговые центры", ["Торговый центр"], /торгов(ый|ом) центр/),
    kind("books", "Книги", ["Книжный магазин"], /книг|книж/),
    kind("shop", "Другие магазины", ["Магазин"], /магазин|лавк/),
  ]],
  ["Здоровье и красота", [
    kind("pharmacy", "Аптеки", ["Аптека"], /аптек/),
    kind("clinic", "Клиники", ["Клиника"], /клиник|больниц/),
    kind("dentist", "Стоматологии", ["Стоматология"], /стоматолог/),
    kind("beauty", "Салоны и парикмахерские", ["Салон красоты", "Парикмахерская"], /салон красот|парикмахер|барбер/),
  ]],
  ["Услуги и учёба", [
    kind("bank", "Банки", ["Банк"], /банк(?!ет)/),
    kind("fuel", "Заправки", ["Заправка"], /заправк|азс/),
    kind("auto", "Автосервис и мойка", ["Автосервис", "Автомойка"], /автосервис|автомой|шиномонт/),
    kind("workshop", "Мастерские", ["Мастерская"], /мастерск|ремонт/),
    kind("study", "Коворкинги и учёба", ["Учёба и коворкинг", "Образование и молодёжное пространство", "Коворкинг и молодёжное пространство", "Коворкинг и пространство для работы", "Технологии, образование и инновации"], /коворк|курсы|образован/),
  ]],
];
const kinds = new Map(kindGroups.flatMap(([, list]) => list).map((k) => [k.id, k]));

/** Какие типы предлагать в форме добавления для каждой категории. */
export const categoryKinds: Record<string, string[]> = {
  food: ["cafe", "restaurant", "fastfood", "sweets"],
  coffee: ["coffee", "cafe", "sweets"],
  friends: ["cafe", "restaurant", "coffee"],
  shop: ["market", "grocery", "clothes", "tech", "furniture", "mall", "books", "pharmacy", "shop"],
  service: ["pharmacy", "clinic", "dentist", "beauty", "bank", "fuel", "auto", "workshop"],
  space: ["study"],
};
/** Название типа в карточке места («Аптека»). */
export const typeName = (id?: string | null): string | undefined => (id ? kinds.get(id)?.types[0] : undefined);
/** Тип уже известной карточки: по нему заполняется форма правки. */
export const kindOf = (category: string, typeLabel: string) =>
  categoryKinds[category]?.find((id) => kinds.get(id)!.types.includes(typeLabel));

export const distances = [1, 3, 5];
export const flags: [string, string][] = [
  ["open", "Открыто сейчас"], ["rating", "Оценка 4+"], ["photo", "Есть фото"], ["phone", "Есть телефон"],
  ["hours", "Есть часы работы"], ["news", "Свежая история"], ["verified", "Только проверенные"],
];

/** Включённые фильтры: «k:bank», «d:3», «p:low», «open», «photo»… */
export type Filters = Set<string>;
/** Какие карточки с фото жителей и со свежей историей. */
export interface Marks { photos: Set<string>; news: Set<string> }

export const knownToken = (t: string) => {
  const [type, value] = t.split(":");
  if (type === "k") return kinds.has(value);
  if (type === "d") return distances.includes(Number(value));
  if (type === "p") return Object.hasOwn(prices, value);
  return flags.some(([id]) => id === t);
};

export function isKind(p: Place, id: string): boolean {
  const k = kinds.get(id);
  if (!k) return false;
  if (k.types.includes(p.typeLabel)) return true;
  // У карточек жителей нет типа: он узнаётся по названию и описанию.
  return p.source === "user" && k.words.test(`${p.name} ${p.description ?? ""}`.toLowerCase());
}

const test = (p: Place, token: string, marks: Marks, from: Point | undefined, now: Date): boolean => {
  const [type, value] = token.split(":");
  if (type === "d") {
    const km = distanceTo(p, from);
    // Пока место человека неизвестно, расстояние никого не прячет.
    return !from || (km !== undefined && km <= Number(value));
  }
  if (type === "p") return priceLevel(p.avgPrice) === value;
  switch (token) {
    case "open": return matches(p, { type: "open" }, now);
    case "rating": return !!p.score && p.score[0] >= 4;
    case "photo": return !!p.photo || marks.photos.has(p.id);
    case "phone": return !!p.phone;
    case "hours": return !!(p.openingHours || p.hours);
    case "news": return marks.news.has(p.id);
    case "verified": return p.verified !== false;
    default: return true;
  }
};

/** Типы мест складываются («или»), остальные условия должны выполняться все. */
export function passes(p: Place, filters: Filters, marks: Marks, from?: Point, now = new Date()): boolean {
  const chosen: string[] = [];
  for (const token of filters) {
    if (token.startsWith("k:")) chosen.push(token.slice(2));
    else if (!test(p, token, marks, from, now)) return false;
  }
  return !chosen.length || chosen.some((id) => isKind(p, id));
}

/** Включает или выключает фильтр; расстояние и цена выбираются по одному. */
export function flip(filters: Filters, token: string) {
  if (filters.delete(token)) return;
  if (/^[dp]:/.test(token)) for (const other of filters) if (other.startsWith(token.slice(0, 2))) filters.delete(other);
  filters.add(token);
}
