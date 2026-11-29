// Поиск улиц и ориентиров через Nominatim (OpenStreetMap). Только по нажатию:
// правила сервиса запрещают подсказки по мере ввода и частые запросы.
export interface Found { name: string; details: string; lat: number; lng: number }

const cache = new Map<string, Found[]>();
let last = 0;

export async function findLocation(query: string): Promise<Found[]> {
  const found = await search(query);
  if (found.length) return found;
  // Дом может быть не отмечен в OSM: тогда ищем хотя бы улицу.
  const street = query.replace(/[,\s]+(д\.?\s*)?\d+[а-яa-z]?\s*$/i, "").replace(/\b(street|st\.?|ulitsa)\b/gi, "").trim();
  return street.length >= 3 && street !== query.trim() ? search(street) : found;
}

async function search(query: string): Promise<Found[]> {
  const text = query.trim().slice(0, 120);
  if (text.length < 2) return [];
  const saved = cache.get(text);
  if (saved) return saved;
  await new Promise((r) => setTimeout(r, Math.max(0, last + 1100 - Date.now())));
  last = Date.now();
  const params = new URLSearchParams({
    format: "jsonv2", q: text, limit: "6", "accept-language": "ru",
    viewbox: "69.50,40.40,69.80,40.18", bounded: "1",
  });
  const response = await fetch(`https://nominatim.openstreetmap.org/search?${params}`, { signal: AbortSignal.timeout(12000) });
  if (!response.ok) throw new Error(`geocode ${response.status}`);
  const found: Found[] = (await response.json()).map((r: any) => {
    const [name, ...rest] = String(r.display_name).split(", ");
    return { name, details: rest.slice(0, 2).join(", "), lat: Number(r.lat), lng: Number(r.lon) };
  });
  // Одна улица часто приходит несколькими отрезками.
  const unique = [...new Map(found.map((f) => [`${f.name}|${f.details}`, f])).values()];
  cache.set(text, unique);
  return unique;
}
