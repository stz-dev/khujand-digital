// История места: жители рассказывают, что изменилось, другие подтверждают.
import { addHistory, connected, currentUser, deleteHistory, errorText, historyList, isAdmin, photoUrl, voteHistory, type HistoryItem, type HistoryList } from "./api.ts";
import { view } from "./community.ts";
import { reportButton } from "./report.ts";
import { formatDate, h, link, toast } from "./ui.ts";

const loginLink = () => link(`account/?next=${encodeURIComponent(location.pathname + location.search)}`);

const voteText = (status: string) => status === "published" ? "Подтверждено. Спасибо!"
  : status === "hidden" ? "Запись скрыта и отправлена модератору." : "Голос принят.";

/** Одна запись с голосованием; после действия вызывается reload. */
export function historyCard(item: HistoryItem, list: HistoryList, reload: () => Promise<unknown>, admin = false, heading?: HTMLElement): HTMLElement {
  async function act(work: () => Promise<string>, button: HTMLButtonElement) {
    button.disabled = true;
    try { toast(await work()); await reload(); }
    catch (e) { toast(errorText(e)); button.disabled = false; }
  }
  const button = (label: string, cls: string, work: () => Promise<string>) =>
    h("button", { class: `button button--small ${cls}`, type: "button", onclick: (e: Event) => act(work, e.currentTarget as HTMLButtonElement) }, label);
  const vote = (approve: boolean) => async () => voteText((await voteHistory(item.id, approve)).status);
  const src = photoUrl(item.path);
  return h("article", { class: "panel stack story" },
    heading,
    h("div", { class: "row" },
      h("strong", {}, formatDate(item.date)),
      item.login && h("span", { class: "muted", "data-no-i18n": true }, item.login),
      item.hidden ? h("span", { class: "badge badge--stale" }, "Скрыто: ждёт модератора")
        : item.verified ? h("span", { class: "badge badge--user" }, "✓ Проверено жителями")
        : h("span", { class: "badge badge--new" }, "? Не проверено")),
    h("p", { class: "story__text", "data-no-i18n": true }, item.text),
    !!src && h("img", { class: "story__photo", src, alt: "Фото к истории", loading: "lazy", onclick: () => view(src) }),
    !item.verified && !item.hidden && h("span", { class: "muted" }, `Одобрили ${item.approvals} из ${list.approvals_needed} · против: ${item.rejections}`),
    h("div", { class: "row" },
      !item.verified && !item.hidden && !item.mine && !!currentUser() && (item.my_vote === null
        ? h("div", { class: "row" }, button("Всё верно", "", vote(true)), button("Неверно", "button--ghost", vote(false)))
        : h("strong", {}, item.my_vote ? "Вы одобрили" : "Вы проголосовали против")),
      (item.mine || admin) && h("button", { class: "button button--small button--ghost", type: "button", onclick: (e: Event) => {
        if (confirm("Удалить эту запись?")) act(async () => { await deleteHistory(item.id); return "Запись удалена."; }, e.currentTarget as HTMLButtonElement);
      } }, "Удалить"),
      !item.mine && reportButton("history", item.id)));
}

function form(card: string, reload: () => Promise<unknown>): HTMLElement {
  const text = h("textarea", { class: "field", rows: 3, maxlength: 600, placeholder: "Например: добавили новое меню, сделали ремонт, изменились часы", "aria-label": "Что изменилось" });
  const file = h("input", { type: "file", accept: "image/jpeg,image/png,image/webp", "aria-label": "Фото к истории" });
  const error = h("p", { class: "error", role: "alert" });
  const send = h("button", { class: "button button--small", type: "submit" }, "Опубликовать");
  const box = h("form", { class: "panel stack", hidden: true }, h("strong", {}, "Что изменилось?"), text,
    h("label", { class: "stack story__file" }, h("span", { class: "muted" }, "Фото (по желанию)"), file), error,
    h("div", {}, send),
    h("span", { class: "muted" }, "Запись видна сразу с пометкой «Не проверено», пока её не подтвердят другие."));
  box.addEventListener("submit", async (e) => {
    e.preventDefault();
    if (text.value.trim().length < 3) { error.textContent = "Напишите хотя бы несколько слов."; return; }
    send.disabled = true;
    send.textContent = "Отправляем…";
    error.textContent = "";
    try {
      const result = await addHistory(card, text.value.trim(), file.files?.[0]);
      toast(result.hidden ? "Запись отправлена модератору на проверку." : "Спасибо! Запись добавлена.");
      // Запись уже сохранена: форма закрывается, даже если список не обновится.
      box.hidden = true;
      text.value = file.value = "";
      send.disabled = false;
      send.textContent = "Опубликовать";
      await reload();
    } catch (err) {
      error.textContent = errorText(err);
      send.disabled = false;
      send.textContent = "Опубликовать";
    }
  });
  return box;
}

export async function placeHistory(box: HTMLElement, card: string) {
  if (!connected) return;
  const admin = await isAdmin();
  async function load() {
    let list: HistoryList;
    // Раздела нет, пока сервер его не отдал; уже показанное остаётся.
    try { list = await historyList(card); }
    catch { return; }
    const add = form(card, load);
    box.replaceChildren(
      h("h3", {}, "История места"),
      h("div", {}, h("button", { class: "button button--small", type: "button", onclick: () => {
        if (!currentUser()) { location.href = loginLink(); return; }
        add.hidden = !add.hidden;
      } }, "+ Рассказать, что нового")),
      add,
      ...(list.items.length ? list.items.map((i) => historyCard(i, list, load, admin))
        : [h("span", { class: "muted" }, "Пока ничего не рассказывали. Что здесь нового?")]));
  }
  await load();
  if (location.hash === "#history") box.scrollIntoView();
}
