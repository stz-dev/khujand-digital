import assert from "node:assert/strict";
import { test } from "node:test";
import { demoPlaces } from "../src/scripts/demo.ts";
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