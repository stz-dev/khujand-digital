// Маршруты через открытый сервис FOSSGIS (OSRM на данных OpenStreetMap).
// Подсказки по шагам собираются сразу на языке сайта.
import type { Point } from "./search.ts";
import { lang } from "./i18n.ts";

export type Mode = "foot" | "car" | "bike";
export interface Step { text: string; distance: number }
export interface Route { distance: number; duration: number; line: [number, number][]; steps: Step[] }

const cache = new Map<string, Route>();

export async function findRoute(from: Point, to: Point, mode: Mode): Promise<Route> {
  const pair = (p: Point) => `${p.lng.toFixed(6)},${p.lat.toFixed(6)}`;
  const key = `${mode}|${pair(from)}|${pair(to)}`;
  const saved = cache.get(key);
  if (saved) return saved;
  const url = `https://routing.openstreetmap.de/routed-${mode}/route/v1/driving/${pair(from)};${pair(to)}?overview=full&geometries=geojson&steps=true`;
  const response = await fetch(url, { signal: AbortSignal.timeout(15000) });
  if (!response.ok) throw new Error(`route ${response.status}`);
  const data = await response.json();
  const best = data.routes?.[0];
  if (data.code !== "Ok" || !best) throw new Error("no_route");
  const route: Route = {
    distance: best.distance,
    duration: best.duration,
    line: best.geometry.coordinates.map(([lng, lat]: number[]) => [lat, lng]),
    steps: best.legs.flatMap((leg: any) => leg.steps).map((s: any) => ({ text: stepText(s), distance: s.distance })),
  };
  cache.set(key, route);
  return route;
}

const L10N = {
  ru: {
    dir: { left: "налево", right: "направо", "slight left": "плавно налево", "slight right": "плавно направо", "sharp left": "резко налево", "sharp right": "резко направо", straight: "прямо", uturn: "назад" } as Record<string, string>,
    start: (road: string) => (road ? `Начните движение по ${road}` : "Начните движение"),
    arrive: "Вы на месте",
    turn: (dir: string, road: string) => `Поверните ${dir}${road ? ` на ${road}` : ""}`,
    keep: (dir: string, road: string) => `Держитесь ${dir}${road ? `, ${road}` : ""}`,
    go: (road: string) => `Продолжайте прямо${road ? ` по ${road}` : ""}`,
    uturn: "Развернитесь",
    ring: (exit: number | undefined, road: string) => `На кольце ${exit ? `${exit}-й съезд` : "сверните"}${road ? ` на ${road}` : ""}`,
    km: "км", m: "м", min: "мин", h: "ч",
  },
  tg: {
    dir: { left: "ба чап", right: "ба рост", "slight left": "каме ба чап", "slight right": "каме ба рост", "sharp left": "тез ба чап", "sharp right": "тез ба рост", straight: "рост", uturn: "ба қафо" } as Record<string, string>,
    start: (road: string) => (road ? `Ҳаракатро аз ${road} оғоз кунед` : "Ҳаракатро оғоз кунед"),
    arrive: "Шумо расидед",
    turn: (dir: string, road: string) => `${dir[0].toUpperCase() + dir.slice(1)} гардед${road ? ` ба ${road}` : ""}`,
    keep: (dir: string, road: string) => `${dir[0].toUpperCase() + dir.slice(1)} равед${road ? `, ${road}` : ""}`,
    go: (road: string) => `Рост равед${road ? ` аз ${road}` : ""}`,
    uturn: "Ба қафо гардед",
    ring: (exit: number | undefined, road: string) => `Дар ҳалқа ${exit ? `баромади ${exit}-ум` : "гардед"}${road ? ` ба ${road}` : ""}`,
    km: "км", m: "м", min: "дақ", h: "соат",
  },
  en: {
    dir: { left: "left", right: "right", "slight left": "slightly left", "slight right": "slightly right", "sharp left": "sharp left", "sharp right": "sharp right", straight: "straight", uturn: "back" } as Record<string, string>,
    start: (road: string) => (road ? `Head out on ${road}` : "Start moving"),
    arrive: "You have arrived",
    turn: (dir: string, road: string) => `Turn ${dir}${road ? ` onto ${road}` : ""}`,
    keep: (dir: string, road: string) => `Keep ${dir}${road ? ` on ${road}` : ""}`,
    go: (road: string) => `Continue straight${road ? ` on ${road}` : ""}`,
    uturn: "Make a U-turn",
    ring: (exit: number | undefined, road: string) => `At the roundabout take ${exit ? `exit ${exit}` : "the exit"}${road ? ` onto ${road}` : ""}`,
    km: "km", m: "m", min: "min", h: "h",
  },
};
export const words = L10N[lang];

function stepText(s: any): string {
  const { type, modifier, exit } = s.maneuver;
  const road: string = s.name || s.ref || "";
  const dir = words.dir[modifier] ?? words.dir.straight;
  if (type === "depart") return words.start(road);
  if (type === "arrive") return words.arrive;
  if (type === "roundabout" || type === "rotary" || type === "exit roundabout" || type === "exit rotary") return words.ring(exit, road);
  if (modifier === "uturn") return words.uturn;
  if (type === "fork" || type === "merge" || type === "on ramp" || type === "off ramp") return words.keep(dir, road);
  if (!modifier || modifier === "straight" || type === "new name") return words.go(road);
  return words.turn(dir, road);
}

export const formatDistance = (m: number) =>
  m >= 1000 ? `${(m / 1000).toFixed(m >= 10000 ? 0 : 1).replace(".", lang === "en" ? "." : ",")} ${words.km}` : `${Math.max(10, Math.round(m / 10) * 10)} ${words.m}`;

export function formatDuration(seconds: number) {
  const minutes = Math.max(1, Math.round(seconds / 60));
  return minutes < 60 ? `${minutes} ${words.min}` : `${Math.floor(minutes / 60)} ${words.h} ${minutes % 60} ${words.min}`;
}
