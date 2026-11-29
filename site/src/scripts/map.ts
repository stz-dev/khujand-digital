// Карта Leaflet. Близкие метки объединяются в одну с числом.
import L from "leaflet";
import { MarkerClusterGroup, type MarkerCluster } from "leaflet.markercluster";
import "leaflet/dist/leaflet.css";
import { categories, type Place, type Point } from "./search.ts";
import { h, link, locate, routeUrl, toast } from "./ui.ts";

const city: L.LatLngTuple = [40.2833, 69.6222];

export function createMap(element: HTMLElement, options: { interactive?: boolean; center?: Point; zoom?: number } = {}) {
  const interactive = options.interactive ?? true;
  const map = L.map(element, {
    center: options.center ? [options.center.lat, options.center.lng] : city,
    zoom: options.zoom ?? 13,
    minZoom: 10,
    maxZoom: 18,
    zoomControl: interactive,
    dragging: interactive,
    scrollWheelZoom: interactive,
    touchZoom: interactive,
    doubleClickZoom: interactive,
    boxZoom: interactive,
    keyboard: interactive,
  });
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    attribution: '© участники <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
  }).addTo(map);
  return map;
}

const pin = (p: Place) =>
  L.divIcon({ className: "", iconSize: [30, 30], html: `<span class="pin pin--${p.category}"></span>` });

type Cluster = L.FeatureGroup & { addLayers(layers: L.Marker[]): void };

export function createCluster(): Cluster {
  const group: unknown = new MarkerClusterGroup({
    maxClusterRadius: 56,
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
  marker.bindPopup(() =>
    h("div", { class: "popup" },
      h("strong", {}, p.name),
      h("span", { class: "muted" }, `${p.typeLabel} · ${categories[p.category]}${p.isDemo ? " · Демо-пример" : ""}`),
      h("span", { class: "popup__actions" },
        h("a", { class: "button button--small", href: link(`place/?id=${encodeURIComponent(p.id)}`) }, "Подробнее"),
        h("a", { class: "button button--small button--ghost", href: routeUrl({ lat: p.lat!, lng: p.lng! }), target: "_blank", rel: "noopener" }, "Маршрут"),
      ),
    ),
  );
  return marker;
}

export function addLocateButton(map: L.Map) {
  const Control = L.Control.extend({
    onAdd() {
      let marker: L.CircleMarker | undefined;
      const button = h("button", {
        class: "locate", type: "button",
        onclick: async () => {
          try {
            const point = await locate();
            marker?.remove();
            marker = L.circleMarker([point.lat, point.lng], { radius: 9, color: "#fff", weight: 4, fillColor: "#5B3DF5", fillOpacity: 1 }).addTo(map);
            map.setView([point.lat, point.lng], 15);
          } catch (e) {
            toast((e as Error).message);
          }
        },
      }, "Где я");
      L.DomEvent.disableClickPropagation(button);
      return button;
    },
  });
  new Control({ position: "topright" }).addTo(map);
}

/** Выбор точки нажатием для форм добавления. */
export function pickPoint(element: HTMLElement, onPick: (p: Point) => void) {
  const map = createMap(element);
  let marker: L.Marker | undefined;
  map.on("click", (e: L.LeafletMouseEvent) => {
    marker?.remove();
    marker = L.marker(e.latlng, { icon: L.divIcon({ className: "", iconSize: [30, 30], html: '<span class="pin pin--picked"></span>' }) }).addTo(map);
    onPick({ lat: e.latlng.lat, lng: e.latlng.lng });
  });
  return map;
}
