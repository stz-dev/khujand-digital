// Кнопка «Пожаловаться»: причина и пояснение уходят модератору.
import { connected, currentUser, errorText, reportItem, type ReportKind } from "./api.ts";
import { h, link, toast } from "./ui.ts";

export const reportReasons: Record<string, string> = {
  spam: "Спам или реклама",
  abuse: "Оскорбления или непристойное",
  wrong: "Неверная информация",
  other: "Другое",
};

export function openReport(kind: ReportKind, item: string) {
  if (!currentUser()) { location.href = link(`account/?next=${encodeURIComponent(location.pathname + location.search)}`); return; }
  const choice = h("select", { class: "field", "aria-label": "Причина" },
    ...Object.entries(reportReasons).map(([value, label]) => h("option", { value }, label)));
  const note = h("textarea", { class: "field", rows: 3, maxlength: 300, placeholder: "Что не так (по желанию)", "aria-label": "Пояснение" });
  const error = h("p", { class: "error", role: "alert" });
  const send = h("button", { class: "button button--small", type: "submit" }, "Отправить жалобу");
  const form = h("form", { class: "stack" }, h("strong", {}, "Жалоба модератору"), choice, note, error,
    h("div", { class: "row" }, send, h("button", { class: "button button--small button--ghost", type: "button", onclick: () => dialog.close() }, "Отмена")));
  const dialog = h("dialog", { class: "ask", "aria-label": "Жалоба модератору" }, form);
  form.addEventListener("submit", async (e) => {
    e.preventDefault();
    send.disabled = true;
    try { await reportItem(kind, item, choice.value, note.value.trim()); dialog.close(); toast("Жалоба отправлена. Спасибо!"); }
    catch (err) { error.textContent = errorText(err); send.disabled = false; }
  });
  dialog.addEventListener("close", () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
}

export const reportButton = (kind: ReportKind, item: string, label = "Пожаловаться"): HTMLElement | false =>
  connected && h("button", { class: "button button--small button--ghost", type: "button", onclick: () => openReport(kind, item) }, `⚑ ${label}`);
