import assert from "node:assert/strict";
import { test } from "node:test";
import { words } from "../src/scripts/words.ts";

test("у каждой строки есть таджикский и английский перевод без русских букв в английском", () => {
  for (const [ru, [tg, en]] of Object.entries(words)) {
    assert.ok(tg.trim() && en.trim(), ru);
    assert.doesNotMatch(en, /[А-Яа-яЁё]/, ru);
  }
});
