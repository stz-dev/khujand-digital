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
  [/^⛨ Проверено командой (.+)$/, (m) => `⛨ Дастаи мо санҷид: ${m[1]}`, (m) => `⛨ Checked by the team on ${m[1]}`],
  [/^Проверено командой (.+)$/, (m) => `Дастаи мо санҷид: ${m[1]}`, (m) => `Checked by the team on ${m[1]}`],
  [/^Подтверждено голосами жителей (.+)$/, (m) => `Бо овоздиҳии сокинон тасдиқ шуд: ${m[1]}`, (m) => `Confirmed by residents' votes on ${m[1]}`],
  [/^Источник: OpenStreetMap, выгрузка (.+)$/, (m) => `Манбаъ: OpenStreetMap, боргирӣ ${m[1]}`, (m) => `Source: OpenStreetMap, export of ${m[1]}`],
  [/^Дополнено из: (.+)$/, (m) => `Илова аз: ${m[1]}`, (m) => `Added from: ${m[1]}`],
  [/^Вы сами убедились, что сведения о «(.+)» верны\?$/, (m) => `Шумо худатон боварӣ ҳосил кардед, ки маълумот дар бораи «${m[1]}» дуруст аст?`, (m) => `Did you make sure yourself that the information about “${m[1]}” is correct?`],
  [/^Роль (.+)$/, (m) => `Нақши ${m[1]}`, (m) => `Role of ${m[1]}`],
  [/^Сделать «(.+)» владельцем\? У него будет полный доступ, как у вас\.$/, (m) => `«${m[1]}»-ро соҳиб кунем? Ӯ мисли шумо дастрасии пурра хоҳад дошт.`, (m) => `Make “${m[1]}” an owner? They will have full access, like you.`],
  [/^Снять с «(.+)» роль и закрыть доступ к панели\?$/, (m) => `Нақши «${m[1]}»-ро гирифта, дастрасиро ба панел пӯшем?`, (m) => `Remove the role from “${m[1]}” and close panel access?`],
  [/^Назначить «(.+)»: (.+)\?$/, (m) => `«${m[1]}»-ро таъин кунем: ${t(m[2])}?`, (m) => `Assign “${m[1]}” as: ${t(m[2])}?`],
  [/^С нами с (.+)$/, (m) => `Аз ${m[1]} бо мо`, (m) => `Joined ${m[1]}`],
  [/^входил (.+)$/, (m) => `вуруд: ${m[1]}`, (m) => `last seen ${m[1]}`],
  [/^роль выдал (.+)$/, (m) => `нақшро ${m[1]} дод`, (m) => `role given by ${m[1]}`],
  [/^Заблокировать «(.+)»\? Роль будет снята\. Всё написанное им скроется\.$/, (m) => `«${m[1]}»-ро бандем? Нақш гирифта мешавад. Ҳамаи навиштаҳояш пинҳон мешаванд.`, (m) => `Block “${m[1]}”? Their role will be removed. Everything they wrote will be hidden.`],
  [/^Заблокировать «(.+)»\? Всё написанное им скроется\.$/, (m) => `«${m[1]}»-ро бандем? Ҳамаи навиштаҳояш пинҳон мешаванд.`, (m) => `Block “${m[1]}”? Everything they wrote will be hidden.`],
  [/^Команда: (\d+)$/, (m) => `Даста: ${m[1]}`, (m) => `Team: ${m[1]}`],
  [/^Вы: (.+)$/, (m) => `Шумо: ${t(m[1])}`, (m) => `You: ${t(m[1])}`],
  [/^\((Владелец|Администратор|Модератор|Пользователь)\)$/, (m) => `(${t(m[1])})`, (m) => `(${t(m[1])})`],
  [/^(Владелец|Администратор|Модератор|Пользователь|—) → (Владелец|Администратор|Модератор|Пользователь|—)$/, (m) => `${t(m[1])} → ${t(m[2])}`, (m) => `${t(m[1])} → ${t(m[2])}`],
  [/^Нет мест со словами: (.+)\. Ищем по остальному\.$/, (m) => `Ҷое бо ин калимаҳо нест: ${m[1]}. Аз рӯи боқимонда меҷӯем.`, (m) => `No places match these words: ${m[1]}. Searching by the rest.`],
  [/^Удалить «(.+)»\? Вернуть можно ниже\.$/, (m) => `«${m[1]}» нест карда шавад? Дар поён баргардондан мумкин аст.`, (m) => `Delete “${m[1]}”? You can restore it below.`],
  [/^Удалить заявку «(.+)» навсегда\?$/, (m) => `Дархости «${m[1]}» абадан нест карда шавад?`, (m) => `Delete the request “${m[1]}” forever?`],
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
