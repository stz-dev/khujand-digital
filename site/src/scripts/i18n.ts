// Перевод интерфейса: русский текст страницы заменяется на таджикский или
// английский. Названия, описания и адреса мест не переводятся.
// Таджикский перевод должен проверить носитель языка.
import { words } from "./words.ts";

export type Lang = "ru" | "tg" | "en";
const saved = typeof localStorage === "undefined" ? null : localStorage.getItem("kd-lang");
export const lang: Lang = saved === "tg" || saved === "en" ? saved : "ru";
const column = lang === "tg" ? 0 : 1;

export function setLang(value: Lang) {
  localStorage.setItem("kd-lang", value);
  location.reload();
}

type Pattern = [RegExp, (m: string[]) => string, (m: string[]) => string];
const patterns: Pattern[] = [
  [/^Рядом: (.+?)(?:, дом (.+))?$/, (m) => `Наздик: ${m[1]}${m[2] ? `, хонаи ${m[2]}` : ""}`, (m) => `Near: ${m[1]}${m[2] ? `, house ${m[2]}` : ""}`],
  [/^Последний выпуск: (.+)$/, (m) => `Нашри охирин: ${m[1]}`, (m) => `Latest release: ${m[1]}`],
  [/^Последний выпуск — (.+)\. Сначала соберите новую версию\.$/, (m) => `Нашри охирин — ${m[1]}. Аввал нусхаи нав созед.`, (m) => `The latest release is ${m[1]}. Build a new version first.`],
  [/^Ждут проверки: (\d+)$/, (m) => `Интизори санҷиш: ${m[1]}`, (m) => `Waiting for review: ${m[1]}`],
  [/^Фото на проверке: (\d+)\. Войдите, чтобы увидеть и проверить их\.$/, (m) => `Аксҳо дар санҷиш: ${m[1]}. Барои дидан ва санҷидан ворид шавед.`, (m) => `Photos awaiting review: ${m[1]}. Sign in to see and check them.`],
  [/^Жалоб: (\d+)$/, (m) => `Шикоятҳо: ${m[1]}`, (m) => `Reports: ${m[1]}`],
  [/^Автор: (.+)$/, (m) => `Муаллиф: ${m[1]}`, (m) => `Author: ${m[1]}`],
  [/^Заблокировать «(.+)» и скрыть всё написанное\?$/, (m) => `«${m[1]}» банд шуда, ҳама навиштаҳояш пинҳон шаванд?`, (m) => `Block “${m[1]}” and hide everything they wrote?`],
  [/^Участвуют: (\d+)$/, (m) => `Иштирок мекунанд: ${m[1]}`, (m) => `Going: ${m[1]}`],
  [/^Участвовало: (\d+)$/, (m) => `Иштирок карданд: ${m[1]}`, (m) => `Attended: ${m[1]}`],
  [/^Контакт: (.+)$/, (m) => `Тамос: ${m[1]}`, (m) => `Contact: ${m[1]}`],
  [/^Таких логинов нет: (.+)$/, (m) => `Чунин логинҳо нестанд: ${m[1]}`, (m) => `No such logins: ${m[1]}`],
  [/^событий: (\d+)$/, (m) => `чорабиниҳо: ${m[1]}`, (m) => `events: ${m[1]}`],
  [/^отзывов: (\d+)$/, (m) => `тақризҳо: ${m[1]}`, (m) => `reviews: ${m[1]}`],
  [/^(\d) из 5$/, (m) => `${m[1]} аз 5`, (m) => `${m[1]} out of 5`],
  [/^Одобрили (\d+)$/, (m) => `Тасдиқ карданд: ${m[1]}`, (m) => `Approved: ${m[1]}`],
  [/^Найдено: (\d+)$/, (m) => `Ёфт шуд: ${m[1]}`, (m) => `Found: ${m[1]}`],
  [/^Мест: (\d+)$/, (m) => `Ҷойҳо: ${m[1]}`, (m) => `Places: ${m[1]}`],
  [/^Шаг (\d) из 3: (.+)$/, (m) => `Қадами ${m[1]} аз 3: ${t(m[2])}`, (m) => `Step ${m[1]} of 3: ${t(m[2])}`],
  [/^Почему подходит: (.+)$/, (m) => `Чаро мувофиқ аст: ${t(m[1])}`, (m) => `Why it fits: ${t(m[1])}`],
  [/^Информация подтверждена: (.+)$/, (m) => `Маълумот тасдиқ шудааст: ${m[1]}`, (m) => `Information confirmed: ${m[1]}`],
  [/^Источники: (.+)$/, (m) => `Манбаъҳо: ${m[1]}`, (m) => `Sources: ${m[1]}`],
  [/^есть «(.+)»$/, (m) => `«${t(m[1])}» ҳаст`, (m) => `has “${t(m[1])}”`],
  [/^Одобрили (\d+) из (\d+)$/, (m) => `Тасдиқ карданд: ${m[1]} аз ${m[2]}`, (m) => `Approved: ${m[1]} of ${m[2]}`],
  [/^против: (\d+)$/, (m) => `зид: ${m[1]}`, (m) => `against: ${m[1]}`],
  [/^Место подтверждается, когда «Всё верно» нажмут (\d+) человека, кроме автора\. Если голосов против больше (\d+), место убирается с карты и уходит модератору\.$/,
    (m) => `Ҷой пас аз тасдиқи ${m[1]} нафар (ғайр аз муаллиф) санҷида мешавад. Агар овозҳои зид аз ${m[2]} зиёд бошанд, ҷой аз харита бардошта шуда, ба модератор меравад.`,
    (m) => `A place is verified once ${m[1]} people other than the author confirm it. With more than ${m[2]} votes against, it is removed from the map and sent to a moderator.`],
  [/^Нейросеть: (.+)$/, (m) => `Нейрошабака: ${m[1]}`, (m) => `AI: ${m[1]}`],
  [/^(.+) \(уточняется\)$/, (m) => `${m[1]} (аниқ мешавад)`, (m) => `${m[1]} (being verified)`],
  [/^Телефон: (.+)$/, (m) => `Телефон: ${m[1]}`, (m) => `Phone: ${m[1]}`],
  [/^Это оно: (.+)$/, (m) => `Ҳамин аст: ${m[1]}`, (m) => `This is it: ${m[1]}`],
  [/^Цена: (.+)$/, (m) => `Нарх: ${t(m[1])}`, (m) => `Price: ${t(m[1])}`],
  [/^Ежедневно (.+)$/, (m) => `Ҳар рӯз ${m[1]}`, (m) => `Daily ${m[1]}`],
  [/^Новое событие: (.+)$/, (m) => `Чорабинии нав: ${m[1]}`, (m) => `New event: ${m[1]}`],
  [/^Удалить «(.+)»\? Вернуть можно ниже\.$/, (m) => `«${m[1]}» нест карда шавад? Дар поён барқарор кардан мумкин.`, (m) => `Delete “${m[1]}”? You can restore it below.`],
  [/^Удалить «(.+)» без голосования\? Вернуть можно в админ-панели\.$/, (m) => `«${m[1]}» бе овоздиҳӣ нест шавад? Дар панели админ барқарор мешавад.`, (m) => `Delete “${m[1]}” without voting? You can restore it in the admin panel.`],
  [/^Удалить событие «(.+)» навсегда\?$/, (m) => `Чорабинии «${m[1]}» тамоман нест шавад?`, (m) => `Delete event “${m[1]}” permanently?`],
  [/^Удалить заявку «(.+)» навсегда\?$/, (m) => `Дархости «${m[1]}» тамоман нест шавад?`, (m) => `Delete request “${m[1]}” permanently?`],
  [/^Через (\d+) дн\.$/, (m) => `Пас аз ${m[1]} рӯз`, (m) => `In ${m[1]} days`],
  [/^Нейросеть не отвечает: (.+)$/, (m) => `Нейрошабака ҷавоб намедиҳад: ${m[1]}`, (m) => `The AI is not responding: ${m[1]}`],
];

/** Переводит строку интерфейса; незнакомый текст возвращается как есть. */
export function t(text: string): string {
  if (lang === "ru") return text;
  const clean = text.replace(/\s+/g, " ").trim();
  if (!clean) return text;
  const wrap = (value: string) => text.replace(text.trim(), () => value);
  const entry = words[clean];
  if (entry) return wrap(entry[column]);
  // Значки в начале или конце строки не мешают переводу.
  const icon = clean.match(/^([✨🔔◎←✓◐?⛨◷✕⚙📷📞🔒🌍⚑+]\s*)(.+)$/u);
  if (icon && words[icon[2]]) return wrap(icon[1] + words[icon[2]][column]);
  if (clean.endsWith(" ✕")) return wrap(`${t(clean.slice(0, -2))} ✕`);
  if (clean.includes(" · ")) return wrap(clean.split(" · ").map(t).join(" · "));
  for (const [regex, tg, en] of patterns) {
    const match = clean.match(regex);
    if (match) return wrap((column === 0 ? tg : en)(match));
  }
  const quoted = clean.match(/^«(.+)»$/);
  if (quoted) return text;
  const unit = clean.match(/^([\d.]+) км$/);
  if (unit) return wrap(`${unit[1]} ${column === 0 ? "км" : "km"}`);
  return text;
}

const attributes = ["placeholder", "aria-label", "title", "alt"];
const skip = "script, style, textarea, [data-no-i18n]";

function translate(node: Node) {
  if (node.nodeType === Node.TEXT_NODE) {
    if (node.parentElement?.closest(skip)) return;
    const next = t(node.textContent ?? "");
    // Меняем только при отличии, иначе наблюдатель зациклится.
    if (next !== node.textContent) node.textContent = next;
    return;
  }
  if (!(node instanceof Element) || node.closest(skip)) return;
  for (const name of attributes) {
    const value = node.getAttribute(name);
    if (value && t(value) !== value) node.setAttribute(name, t(value));
  }
  node.childNodes.forEach(translate);
}

export function startTranslation() {
  document.documentElement.lang = lang;
  if (lang !== "ru") {
    translate(document.body);
    document.title = document.title.split(" · ").map(t).join(" · ");
    new MutationObserver((changes) => {
      for (const change of changes) {
        if (change.type === "childList") change.addedNodes.forEach(translate);
        else translate(change.target);
      }
    }).observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: attributes });
    const ask = window.confirm.bind(window);
    window.confirm = (message?: string) => ask(t(message ?? ""));
  }
  document.documentElement.classList.remove("i18n-wait");
}
