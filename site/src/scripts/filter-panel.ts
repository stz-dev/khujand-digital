// Разделы чипов фильтра: каждый — одна прокручиваемая строка.
import { distances, flags, kindGroups, type Filters } from "./filters.ts";
import { prices } from "./search.ts";
import { h } from "./ui.ts";

export const chip = (label: string, pressed: boolean, onclick: () => void) =>
  h("button", { class: "chip", type: "button", "aria-pressed": String(pressed), onclick }, label);

export const group = (title: string, chips: HTMLElement[]) =>
  h("div", { class: "filter-group" }, h("span", { class: "muted" }, title), h("div", { class: "chips chips--row" }, ...chips));

export function filterGroups(filters: Filters, toggle: (token: string) => void, options: { open?: boolean; priced?: boolean } = {}): HTMLElement[] {
  const item = (token: string, label: string) => chip(label, filters.has(token), () => toggle(token));
  return [
    group("Расстояние", distances.map((km) => item(`d:${km}`, `${km} км`))),
    group("Условия", flags.filter(([id]) => options.open !== false || id !== "open").map(([id, label]) => item(id, label))),
    ...(options.priced ? [group("Цена", Object.entries(prices).map(([id, label]) => item(`p:${id}`, label)))] : []),
    ...kindGroups.map(([title, list]) => group(title, list.map((k) => item(`k:${k.id}`, k.label)))),
  ];
}
