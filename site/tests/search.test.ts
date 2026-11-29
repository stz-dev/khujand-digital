import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { demoPlaces } from "../src/scripts/demo.ts";
import { merge } from "../src/scripts/merge.ts";
import { parseQuery, search } from "../src/scripts/search.ts";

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
