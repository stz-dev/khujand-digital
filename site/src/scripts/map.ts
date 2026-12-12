// Карта Leaflet. Близкие метки объединяются в одну с числом.
import L from "leaflet";
import { MarkerClusterGroup, type MarkerCluster } from "leaflet.markercluster";
import "leaflet/dist/leaflet.css";
import { categories, type Place, type Point } from "./search.ts";
import { findLocation, type Found } from "./geocode.ts";
import { formatDateTime, h, link, locate, routeUrl, scoreText, socialRow, toast } from "./ui.ts";
import type { EventItem } from "./api.ts";

const city: L.LatLngTuple = [40.2833, 69.6222];
// Всплывающее окно не прячется под кнопками в верхней части карты.
L.Popup.mergeOptions({ autoPanPaddingTopLeft: L.point(12, 72) });

export function createMap(element: HTMLElement, options: { interactive?: boolean; center?: Point; zoom?: number } = {}) {
  const interactive = options.interactive ?? true;
  const map = L.map(element, {
    center: options.center ? [options.center.lat, options.center.lng] : city,
    zoom: options.zoom ?? 13,
    minZoom: 10,
    maxZoom: 21,
    zoomControl: interactive,
    dragging: interactive,
    scrollWheelZoom: interactive,
    touchZoom: interactive,
    doubleClickZoom: interactive,
    boxZoom: interactive,
    keyboard: interactive,
  });
  // Без приставки Leaflet с флагом: остаётся только обязательная подпись OSM.
  map.attributionControl.setPrefix(false);
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    // Плитки есть до 19-го уровня, дальше они растягиваются.
    maxZoom: 21,
    maxNativeZoom: 19,
    attribution: '© участники <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
  }).addTo(map);
  return map;
}

const pin = (p: Place) =>
  L.divIcon({ className: "", iconSize: [30, 30], html: `<span class="pin pin--${p.category}${p.verified === false ? " pin--new" : ""}"></span>` });

type Cluster = L.FeatureGroup & { addLayers(layers: L.Marker[]): void };

export function createCluster(): Cluster {
  const group: unknown = new MarkerClusterGroup({
    // Ближе к улицам группы мельче, чтобы метки скорее расходились.
    maxClusterRadius: (zoom: number) => (zoom >= 15 ? 36 : 48),
    showCoverageOnHover: false,
    spiderfyOnMaxZoom: true,
    iconCreateFunction: (cluster: MarkerCluster) => {
      const count = cluster.getChildCount();
      const size = count < 10 ? 40 : count < 50 ? 48 : 58;
      return L.divIcon({ className: "", iconSize: [size, size], html: `<span class="cluster" style="width:${size}px;height:${size}px">${count}</span>` });
    },
  });
  // Типы пакета описаны для Leaflet 2, а используется 1.9.
  return group as Cluster;
}

export function placeMarker(p: Place) {
  const marker = L.marker([p.lat!, p.lng!], { icon: pin(p), title: p.name, alt: p.name });
  marker.bindPopup(() => {
    const socials = socialRow(p);
    return h("div", { class: "popup" },
      h("strong", { "data-no-i18n": true }, p.name),
      h("span", { class: "muted" }, `${p.typeLabel} · ${categories[p.category]}${p.isDemo ? " · Демо-пример" : ""}`),
      p.score && h("span", { class: "score" }, scoreText(p.score)),
      p.verified === false && h("span", { class: "badge badge--new" }, "? Не проверено"),
      p.phone && h("a", { href: `tel:${p.phone.replace(/[^+\d]/g, "")}` }, p.phone),
      socials && h("span", { class: "muted" }, "Социальные сети:"),
      socials,
      h("span", { class: "popup__actions" },
        h("a", { class: "button button--small", href: link(`place/?id=${encodeURIComponent(p.id)}`) }, "Подробнее"),
        h("a", { class: "button button--small button--ghost", href: routeUrl({ lat: p.lat!, lng: p.lng! }, p.name) }, "Маршрут"),
      ),
    );
  });
  return marker;
}

/** Метка события: отдельная форма, чтобы не путать с местами. */
export function eventMarker(e: EventItem, count?: number) {
  const marker = L.marker([e.lat!, e.lng!], {
    icon: L.divIcon({ className: "", iconSize: [34, 34], html: `<span class="pin-event${e.visibility === "private" ? " pin-event--private" : ""}">★</span>` }),
    title: e.title, alt: e.title, zIndexOffset: 1000,
  });
  marker.bindPopup(() =>
    h("div", { class: "popup" },
      h("strong", { "data-no-i18n": true }, e.title),
      h("span", { class: "demo" }, formatDateTime(e.starts_at)),
      h("span", { class: "muted", "data-no-i18n": true }, e.place_name),
      e.visibility === "private" && h("span", { class: "muted" }, "🔒 Для друзей"),
      count !== undefined && h("span", {}, `Участвуют: ${count}`),
      h("span", { class: "popup__actions" },
        h("a", { class: "button button--small", href: link(`events/?id=${e.id}`) }, "Подробнее"),
        h("a", { class: "button button--small button--ghost", href: routeUrl({ lat: e.lat!, lng: e.lng! }, e.title) }, "Маршрут"),
      ),
    ),
  );
  return marker;
}

const personIcon = L.divIcon({
  className: "", iconSize: [44, 44],
  html: '<span class="me"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="7" r="4"/><path d="M4 21a8 8 0 0 1 16 0z"/></svg></span>',
});
export const pickedIcon = () => L.divIcon({ className: "", iconSize: [30, 30], html: '<span class="pin pin--picked"></span>' });

const meLayers = new WeakMap<L.Map, L.Layer[]>();

/** Показывает на карте, где находится человек. */
export async function showMe(map: L.Map, options: { move?: boolean; quiet?: boolean } = {}) {
  const point = await locate();
  meLayers.get(map)?.forEach((l) => l.remove());
  const here: L.LatLngTuple = [point.lat, point.lng];
  const layers: L.Layer[] = [L.marker(here, { icon: personIcon, title: "Вы здесь", alt: "Вы здесь", zIndexOffset: 2000, interactive: false }).addTo(map)];
  if (point.accuracy && point.accuracy > 20) {
    layers.push(L.circle(here, { radius: point.accuracy, color: "#0F6B4F", weight: 1, fillOpacity: 0.12, interactive: false }).addTo(map));
  }
  meLayers.set(map, layers);
  if (options.move !== false) map.setView(here, 17, { animate: true });
  if (!options.quiet && point.accuracy && point.accuracy > 500) toast("Место определено неточно. Включите GPS для точности.");
  return point;
}

export function addLocateButton(map: L.Map, label = "◎ Где я", after?: (p: Point) => void) {
  const Control = L.Control.extend({
    onAdd() {
      const button = h("button", {
        class: "locate", type: "button",
        onclick: async () => {
          button.disabled = true;
          try { after?.(await showMe(map)); }
          catch (e) { toast((e as Error).message); }
          finally { button.disabled = false; }
        },
      }, label);
      L.DomEvent.disableClickPropagation(button);
      return button;
    },
  });
  new Control({ position: "topright" }).addTo(map);
}

/** Поиск улицы или ориентира без своей формы: годится внутри других форм. */
export function locationSearch(onFound: (f: Found) => void, placeholder = "Найти улицу или ориентир") {
  const input = h("input", { type: "search", placeholder, "aria-label": placeholder, maxlength: 120, enterkeyhint: "search" });
  const list = h("ul", { class: "found", "aria-live": "polite", hidden: true });
  const choose = (f: Found) => { list.hidden = true; input.value = f.name; onFound(f); };
  const run = async () => {
    if (input.value.trim().length < 2) return;
    list.hidden = false;
    list.replaceChildren(h("li", { class: "muted" }, "Ищем…"));
    try {
      const found = await findLocation(input.value);
      if (found.length === 1) return choose(found[0]);
      list.replaceChildren(...(found.length
        ? found.map((f) => h("li", {}, h("button", { type: "button", onclick: () => choose(f) }, h("strong", {}, f.name), h("span", { class: "muted" }, f.details))))
        : [h("li", { class: "muted" }, "В Худжанде такое место не найдено.")]));
    } catch {
      list.replaceChildren(h("li", { class: "muted" }, "Поиск на карте сейчас недоступен. Попробуйте позже."));
    }
  };
  // Enter внутри формы добавления не должен отправлять заявку.
  input.addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); run(); } });
  input.addEventListener("input", () => { if (!input.value) list.hidden = true; });
  return h("div", { class: "where where--inline" }, input, h("button", { class: "button button--small", type: "button", onclick: run }, "Найти"), list);
}

/**
 * Выбор точки для форм добавления: нажатие на карту, перетаскивание метки,
 * поиск адреса или «Я здесь». После выбора срабатывает событие карты "pick".
 */
export function pickPoint(element: HTMLElement, onPick: (p: Point) => void) {
  const map = createMap(element);
  let marker: L.Marker | undefined;
  const set = (p: Point, move = false) => {
    const at: L.LatLngTuple = [p.lat, p.lng];
    if (!marker) {
      marker = L.marker(at, { icon: pickedIcon(), draggable: true, title: "Выбранная точка", alt: "Выбранная точка", zIndexOffset: 1500 }).addTo(map);
      marker.on("dragend", () => { const ll = marker!.getLatLng(); onPick({ lat: ll.lat, lng: ll.lng }); map.fire("pick"); });
    } else marker.setLatLng(at);
    if (move) map.setView(at, Math.max(map.getZoom(), 17));
    onPick({ lat: p.lat, lng: p.lng });
    map.fire("pick");
  };
  map.on("click", (e: L.LeafletMouseEvent) => set(e.latlng));
  element.before(locationSearch((f) => set(f, true)));
  addLocateButton(map, "◎ Я здесь", (p) => set(p));
  return map;
}
