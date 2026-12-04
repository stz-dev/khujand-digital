"""Загружает заведения Худжанда из OpenStreetMap (Overpass API).

Данные распространяются по лицензии ODbL: на сайте обязательна подпись
«© участники OpenStreetMap». Берутся только точки с названием; цены, отзывы
и неизвестные поля не придумываются. Местам без адреса подписывается
ближайшая улица с пометкой «Рядом».

Правки жителей и администратора лежат в базе и этим запуском не меняются.

Запуск:  python tools/fetch_osm.py
"""

import json
import math
import re
import sys
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

SERVERS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass-api.de/api/interpreter",
]
BBOX = "40.24,69.56,40.34,69.72"  # юг, запад, север, восток
QUERY = f"""
[out:json][timeout:90];
(
  nwr["amenity"~"^(restaurant|cafe|fast_food|food_court|ice_cream|pharmacy|bank|dentist|clinic|car_wash|fuel)$"]["name"]({BBOX});
  nwr["shop"]["name"]({BBOX});
  nwr["craft"]["name"]({BBOX});
);
out center tags;
"""
STREETS = f"""
[out:json][timeout:90];
way["highway"]["name"]({BBOX});
out geom tags;
"""
NEAR = 80  # метров: дальше улица уже не подсказывает, где место
OUT = Path(__file__).resolve().parent.parent / "assets" / "data" / "places_osm.json"

# тип OSM -> (категория, вид, подпись, теги для поиска)
AMENITY = {
    "restaurant": ("food", "food", "Ресторан", ["обед", "ужин"]),
    "cafe": ("food", "food", "Кафе", ["обед", "чай"]),
    "fast_food": ("food", "food", "Быстрое питание", ["обед"]),
    "food_court": ("food", "food", "Фуд-корт", ["обед"]),
    "ice_cream": ("food", "food", "Мороженое", ["мороженое", "десерт"]),
    "pharmacy": ("shop", "goods", "Аптека", ["аптека", "лекарства"]),
    "bank": ("service", "service", "Банк", ["банк"]),
    "dentist": ("service", "service", "Стоматология", ["стоматолог", "зубы"]),
    "clinic": ("service", "service", "Клиника", ["клиника", "врач"]),
    "car_wash": ("service", "service", "Автомойка", ["автомойка"]),
    "fuel": ("service", "service", "Заправка", ["заправка"]),
}
SHOP = {
    "supermarket": ("Супермаркет", ["продукты"]),
    "convenience": ("Продуктовый магазин", ["продукты"]),
    "bakery": ("Пекарня", ["лепешка", "выпечка", "хлеб"]),
    "confectionery": ("Кондитерская", ["десерт", "сладости"]),
    "clothes": ("Магазин одежды", ["одежда"]),
    "shoes": ("Магазин обуви", ["обувь"]),
    "mobile_phone": ("Салон связи", ["телефон"]),
    "electronics": ("Электроника", ["техника"]),
    "furniture": ("Мебель", ["мебель"]),
    "books": ("Книжный магазин", ["книги"]),
    "mall": ("Торговый центр", ["покупки"]),
    "department_store": ("Универмаг", ["покупки"]),
    "hairdresser": ("Парикмахерская", ["стрижка", "парикмахер"]),
    "beauty": ("Салон красоты", ["красота"]),
    "car_repair": ("Автосервис", ["ремонт", "авто"]),
}
SERVICE_SHOPS = {"hairdresser", "beauty", "car_repair", "laundry", "tailor", "copyshop", "travel_agency"}
CUISINE = {
    "samsa": "самса", "pizza": "пицца", "burger": "бургер", "kebab": "шашлык",
    "plov": "плов", "uzbek": "плов", "tajik": "плов", "coffee_shop": "кофе",
    "sushi": "суши", "chicken": "курица",
}


def download(query: str) -> dict:
    body = urllib.parse.urlencode({"data": query}).encode()
    error = None
    for url in SERVERS:
        request = urllib.request.Request(
            url, data=body, headers={"User-Agent": "khujand-digital-demo/1.0"}
        )
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                return json.load(response)
        except (OSError, ValueError) as exc:
            error = exc
            print(f"{url}: {exc}", file=sys.stderr)
    raise SystemExit(f"Не удалось получить данные: {error}")


def first(tags: dict, *keys: str) -> str:
    """Первое заполненное значение; из списка через «;» берётся первое."""
    for key in keys:
        value = tags.get(key, "").split(";")[0].strip()
        if value:
            return value
    return ""


SOCIAL = {
    "instagram": (r"instagram\.com", r"[A-Za-z0-9._]{1,30}"),
    "telegram": (r"(?:t\.me|telegram\.me)", r"[A-Za-z0-9_]{4,32}"),
    "tiktok": (r"tiktok\.com", r"[A-Za-z0-9._]{2,24}"),
}


def handle(value: str, network: str) -> str | None:
    """Имя страницы из имени, @имени или ссылки; прочее отбрасывается."""
    host, name = SOCIAL[network]
    link = re.match(rf"(?i)^(?:https?://)?(?:www\.|m\.)?{host}/@?({name})/?(?:\?.*)?$", value)
    if link:
        return link[1]
    plain = re.fullmatch(rf"@?({name})", value)
    return plain[1] if plain else None


def contacts(tags: dict) -> dict:
    found = {
        network: handle(first(tags, f"contact:{network}", network), network)
        for network in SOCIAL
    }
    site = first(tags, "website", "contact:website", "url")
    if site:
        if not re.match(r"(?i)^https?://", site):
            site = f"https://{site}"
        # Ссылку на соцсеть часто записывают как сайт.
        for network, (host, _) in SOCIAL.items():
            if re.match(rf"(?i)^https?://(?:www\.|m\.)?{host}/", site):
                found[network] = found[network] or handle(site, network)
                site = ""
                break
    # Сайты business.site Google закрыл в 2024 году: такие ссылки мёртвые.
    dead = re.match(r"(?i)^https?://[^/]*\.business\.site(/|$)", site)
    if not dead and re.fullmatch(r'https?://[^\s<>"]+\.[^\s<>"]{2,140}', site):
        found["website"] = site
    whatsapp = first(tags, "contact:whatsapp", "whatsapp")
    number = re.sub(r"(?i)^https?://(?:wa\.me/|api\.whatsapp\.com/send\?phone=)", "", whatsapp)
    if re.fullmatch(r"\+?[0-9 ()-]{5,25}", number):
        found["whatsapp"] = number
    return found


def _meters(point: tuple, a: tuple, b: tuple) -> float:
    """Расстояние от точки до отрезка улицы (широта, долгота)."""
    scale = 111_320.0
    squeeze = math.cos(math.radians(point[0]))
    ax, ay = (a[1] - point[1]) * scale * squeeze, (a[0] - point[0]) * scale
    bx, by = (b[1] - point[1]) * scale * squeeze, (b[0] - point[0]) * scale
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = max(0.0, min(1.0, -(ax * dx + ay * dy) / length)) if length else 0.0
    return math.hypot(ax + t * dx, ay + t * dy)


def streets(data: dict) -> list:
    found = []
    for way in data.get("elements", []):
        tags = way.get("tags", {})
        name = (tags.get("name:ru") or tags.get("name") or "").strip()
        points = [(p["lat"], p["lon"]) for p in way.get("geometry", [])]
        if name and len(points) > 1:
            found.append((name, points))
    return found


def nearest_street(lat: float, lng: float, ways: list) -> str | None:
    best, name = NEAR, None
    for street, points in ways:
        for a, b in zip(points, points[1:]):
            distance = _meters((lat, lng), a, b)
            if distance < best:
                best, name = distance, street
    return name


def convert(element: dict, ways: list) -> dict | None:
    tags = element.get("tags", {})
    name = (tags.get("name:ru") or tags.get("name") or "").strip()
    lat = element.get("lat") or element.get("center", {}).get("lat")
    lng = element.get("lon") or element.get("center", {}).get("lon")
    if not name or lat is None or lng is None:
        return None

    amenity, shop = tags.get("amenity"), tags.get("shop")
    if amenity in AMENITY:
        category, kind, label, words = AMENITY[amenity]
    elif shop:
        label, words = SHOP.get(shop, ("Магазин", []))
        category, kind = ("service", "service") if shop in SERVICE_SHOPS else ("shop", "goods")
        if shop in ("bakery", "confectionery"):
            category, kind = "food", "food"
    elif tags.get("craft"):
        category, kind, label, words = "service", "service", "Мастерская", ["ремонт"]
    else:
        return None

    words = list(words)
    cuisines = tags.get("cuisine", "").split(";")
    words += [CUISINE[c] for c in cuisines if c in CUISINE]
    also = []
    if amenity == "cafe" and "coffee_shop" in cuisines:
        category, label, also = "coffee", "Кофейня", ["food"]
    if "samsa" in cuisines or re.search(r"(?<![а-я])самс(а|у|ы|е|ой|ою|ам|ами|ах)?(?![а-я])", name.lower()):
        words.append("самса")
    if "кофе" in name.lower() or "coffee" in name.lower():
        words.append("кофе")
        if category == "food":
            also.append("coffee")
    # Другие названия помогают искать на таджикском и латиницей.
    words += [tags[k].lower() for k in ("name:tg", "name:en") if tags.get(k)]

    features = []
    if tags.get("outdoor_seating") == "yes":
        features.append("outdoor")
    if tags.get("takeaway") in ("yes", "only"):
        features.append("takeaway")
    if tags.get("internet_access") in ("yes", "wlan"):
        features.append("wifi")

    street, house = tags.get("addr:street"), tags.get("addr:housenumber")
    near = None if street or tags.get("addr:full") else nearest_street(lat, lng, ways)
    if house and not street and near:
        near = f"{near}, дом {house}"
    place = {
        "id": f"osm-{element['type'][0]}{element['id']}",
        "name": name,
        "category": category,
        "alsoIn": sorted(set(also) - {category}),
        "kind": kind,
        "typeLabel": label,
        "address": (street and ", ".join(p for p in (street, house) if p))
        or tags.get("addr:full")
        or (near and f"Рядом: {near}"),
        "lat": round(lat, 6),
        "lng": round(lng, 6),
        "description": first(tags, "description:ru", "description", "description:tg")[:500],
        "phone": first(tags, "phone", "contact:phone", "contact:mobile", "mobile"),
        **contacts(tags),
        "openingHours": tags.get("opening_hours"),
        "tags": sorted(set(words)),
        "features": features,
    }
    return {k: v for k, v in place.items() if v not in (None, [], "")}


def main() -> None:
    data = download(QUERY)
    ways = streets(download(STREETS))
    places = [p for e in data.get("elements", []) if (p := convert(e, ways))]
    places.sort(key=lambda p: (p["category"], p["name"]))
    if not places:
        raise SystemExit("Сервер не вернул ни одного места, файл не изменён.")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(
        json.dumps(
            {
                "source": "OpenStreetMap",
                "license": "ODbL 1.0",
                "fetchedAt": date.today().isoformat(),
                "places": places,
            },
            ensure_ascii=False,
            indent=1,
        )
        + "\n",
        encoding="utf-8",
    )
    counts: dict[str, int] = {}
    for p in places:
        counts[p["category"]] = counts.get(p["category"], 0) + 1
    print(f"Сохранено {len(places)} мест: {counts}")
    print("С самсой:", sum("самса" in p.get("tags", []) for p in places))


if __name__ == "__main__":
    main()
