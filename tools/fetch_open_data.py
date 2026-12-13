"""Дополняет места Худжанда сведениями из открытых карт, где это разрешено.

Источники и лицензии:
  * OpenStreetMap — основной список (tools/fetch_osm.py), ODbL 1.0.
  * Overture Maps (места) — телефоны, сайты, соцсети, адреса.
    Лицензия CDLA Permissive 2.0. Нужен пакет duckdb: pip install duckdb
  * Wikidata — названия на таджикском и английском, сайты, CC0.
  * Wikimedia Commons — фото достопримечательностей с автором и лицензией.

Google Карты, Яндекс Карты и 2ГИС не используются: их правила запрещают
собирать данные программой.

Что делает:
  1. Находит в источниках ту же точку (до 60 м и похожее название).
  2. Дописывает в assets/data/places_osm.json только ПУСТЫЕ поля. То, что уже
     есть, и правки жителей в базе не меняются; ничего не придумывается.
  3. Новые места и фото не публикует сам: кладёт их в
     tools/out/open_candidates.json, чтобы человек проверил.

Запуск:
  python tools/fetch_osm.py               # сначала свежий список из OSM
  python tools/fetch_open_data.py         # показать, что будет дописано
  python tools/fetch_open_data.py --apply # записать в places_osm.json
  Ключи: --only overture,wikidata  --release 2026-11-18.0
"""

import argparse
import json
import math
import re
import sys
import unicodedata
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLACES = ROOT / "assets" / "data" / "places_osm.json"
CANDIDATES = ROOT / "tools" / "out" / "open_candidates.json"
BBOX = (40.24, 69.56, 40.34, 69.72)  # юг, запад, север, восток — как в fetch_osm.py
CENTER = (40.283, 69.627)
AGENT = {"User-Agent": "KhujandDigital-open-data/1.0 (github.com/stz-dev/khujand-digital)"}
NEAR = 60  # метров: дальше это, скорее всего, другое место
OVERTURE_BUCKET = "https://overturemaps-us-west-2.s3.amazonaws.com"
MIN_CONFIDENCE = 0.8  # ниже Overture сам не уверен, что место существует

# Основная категория Overture -> (категория, вид, подпись) для кандидатов.
OVERTURE_KIND = {
    "restaurant": ("food", "food", "Ресторан"),
    "fast_food_restaurant": ("food", "food", "Быстрое питание"),
    "cafe": ("food", "food", "Кафе"),
    "coffee_shop": ("coffee", "food", "Кофейня"),
    "bakery": ("food", "food", "Пекарня"),
    "pharmacy": ("shop", "goods", "Аптека"),
    "supermarket": ("shop", "goods", "Супермаркет"),
    "grocery_store": ("shop", "goods", "Продуктовый магазин"),
    "convenience_store": ("shop", "goods", "Продуктовый магазин"),
    "clothing_store": ("shop", "goods", "Магазин одежды"),
    "shoe_store": ("shop", "goods", "Магазин обуви"),
    "mobile_phone_store": ("shop", "goods", "Салон связи"),
    "electronics": ("shop", "goods", "Электроника"),
    "furniture_store": ("shop", "goods", "Мебель"),
    "bookstore": ("shop", "goods", "Книжный магазин"),
    "shopping_center": ("shop", "goods", "Торговый центр"),
    "bank_credit_union": ("service", "service", "Банк"),
    "banks": ("service", "service", "Банк"),
    "dentist": ("service", "service", "Стоматология"),
    "medical_center": ("service", "service", "Клиника"),
    "beauty_salon": ("service", "service", "Салон красоты"),
    "hair_salon": ("service", "service", "Парикмахерская"),
    "automotive_repair": ("service", "service", "Автосервис"),
    "car_wash": ("service", "service", "Автомойка"),
    "gas_station": ("service", "service", "Заправка"),
}


# ---------- общее ----------

def get_json(url: str, timeout: int = 90) -> dict:
    request = urllib.request.Request(url, headers=AGENT)
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.load(response)


def meters(a: tuple, b: tuple) -> float:
    dy = (a[0] - b[0]) * 111_320
    dx = (a[1] - b[1]) * 111_320 * math.cos(math.radians(a[0]))
    return math.hypot(dx, dy)


def simple(name: str) -> str:
    """Название без регистра, кавычек и таджикских букв: «Шаҳди» ≈ «шахди»."""
    text = unicodedata.normalize("NFKD", name.lower())
    text = "".join(c for c in text if not unicodedata.combining(c))
    text = text.translate(str.maketrans("ҳқғӯӣё", "хкгуие")).replace("ҷ", "дж")
    return re.sub(r"[^a-zа-я0-9]+", " ", text).strip()


LATIN = str.maketrans({"a": "а", "b": "б", "v": "в", "g": "г", "d": "д", "e": "е", "z": "з", "i": "и",
                       "k": "к", "l": "л", "m": "м", "n": "н", "o": "о", "p": "п", "r": "р", "s": "с",
                       "t": "т", "u": "у", "f": "ф", "h": "х", "c": "к", "y": "й", "x": "кс"})


def same_name(a: str, b: str) -> bool:
    x, y = simple(a), simple(b)
    if not x or not y:
        return False
    if x == y or x in y or y in x:
        return True
    # «Coffee Moose» и «Кофе Мус»: сравниваем и в кириллице.
    x2, y2 = x.translate(LATIN), y.translate(LATIN)
    return x2 == y2 or (len(x2) > 4 and (x2 in y2 or y2 in x2))


def nearest(places: list, point: tuple, name: str) -> dict | None:
    best, best_d = None, NEAR + 1
    for p in places:
        d = meters((p["lat"], p["lng"]), point)
        if d < best_d and same_name(p["name"], name):
            best, best_d = p, d
    return best


def fill(place: dict, field: str, value, source: str, changes: list) -> None:
    """Пишет поле, только если его ещё нет."""
    if value in (None, "", []) or place.get(field):
        return
    place[field] = value
    # Источник каждого дописанного поля виден на странице места.
    sources = place.setdefault("sources", ["OpenStreetMap"])
    if source not in sources:
        sources.append(source)
    changes.append({"id": place["id"], "name": place["name"], "field": field, "value": value, "source": source})


def phone(raw: str | None) -> str | None:
    if not raw:
        return None
    digits = re.sub(r"\D", "", raw)
    if digits.startswith("992") and len(digits) == 12:
        return f"+992 {digits[3:5]} {digits[5:8]} {digits[8:10]} {digits[10:]}"
    if len(digits) == 9:  # местный номер без кода страны
        return f"+992 {digits[:2]} {digits[2:5]} {digits[5:7]} {digits[7:]}"
    return None  # чужой или неполный номер лучше не показывать


STREET = re.compile(r"(ул\.|улица|кӯч|куч|хиёбон|проспект|пр-т|мкр|микрорайон|\bave\b|street|\bst\.)", re.I)
WORD_NUMBER = re.compile(r"[A-Za-zА-Яа-яЁёҲҳҚқҒғҶҷӮӯӢӣ.]{4,}\s*\d")


def address_ok(text: str | None) -> bool:
    """Отсекает мусор вроде «A376» или названия магазина вместо адреса."""
    return bool(text) and bool(STREET.search(text) or WORD_NUMBER.search(text))


def handle(url: str, host: str) -> str | None:
    match = re.search(rf"{host}/([A-Za-z0-9_.]+)/?$", url or "")
    return match.group(1) if match else None


# ---------- Overture Maps ----------

def overture_release() -> str:
    url = f"{OVERTURE_BUCKET}/?list-type=2&prefix=release/&delimiter=/"
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60) as response:
        text = response.read().decode()
    releases = re.findall(r"<Prefix>release/([^<]+)/</Prefix>", text)
    if not releases:
        raise RuntimeError("не нашёл выпусков Overture")
    return max(releases)


def overture(release: str | None) -> list[dict]:
    try:
        import duckdb  # noqa: PLC0415 — нужен только для этого источника
    except ImportError:
        print("Overture пропущен: нет пакета duckdb (pip install duckdb).")
        return []
    release = release or overture_release()
    print(f"Overture {release}: читаю места в границах города…")
    s, w, n, e = BBOX
    db = duckdb.connect()
    db.execute("INSTALL httpfs; LOAD httpfs; SET s3_region='us-west-2';")
    source = (f"read_parquet('s3://overturemaps-us-west-2/release/{release}/theme=places/type=place/*', "
              "hive_partitioning=1, union_by_name=true)")
    columns = {row[0] for row in db.execute(f"DESCRIBE SELECT * FROM {source}").fetchall()}
    # С конца 2025 года Overture заменил «categories» на «taxonomy» и «basic_category».
    category = ("COALESCE(taxonomy.primary, basic_category)" if "taxonomy" in columns
                else "categories.primary")
    rows = db.execute(
        f"""
        SELECT id, names.primary, {category}, confidence,
               websites, phones, socials, addresses[1].freeform,
               (bbox.ymin + bbox.ymax) / 2, (bbox.xmin + bbox.xmax) / 2
        FROM {source}
        WHERE bbox.xmin BETWEEN {w} AND {e} AND bbox.ymin BETWEEN {s} AND {n}
        """
    ).fetchall()
    keys = ("id", "name", "category", "confidence", "websites", "phones", "socials", "address", "lat", "lng")
    print(f"Overture: {len(rows)} точек.")
    return [dict(zip(keys, row)) for row in rows if row[1]]


def apply_overture(places: list, rows: list, changes: list, candidates: list) -> None:
    for row in rows:
        point = (row["lat"], row["lng"])
        place = nearest(places, point, row["name"])
        socials = row["socials"] or []
        if place:
            fill(place, "phone", phone((row["phones"] or [None])[0]), "Overture Maps", changes)
            site = (row["websites"] or [None])[0]
            if site and ("instagram.com" in site or "t.me/" in site):
                socials = [site, *socials]  # соцсеть, а не сайт
            else:
                fill(place, "website", site, "Overture Maps", changes)
            for url in socials:
                fill(place, "instagram", handle(url, "instagram.com"), "Overture Maps", changes)
                fill(place, "telegram", handle(url, "t.me"), "Overture Maps", changes)
            if address_ok(row["address"]) and (not place.get("address") or place["address"].startswith("Рядом:")):
                # «Рядом: улица» — догадка; адрес от источника точнее.
                place.pop("address", None)
                fill(place, "address", row["address"], "Overture Maps", changes)
            continue
        kind = OVERTURE_KIND.get(row["category"] or "")
        if kind and (row["confidence"] or 0) >= MIN_CONFIDENCE:
            category, place_kind, label = kind
            candidates.append({
                "id": f"ovt-{row['id']}", "name": row["name"], "category": category, "kind": place_kind,
                "typeLabel": label, "address": row["address"] if address_ok(row["address"]) else None, "lat": round(point[0], 6),
                "lng": round(point[1], 6), "phone": phone((row["phones"] or [None])[0]),
                "website": (row["websites"] or [None])[0], "confidence": round(row["confidence"], 2),
                "source": "Overture Maps (CDLA Permissive 2.0)",
            })


# ---------- Wikidata и Wikimedia Commons ----------

WIKIDATA_QUERY = """
SELECT ?item ?ru ?tg ?en ?coord ?site ?image ?typeLabel WHERE {
  SERVICE wikibase:around {
    ?item wdt:P625 ?coord.
    bd:serviceParam wikibase:center "Point(%(lng)s %(lat)s)"^^geo:wktLiteral.
    bd:serviceParam wikibase:radius "9".
  }
  OPTIONAL { ?item rdfs:label ?ru FILTER(lang(?ru) = "ru") }
  OPTIONAL { ?item rdfs:label ?tg FILTER(lang(?tg) = "tg") }
  OPTIONAL { ?item rdfs:label ?en FILTER(lang(?en) = "en") }
  OPTIONAL { ?item wdt:P856 ?site }
  OPTIONAL { ?item wdt:P18 ?image }
  OPTIONAL { ?item wdt:P31 ?type }
  SERVICE wikibase:label { bd:serviceParam wikibase:language "ru,en". }
}
"""


PLACE_TYPES = (r"музе|театр|рын|базар|мечет|мавзол|крепост|университет|институт|стадион|дворец|храм|"
               r"церк|парк|памятник|библиотек|museum|theat|market|mosque|park|university|stadium|church")


def wikidata() -> list[dict]:
    query = WIKIDATA_QUERY % {"lat": CENTER[0], "lng": CENTER[1]}
    url = "https://query.wikidata.org/sparql?" + urllib.parse.urlencode({"query": query, "format": "json"})
    items: dict[str, dict] = {}
    for b in get_json(url)["results"]["bindings"]:
        value = lambda k: b.get(k, {}).get("value")  # noqa: E731
        lng, lat = map(float, re.findall(r"[-\d.]+", value("coord"))[:2])
        item = items.setdefault(value("item"), {
            "wikidata": value("item").rsplit("/", 1)[-1], "ru": value("ru"), "tg": value("tg"),
            "en": value("en"), "lat": lat, "lng": lng, "website": value("site"), "image": value("image"),
            "types": set(),
        })
        if value("typeLabel"):
            item["types"].add(value("typeLabel"))
    print(f"Wikidata: {len(items)} объектов рядом с городом.")
    return list(items.values())


def commons_credit(image_url: str) -> dict | None:
    """Ссылка на уменьшенное фото, автор и лицензия — без них фото брать нельзя."""
    title = "File:" + urllib.parse.unquote(image_url.rsplit("/", 1)[-1])
    url = "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode({
        "action": "query", "titles": title, "prop": "imageinfo", "iiprop": "url|extmetadata",
        "iiurlwidth": 800, "format": "json",
    })
    pages = get_json(url, timeout=30)["query"]["pages"]
    info = next(iter(pages.values())).get("imageinfo", [{}])[0]
    meta = info.get("extmetadata", {})
    author = re.sub(r"<[^>]+>", "", meta.get("Artist", {}).get("value", "")).strip()
    license_ = meta.get("LicenseShortName", {}).get("value")
    if not info.get("thumburl") or not license_:
        return None
    return {"photo": info["thumburl"], "author": author or "неизвестен", "license": license_,
            "page": info.get("descriptionurl")}


def apply_wikidata(places: list, items: list, changes: list, candidates: list) -> None:
    for item in items:
        name = item["ru"] or item["en"] or item["tg"]
        if not name:
            continue
        place = nearest(places, (item["lat"], item["lng"]), name)
        if place:
            fill(place, "website", item["website"], "Wikidata", changes)
            extra = [n.lower() for n in (item["tg"], item["en"]) if n]
            new = sorted(set(place.get("tags", [])) | set(extra))
            if new != sorted(place.get("tags", [])):
                place["tags"] = new
                changes.append({"id": place["id"], "name": place["name"], "field": "tags",
                                "value": extra, "source": "Wikidata"})
        # Сёла, битвы и люди с координатами — не места для карты города.
        if not any(re.search(PLACE_TYPES, t, re.I) for t in item["types"]):
            continue
        credit = None
        if item["image"]:
            try:
                credit = commons_credit(item["image"])
            except OSError:
                credit = None
        # Достопримечательностей нет среди категорий приложения: только на проверку.
        candidates.append({
            "id": f"wd-{item['wikidata']}", "name": name, "names": {"tg": item["tg"], "en": item["en"]},
            "types": sorted(item["types"]), "lat": round(item["lat"], 6), "lng": round(item["lng"], 6),
            "website": item["website"], "photo": credit, "matches": place and place["id"],
            "source": "Wikidata (CC0)" + (", фото Wikimedia Commons" if credit else ""),
        })


# ---------- запуск ----------

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true", help="записать дополнения в places_osm.json")
    parser.add_argument("--only", default="overture,wikidata", help="источники через запятую")
    parser.add_argument("--release", help="выпуск Overture, например 2026-11-18.0")
    args = parser.parse_args()
    sources = {s.strip() for s in args.only.split(",")}

    data = json.loads(PLACES.read_text(encoding="utf-8"))
    places = data["places"]
    changes: list[dict] = []
    candidates: list[dict] = []
    used = []

    if "overture" in sources:
        try:
            rows = overture(args.release)
            if rows:
                apply_overture(places, rows, changes, candidates)
                used.append("Overture Maps")
        except Exception as error:  # noqa: BLE001 — один источник не мешает другим
            print(f"Overture не получилось: {error}")
    if "wikidata" in sources:
        try:
            apply_wikidata(places, wikidata(), changes, candidates)
            used.append("Wikidata")
        except OSError as error:
            print(f"Wikidata не получилось: {error}")

    by_field: dict[str, int] = {}
    for c in changes:
        by_field[c["field"]] = by_field.get(c["field"], 0) + 1
    print(f"Можно дописать полей: {len(changes)} {by_field}")
    print(f"Кандидатов на проверку: {len(candidates)}")

    CANDIDATES.parent.mkdir(parents=True, exist_ok=True)
    CANDIDATES.write_text(json.dumps({"createdAt": date.today().isoformat(), "changes": changes,
                                      "candidates": candidates}, ensure_ascii=False, indent=1, default=list) + "\n",
                          encoding="utf-8")
    print(f"Отчёт: {CANDIDATES.relative_to(ROOT)}")

    if not args.apply:
        print("Это пробный запуск. Чтобы записать, добавьте --apply.")
        return
    if not changes:
        print("Дописывать нечего, файл не изменён.")
        return
    added = sorted(set(data.get("enrichedBy", [])) | set(used))
    data["enrichedBy"] = added
    data["enrichedAt"] = date.today().isoformat()
    PLACES.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Записано в {PLACES.relative_to(ROOT)}.")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
