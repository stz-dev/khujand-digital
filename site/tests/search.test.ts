import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { demoPlaces } from "../src/scripts/demo.ts";
import { merge } from "../src/scripts/merge.ts";
import { openAt } from "../src/scripts/hours.ts";
import { flip, isKind, knownToken, passes } from "../src/scripts/filters.ts";
import { parseQuery, search, similarName, usable, withoutCondition, type Place } from "../src/scripts/search.ts";

const ids = (q: string) => search(demoPlaces, parseQuery(q).conditions).map((p) => p.id).sort();

test("самса, в том числе по-таджикски", () => {
  assert.deepEqual(ids("Самса"), ["demo-1", "demo-2"]);
  assert.deepEqual(ids("самбӯса"), ids("самса"));
});
test("недорогой обед", () => assert.deepEqual(ids("Где недорого пообедать?"), ["demo-1", "demo-2"]));
test("кофе с друзьями", () => assert.deepEqual(ids("Кофе с друзьями"), ["demo-3"]));
test("рядом со мной не добавляет условий", () => {
  assert.deepEqual(parseQuery("Рядом со мной"), { conditions: [], nearby: true });
});
const curated = JSON.parse(readFileSync(new URL("../../assets/data/places_curated.json", import.meta.url), "utf8")).places;

test("шесть карточек находятся поиском и не содержат выдуманных полей", () => {
  assert.equal(curated.length, 6);
  const find = (q: string) => search(curated, parseQuery(q).conditions).map((p) => p.id).sort();
  assert.deepEqual(find("кофе"), ["org-coffee-moose", "org-tcell-cafe"]);
  assert.deepEqual(find("коворкинг"), ["org-samo-coworking", "org-tut-coworking"]);
  assert.ok(find("образование").length >= 2);
  assert.deepEqual(find("Coffee Moose"), ["org-coffee-moose"]);
  for (const p of curated) {
    assert.match(p.instagram, /^[a-z0-9._]+$/);
    for (const field of ["avgPrice", "menu", "reviews", "hours", "lat", "photo", "checkedAt"]) assert.equal(p[field], undefined, `${p.id} ${field}`);
  }
});

test("одобренная правка заменяет карточку и сохраняет ссылку", () => {
  const edit = { id: "user-1", replaces: "org-samo-coworking", name: "SAMO", category: "space" as const, typeLabel: "Добавлено жителем", address: "новый адрес", source: "user" as const };
  const result = merge(curated, [edit]);
  assert.equal(result.length, 6);
  const changed = result.find((p) => p.id === "org-samo-coworking")!;
  assert.equal(changed.address, "новый адрес");
  assert.equal(changed.instagram, "samo.coworking");
  assert.equal(changed.typeLabel, "Коворкинг и пространство для работы");
});

const osm = JSON.parse(readFileSync(new URL("../../assets/data/places_osm.json", import.meta.url), "utf8")).places;
const real = [...curated, ...osm];
const count = (q: string) => search(real, usable(real, parseQuery(q).conditions)).length;

test("«кафе» не возвращает все места", () => {
  assert.ok(count("кафе") > 5 && count("кафе") < real.length / 3);
  assert.deepEqual(parseQuery("Кафе Райхон").conditions.map((c) => c.type), ["word", "word"]);
});
test("синонимы и цена без данных", () => {
  assert.deepEqual(parseQuery("samsa").conditions, parseQuery("сомса").conditions);
  assert.ok(count("қаҳва") > 0 && count("хлеб") === count("нон"));
  assert.ok(count("кофе до 30 сомони") > 0);
  assert.ok(count("недорогой обед") > 0);
});
test("нет ложных совпадений по началу слова", () => {
  for (const q of ["Самсунг", "чайхана", "банкетный"]) assert.deepEqual(parseQuery(q).conditions.map((c) => c.type), ["word"], q);
});
test("поиск по адресу", () => assert.ok(count("кӯчаи") > 0));
test("«открыто сейчас» читает часы OpenStreetMap", () => {
  assert.deepEqual(parseQuery("открыто сейчас").conditions, [{ type: "open" }]);
  const noon = new Date("2026-11-30T07:00:00Z"); // понедельник, 12:00 в Худжанде
  assert.ok(search(real, [{ type: "open" }], undefined, noon).length > 30);
  assert.equal(openAt("24/7", 0, 0), true);
  assert.equal(openAt("Mo-Fr 08:00-18:00;Sa 08:00-17:00;PH off", 6, 600), false);
  assert.equal(openAt("Mo-Sa 09:00-12:00, 13:00-18:00", 0, 750), false);
  assert.equal(openAt("Su-Sa 9:00 AM-7:00 PM", 2, 18 * 60), true);
  assert.equal(openAt("PH,Mo-Su 08:00", 0, 600), undefined);
});
test("похожие названия и снятое условие", () => {
  assert.equal(similarName("Мир", "Амири"), false);
  assert.equal(similarName("Сад", "Садбарг"), false);
  assert.equal(similarName("Дорухона", "дорухона"), true);
  assert.equal(similarName("Coffee Moose", "Coffee Moose Khujand"), true);
  assert.equal(withoutCondition("кофе рядом", "category:coffee"), "рядом");
});

test("запросы на английском и таджикском", () => {
  assert.deepEqual(parseQuery("coffee near me"), parseQuery("қаҳва наздик"));
  assert.deepEqual(parseQuery("pharmacy").conditions, parseQuery("дорухона").conditions);
  assert.deepEqual(parseQuery("open now").conditions, [{ type: "open" }]);
  assert.ok(count("pharmacy") > 3 && count("мағоза") > 100);
});
test("правки и удаление карточек", () => {
  const edit = { id: "user-1", replaces: "org-samo-coworking", name: "SAMO", category: "space" as const, typeLabel: "x", clearPhoto: true, source: "user" as const };
  const withPhoto = curated.map((p: object) => ({ ...p, photo: "x.jpg" }));
  assert.equal(merge(withPhoto, [edit]).find((p) => p.id === "org-samo-coworking")!.photo, undefined);
  assert.equal(merge(curated, [], ["org-samo-coworking"]).length, 5);
  assert.equal(merge(curated, [{ ...edit, replaces: "osm-missing" }]).length, 6);
});

test("фильтры меток: типы складываются, остальные условия вместе", () => {
  const marks = { photos: new Set(["b"]), news: new Set(["a"]) };
  const place = (id: string, typeLabel: string, extra: Partial<Place> = {}): Place =>
    ({ id, name: id, category: "service", typeLabel, source: "osm", ...extra });
  const a = place("a", "Банк", { phone: "1", lat: 40.28, lng: 69.62, score: [4.5, 3] });
  const b = place("b", "Аптека", { openingHours: "24/7", lat: 40.4, lng: 69.62 });
  const user = place("c", "Добавлено жителем", { source: "user", name: "Аптека у дома", verified: false });
  const found = (...tokens: string[]) => [a, b, user].filter((p) => passes(p, new Set(tokens), marks, { lat: 40.28, lng: 69.62 })).map((p) => p.id);
  assert.deepEqual(found(), ["a", "b", "c"]);
  assert.deepEqual(found("k:bank", "k:pharmacy"), ["a", "b", "c"]);
  assert.deepEqual(found("k:pharmacy", "verified"), ["b"]);
  assert.deepEqual(found("d:1"), ["a"]);
  assert.deepEqual(found("rating"), ["a"]);
  assert.deepEqual(found("photo"), ["b"]);
  assert.deepEqual(found("phone"), ["a"]);
  assert.deepEqual(found("hours", "open"), ["b"]);
  assert.deepEqual(found("news"), ["a"]);
  assert.ok(!isKind(place("d", "Банкетный зал", { source: "user", name: "Банкет" }), "bank"));
});
test("расстояние выбирается одно, незнакомые фильтры отбрасываются", () => {
  const chosen = new Set(["d:1", "phone"]);
  flip(chosen, "d:5");
  assert.deepEqual([...chosen], ["phone", "d:5"]);
  flip(chosen, "phone");
  assert.deepEqual([...chosen], ["d:5"]);
  assert.deepEqual(["k:bank", "d:2", "d:3", "k:zzz", "open", "x"].filter(knownToken), ["k:bank", "d:3", "open"]);
});


test("непонятные слова не обнуляют поиск", async () => {
  const { soften, needsAi, wantsEvents } = await import("../src/scripts/search.ts");
  const parsed = parseQuery("Кафе с хорошим Wi-Fi").conditions;
  const { applied, ignored } = soften(real, usable(real, parsed));
  assert.ok(!applied.some((c) => c.type === "word" && c.value === "хорошим"));
  assert.ok(search(real, applied).length > 0);
  assert.deepEqual(ignored, []);
  const study = soften(real, parseQuery("Тихое место для учёбы").conditions);
  assert.deepEqual(study.ignored, ["тихое"]);
  assert.ok(search(real, study.applied).length > 0);
  // Нейросеть не нужна для названия и короткого понятного запроса.
  assert.equal(needsAi("Coffee Moose", real, parseQuery("Coffee Moose").conditions, []), false);
  assert.equal(needsAi("аптека", real, parseQuery("аптека").conditions, []), false);
  assert.equal(needsAi("кофе с друзьями", real, parseQuery("кофе с друзьями").conditions, []), false);
  assert.equal(needsAi("Тихое место для учёбы", real, parseQuery("Тихое место для учёбы").conditions, study.ignored), true);
  assert.equal(wantsEvents("Интересные мероприятия на этих выходных"), true);
  assert.equal(wantsEvents("кафе"), false);
});
